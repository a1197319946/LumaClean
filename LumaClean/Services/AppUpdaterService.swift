import Foundation

enum AppUpdateStatus: Sendable, Hashable {
    case updateAvailable
    case upToDate
    case unavailable
}

struct AppUpdateInfo: Identifiable, Sendable, Hashable {
    let id: String
    let appName: String
    let bundleIdentifier: String?
    let appURL: URL
    let currentVersion: String?
    let latestVersion: String?
    let updateStatus: AppUpdateStatus
    let size: Int64

    var isUpdateAvailable: Bool { updateStatus == .updateAvailable }
}

actor AppUpdaterService {
    static let shared = AppUpdaterService()

    private struct InstalledApp: Sendable {
        let url: URL
        let name: String
        let bundleIdentifier: String?
        let version: String?
        let isMacAppStoreApp: Bool
    }

    private let fileManager: FileManager
    private let session: URLSession
    private let maxConcurrentOperations: Int

    init(
        fileManager: FileManager = .default,
        session: URLSession = .shared,
        maxConcurrentOperations: Int = 6
    ) {
        self.fileManager = fileManager
        self.session = session
        self.maxConcurrentOperations = max(1, maxConcurrentOperations)
    }

    func scanInstalledApps(
        within authorizedRoot: URL,
        checkForUpdates: Bool = true
    ) async -> [AppUpdateInfo] {
        await scanInstalledApps(
            within: [authorizedRoot],
            checkForUpdates: checkForUpdates
        )
    }

    func scanInstalledApps(
        within authorizedRoots: [URL],
        checkForUpdates: Bool = true
    ) async -> [AppUpdateInfo] {
        let readableRoots = authorizedRoots
            .map(\.standardizedFileURL)
            .filter { fileManager.isReadableFile(atPath: $0.path) }
        var seenPaths = Set<String>()
        let appURLs = readableRoots
            .flatMap(discoverApplicationURLs)
            .filter { seenPaths.insert($0.standardizedFileURL.path).inserted }
        guard !appURLs.isEmpty else { return [] }
        let installedApps = appURLs.map(Self.readInstalledApp)
        let sizes = await measureSizes(for: appURLs)
        let storeBundleIDs = checkForUpdates
            ? installedApps.compactMap { app -> String? in
                guard app.isMacAppStoreApp else { return nil }
                return app.bundleIdentifier
            }
            : []
        let latestVersions = await fetchLatestVersions(for: storeBundleIDs)

        return installedApps.map { app in
            let latest = app.bundleIdentifier.flatMap { latestVersions[$0] }
            let status: AppUpdateStatus
            if let current = app.version, let latest {
                status = Self.isVersion(current, olderThan: latest) ? .updateAvailable : .upToDate
            } else {
                status = .unavailable
            }

            return AppUpdateInfo(
                id: app.url.standardizedFileURL.path,
                appName: app.name,
                bundleIdentifier: app.bundleIdentifier,
                appURL: app.url,
                currentVersion: app.version,
                latestVersion: latest,
                updateStatus: status,
                size: sizes[app.url.standardizedFileURL.path] ?? 0
            )
        }
        .sorted { $0.appName.localizedStandardCompare($1.appName) == .orderedAscending }
    }

    private func discoverApplicationURLs(within root: URL) -> [URL] {
        if root.pathExtension.lowercased() == "app" {
            return [root]
        }

        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey]
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles],
            errorHandler: { _, _ in true }
        ) else {
            return []
        }

        var urls: [URL] = []
        let keySet = Set(keys)
        for case let url as URL in enumerator {
            if Task.isCancelled { break }
            guard let values = try? url.resourceValues(forKeys: keySet),
                  values.isSymbolicLink != true else {
                enumerator.skipDescendants()
                continue
            }
            if values.isDirectory == true,
               url.pathExtension.lowercased() == "app" {
                urls.append(url)
                enumerator.skipDescendants()
            }
        }
        return urls
    }

    private nonisolated static func readInstalledApp(at url: URL) -> InstalledApp {
        let bundle = Bundle(url: url)
        let name = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? url.deletingPathExtension().lastPathComponent
        let version = (bundle?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
        let receipt = url.appending(path: "Contents/_MASReceipt/receipt")
        return InstalledApp(
            url: url,
            name: name,
            bundleIdentifier: bundle?.bundleIdentifier,
            version: version,
            isMacAppStoreApp: FileManager.default.fileExists(atPath: receipt.path)
        )
    }

    private func measureSizes(for urls: [URL]) async -> [String: Int64] {
        let operationLimit = min(maxConcurrentOperations, urls.count)
        var nextIndex = 0
        var result: [String: Int64] = [:]

        await withTaskGroup(of: (String, Int64).self) { group in
            while nextIndex < operationLimit {
                let url = urls[nextIndex]
                group.addTask(priority: .utility) {
                    (url.standardizedFileURL.path, Self.allocatedDirectorySize(at: url))
                }
                nextIndex += 1
            }
            while let (path, size) = await group.next() {
                result[path] = size
                if nextIndex < urls.count {
                    let url = urls[nextIndex]
                    group.addTask(priority: .utility) {
                        (url.standardizedFileURL.path, Self.allocatedDirectorySize(at: url))
                    }
                    nextIndex += 1
                }
            }
        }
        return result
    }

    private func fetchLatestVersions(for bundleIDs: [String]) async -> [String: String] {
        let uniqueIDs = Array(Set(bundleIDs))
        let operationLimit = min(maxConcurrentOperations, uniqueIDs.count)
        var nextIndex = 0
        var result: [String: String] = [:]

        await withTaskGroup(of: (String, String?).self) { group in
            while nextIndex < operationLimit {
                let bundleID = uniqueIDs[nextIndex]
                group.addTask {
                    (bundleID, await Self.fetchLatestVersion(bundleID: bundleID, session: self.session))
                }
                nextIndex += 1
            }
            while let (bundleID, version) = await group.next() {
                if let version { result[bundleID] = version }
                if nextIndex < uniqueIDs.count {
                    let bundleID = uniqueIDs[nextIndex]
                    group.addTask {
                        (bundleID, await Self.fetchLatestVersion(bundleID: bundleID, session: self.session))
                    }
                    nextIndex += 1
                }
            }
        }
        return result
    }

    private nonisolated static func fetchLatestVersion(
        bundleID: String,
        session: URLSession
    ) async -> String? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")
        components?.queryItems = [
            URLQueryItem(name: "bundleId", value: bundleID),
            URLQueryItem(name: "entity", value: "macSoftware")
        ]
        guard let url = components?.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 6
        do {
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = payload["results"] as? [[String: Any]] else {
                return nil
            }
            return results.first(where: { ($0["bundleId"] as? String) == bundleID })?["version"] as? String
        } catch {
            return nil
        }
    }

    private nonisolated static func allocatedDirectorySize(at root: URL) -> Int64 {
        FastDirectorySizer.allocatedSize(at: root)
    }

    private nonisolated static func isVersion(_ current: String, olderThan latest: String) -> Bool {
        let separators = CharacterSet(charactersIn: ".-_")
        let currentParts = current.components(separatedBy: separators).compactMap(Int.init)
        let latestParts = latest.components(separatedBy: separators).compactMap(Int.init)

        for index in 0..<max(currentParts.count, latestParts.count) {
            let currentPart = index < currentParts.count ? currentParts[index] : 0
            let latestPart = index < latestParts.count ? latestParts[index] : 0
            if currentPart != latestPart { return currentPart < latestPart }
        }
        return false
    }
}
