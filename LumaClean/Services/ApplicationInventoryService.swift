import Foundation

enum ApplicationInventoryService {
    static func scan(urls: [URL]) async -> [InstalledApplication] {
        await Task.detached(priority: .utility) {
            urls.compactMap { url in
                guard url.pathExtension.lowercased() == "app" else { return nil }
                let bundle = Bundle(url: url)
                let version = bundle?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                    ?? bundle?.object(forInfoDictionaryKey: "CFBundleVersion") as? String
                    ?? AppText.text(.unknown)
                let build = bundle?.object(forInfoDictionaryKey: "CFBundleVersion") as? String
                let hasReceipt = FileManager.default.fileExists(
                    atPath: url.appending(path: "Contents/_MASReceipt/receipt").path
                )
                let hasUpdateFeed = (bundle?.object(forInfoDictionaryKey: "SUFeedURL") as? String)?.isEmpty == false
                let source: InstalledApplicationSource = hasReceipt
                    ? .appStore
                    : (hasUpdateFeed ? .selfUpdating : .manual)
                return InstalledApplication(
                    url: url,
                    name: bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                        ?? bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String
                        ?? url.deletingPathExtension().lastPathComponent,
                    bundleIdentifier: bundle?.bundleIdentifier,
                    version: version,
                    build: build,
                    source: source,
                    size: allocatedSize(at: url)
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value
    }

    private static func allocatedSize(at root: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in enumerator {
            if Task.isCancelled { break }
            let values = try? url.resourceValues(forKeys: [
                .isRegularFileKey,
                .fileAllocatedSizeKey,
                .totalFileAllocatedSizeKey
            ])
            guard values?.isRegularFile == true else { continue }
            total += Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        }
        return total
    }
}
