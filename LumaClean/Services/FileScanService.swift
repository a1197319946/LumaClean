import CryptoKit
import Darwin
import Foundation

actor FileScanService {
    struct FileRecord: Sendable {
        let url: URL
        let size: Int64
        let modifiedAt: Date?
        let isApplication: Bool
    }

    enum ScanError: LocalizedError {
        case noAccess

        var errorDescription: String? {
            AppText.text(.lumacleanCouldNotAccessTheSelectedFolderChooseItAgainInSettings)
        }
    }

    private let fileManager: FileManager
    private let largeFileThreshold: Int64
    private let oldFileThreshold: Int64
    private let oldFileAge: TimeInterval
    private let minimumDuplicateSize: Int64
    private let maxConcurrentHashOperations: Int

    init(
        fileManager: FileManager = .default,
        largeFileThreshold: Int64 = 100 * 1_024 * 1_024,
        oldFileThreshold: Int64 = 10 * 1_024 * 1_024,
        oldFileAge: TimeInterval = 180 * 24 * 60 * 60,
        minimumDuplicateSize: Int64 = 256 * 1_024,
        maxConcurrentHashOperations: Int = 4
    ) {
        self.fileManager = fileManager
        self.largeFileThreshold = largeFileThreshold
        self.oldFileThreshold = oldFileThreshold
        self.oldFileAge = oldFileAge
        self.minimumDuplicateSize = minimumDuplicateSize
        self.maxConcurrentHashOperations = max(1, maxConcurrentHashOperations)
    }

    func scan(
        root: URL,
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void = { _ in },
        moduleProgress: @escaping @Sendable (SmartScanModuleEvent) async -> Void = { _ in }
    ) async throws -> ScanOutput {
        let startedAt = Date()
        guard fileManager.isReadableFile(atPath: root.path) else { throw ScanError.noAccess }

        await moduleProgress(.started(
            .cleanup,
            fileName: root.lastPathComponent,
            containerPath: root.deletingLastPathComponent().path(percentEncoded: false)
        ))
        await progress(ScanProgressStatus(
            stage: .discovering,
            fractionCompleted: 0,
            filesDiscovered: 0,
            completedStageItems: 0,
            totalStageItems: nil,
            currentFileName: root.lastPathComponent,
            currentContainerPath: root.deletingLastPathComponent().path(percentEncoded: false),
            startedAt: startedAt
        ))

        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isDirectoryKey,
            .isPackageKey,
            .fileSizeKey,
            .totalFileAllocatedSizeKey,
            .contentModificationDateKey,
            .isSymbolicLinkKey
        ]
        let keySet = Set(keys)
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else { throw ScanError.noAccess }

        var records: [FileRecord] = []
        var visited = 0
        var lastProgressUpdate = Date.distantPast
        while let url = enumerator.nextObject() as? URL {
            try Task.checkCancellation()
            let name = url.lastPathComponent.lowercased()
            if name == ".git" || name == ".svn" || name == ".hg" {
                enumerator.skipDescendants()
                continue
            }
            guard let values = try? url.resourceValues(forKeys: keySet), values.isSymbolicLink != true else { continue }
            let isApplication = values.isPackage == true && url.pathExtension.lowercased() == "app"
            guard values.isRegularFile == true || isApplication else { continue }
            let size: Int64
            if isApplication {
                await progress(ScanProgressStatus(
                    stage: .discovering,
                    fractionCompleted: min(0.32, 0.32 * (1 - exp(-Double(max(1, visited)) / 4_000))),
                    filesDiscovered: visited,
                    completedStageItems: visited,
                    totalStageItems: nil,
                    currentFileName: url.lastPathComponent,
                    currentContainerPath: url.deletingLastPathComponent().path(percentEncoded: false),
                    startedAt: startedAt
                ))
                size = try directorySize(at: url)
            } else {
                size = Int64(values.fileSize ?? 0)
            }
            records.append(FileRecord(url: url, size: max(0, size), modifiedAt: values.contentModificationDate, isApplication: isApplication))
            visited += 1
            let now = Date()
            if visited == 1 || visited.isMultiple(of: 100) || now.timeIntervalSince(lastProgressUpdate) >= 0.08 {
                lastProgressUpdate = now
                let discoveryProgress = min(0.32, 0.32 * (1 - exp(-Double(visited) / 4_000)))
                await progress(ScanProgressStatus(
                    stage: .discovering,
                    fractionCompleted: discoveryProgress,
                    filesDiscovered: visited,
                    completedStageItems: visited,
                    totalStageItems: nil,
                    currentFileName: url.lastPathComponent,
                    currentContainerPath: url.deletingLastPathComponent().path(percentEncoded: false),
                    startedAt: startedAt
                ))
                await moduleProgress(.progressed(
                    .cleanup,
                    fileName: url.lastPathComponent,
                    containerPath: url.deletingLastPathComponent().path(percentEncoded: false)
                ))
                if !ProcessInfo.processInfo.arguments.contains("--ui-test-fixture") {
                    await Task.yield()
                }
            }
        }

        let regularRecords = records.filter { !$0.isApplication }
        var items: [ScanItem] = []

        let cleanupItems = try await scanClassifiedModule(
            .cleanup,
            records: regularRecords,
            root: root,
            progressRange: 0.32...0.44,
            filesDiscovered: records.count,
            startedAt: startedAt,
            progress: progress,
            moduleProgress: moduleProgress
        )
        items.append(contentsOf: cleanupItems)
        await moduleProgress(.completed(.cleanup, items: cleanupItems))

        await moduleProgress(.started(
            .security,
            fileName: root.lastPathComponent,
            containerPath: root.path(percentEncoded: false)
        ))
        let securityItems = try await scanClassifiedModule(
            .security,
            records: regularRecords,
            root: root,
            progressRange: 0.44...0.54,
            filesDiscovered: records.count,
            startedAt: startedAt,
            progress: progress,
            moduleProgress: moduleProgress
        )
        items.append(contentsOf: securityItems)
        await moduleProgress(.completed(.security, items: securityItems))

        await moduleProgress(.started(
            .startup,
            fileName: root.lastPathComponent,
            containerPath: root.path(percentEncoded: false)
        ))
        let startupItemsFromScan = try await scanClassifiedModule(
            .startup,
            records: regularRecords,
            root: root,
            progressRange: 0.54...0.62,
            filesDiscovered: records.count,
            startedAt: startedAt,
            progress: progress,
            moduleProgress: moduleProgress
        )
        let startupItemsFromLocations = scanStartupLocations(within: root)
        var combinedStartupPaths = Set(startupItemsFromScan.map { $0.url.standardizedFileURL.path })
        var startupItems = startupItemsFromScan
        for item in startupItemsFromLocations {
            let path = item.url.standardizedFileURL.path
            if !combinedStartupPaths.contains(path) {
                combinedStartupPaths.insert(path)
                startupItems.append(item)
            }
        }
        items.append(contentsOf: startupItems)
        await moduleProgress(.completed(.startup, items: startupItems))

        await moduleProgress(.started(
            .applications,
            fileName: root.lastPathComponent,
            containerPath: root.path(percentEncoded: false)
        ))
        await progress(ScanProgressStatus(
            stage: .applications,
            fractionCompleted: 0.64,
            filesDiscovered: records.count,
            completedStageItems: 0,
            totalStageItems: records.filter(\.isApplication).count,
            currentFileName: root.lastPathComponent,
            currentContainerPath: root.path(percentEncoded: false),
            startedAt: startedAt
        ))
        let applicationItems = records.filter(\.isApplication).map { record in
            ScanItem(
                url: record.url,
                size: record.size,
                modifiedAt: record.modifiedAt,
                category: .applicationBundles,
                safety: .review,
                reasonKey: .applicationBundleReviewItsVersionAndSourceBeforeMovingItToTrash
            )
        }
        let leftoverItems = try scanApplicationLeftovers(within: root)
        let applicationModuleItems = applicationItems + leftoverItems
        items.append(contentsOf: applicationModuleItems)
        await moduleProgress(.completed(.applications, items: applicationModuleItems))

        await moduleProgress(.started(
            .organizer,
            fileName: root.lastPathComponent,
            containerPath: root.path(percentEncoded: false)
        ))
        let duplicateCandidates = regularRecords.filter {
            !isSafeJunk($0.url, relativeTo: root)
        }
        let duplicateGroups = try await findDuplicates(
            in: duplicateCandidates,
            filesDiscovered: records.count,
            startedAt: startedAt,
            progress: progress
        )
        let duplicateURLs = Set(duplicateGroups.flatMap { $0 })
        let now = Date()
        var organizerItems: [ScanItem] = []

        let recordsByURL = Dictionary(uniqueKeysWithValues: regularRecords.map { ($0.url, $0) })
        let modifiedDates = Dictionary(uniqueKeysWithValues: regularRecords.map { ($0.url, $0.modifiedAt ?? .distantPast) })
        for group in duplicateGroups {
            let sorted = group.sorted { modifiedDates[$0, default: .distantPast] > modifiedDates[$1, default: .distantPast] }
            let groupID = sorted.first.map { digestLabel(for: $0) } ?? UUID().uuidString
            for (index, url) in sorted.enumerated() {
                guard let record = recordsByURL[url] else { continue }
                organizerItems.append(ScanItem(
                    url: url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    category: .duplicateFiles,
                    safety: index == 0 ? .protected : .review,
                    reasonKey: index == 0
                        ? .newestCopyKeptAutomatically
                        : .byteForByteDuplicateAnotherCopyIsProtected,
                    duplicateGroup: groupID
                ))
            }
        }

        await progress(ScanProgressStatus(
            stage: .analyzingImages,
            fractionCompleted: 0.92,
            filesDiscovered: records.count,
            completedStageItems: 0,
            totalStageItems: nil,
            currentFileName: root.lastPathComponent,
            currentContainerPath: root.path(percentEncoded: false),
            startedAt: startedAt
        ))
        let claimedPaths = Set(items.map { $0.url.standardizedFileURL.path })
        let isUITest = ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
        let similarImageGroups = isUITest ? [] : await SimilarImageAnalysisService.similarImageGroups(
            in: regularRecords
                .filter { !duplicateURLs.contains($0.url) }
                .filter { !claimedPaths.contains($0.url.standardizedFileURL.path) }
                .map(\.url)
        )

        var similarImagePaths = Set<String>()
        for group in similarImageGroups {
            let candidates = group.compactMap { recordsByURL[$0] }
                .sorted {
                    if $0.size != $1.size { return $0.size > $1.size }
                    return ($0.modifiedAt ?? .distantPast) > ($1.modifiedAt ?? .distantPast)
                }
            let groupID = candidates.first.map { digestLabel(for: $0.url) } ?? UUID().uuidString
            for (index, record) in candidates.enumerated() {
                similarImagePaths.insert(record.url.standardizedFileURL.path)
                organizerItems.append(ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    category: .similarImages,
                    safety: index == 0 ? .protected : .review,
                    reasonKey: index == 0
                        ? .bestReferenceKeptAutomatically
                        : .visuallySimilarToAProtectedReferenceCompareBothBeforeRemoving,
                    duplicateGroup: groupID
                ))
            }
        }

        for record in regularRecords
            where !duplicateURLs.contains(record.url)
                && !claimedPaths.contains(record.url.standardizedFileURL.path) {
            if similarImagePaths.contains(record.url.standardizedFileURL.path) {
                continue
            } else if classification(for: record.url, relativeTo: root) != nil {
                continue
            } else if record.size >= largeFileThreshold {
                organizerItems.append(ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    category: .largeFiles,
                    safety: .review,
                    reasonKey: .largePersonalFileOpenOrRevealItBeforeRemoving
                ))
            } else if record.size >= oldFileThreshold,
                      let modifiedAt = record.modifiedAt,
                      now.timeIntervalSince(modifiedAt) >= oldFileAge {
                organizerItems.append(ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    category: .oldFiles,
                    safety: .review,
                    reasonKey: .notModifiedForAtLeastSixMonths
                ))
            }
        }
        items.append(contentsOf: organizerItems)
        await moduleProgress(.completed(.organizer, items: organizerItems))
        await progress(ScanProgressStatus(
            stage: .finalizing,
            fractionCompleted: 0.98,
            filesDiscovered: records.count,
            completedStageItems: items.count,
            totalStageItems: items.count,
            currentFileName: root.lastPathComponent,
            currentContainerPath: root.path(percentEncoded: false),
            startedAt: startedAt
        ))

        let safeBytes = items.filter { $0.safety == .safe }.reduce(Int64(0)) { $0 + $1.size }
        let reviewBytes = items.filter { $0.safety == .review }.reduce(Int64(0)) { $0 + $1.size }
        let protectedBytes = items.filter { $0.safety == .protected }.reduce(Int64(0)) { $0 + $1.size }
        let summary = ScanSummary(
            rootName: root.lastPathComponent,
            filesScanned: records.count,
            totalBytesScanned: records.reduce(Int64(0)) { $0 + $1.size },
            safeBytes: safeBytes,
            reviewBytes: reviewBytes,
            protectedBytes: protectedBytes,
            startedAt: startedAt,
            finishedAt: .now
        )
        await progress(ScanProgressStatus(
            stage: .finalizing,
            fractionCompleted: 1,
            filesDiscovered: records.count,
            completedStageItems: items.count,
            totalStageItems: items.count,
            currentFileName: root.lastPathComponent,
            currentContainerPath: root.path(percentEncoded: false),
            startedAt: startedAt
        ))
        return ScanOutput(items: items.sorted { $0.size > $1.size }, summary: summary)
    }

    private func scanClassifiedModule(
        _ module: SmartScanModule,
        records: [FileRecord],
        root: URL,
        progressRange: ClosedRange<Double>,
        filesDiscovered: Int,
        startedAt: Date,
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void,
        moduleProgress: @escaping @Sendable (SmartScanModuleEvent) async -> Void
    ) async throws -> [ScanItem] {
        var output: [ScanItem] = []
        let total = max(1, records.count)
        let stage: ScanProgressStage
        switch module {
        case .cleanup: stage = .cleanup
        case .security: stage = .security
        case .startup: stage = .startup
        case .applications: stage = .applications
        case .organizer: stage = .finalizing
        }

        for (index, record) in records.enumerated() {
            try Task.checkCancellation()
            if let classification = classification(for: record.url, relativeTo: root),
               classification.category.section == module.section {
                output.append(ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    category: classification.category,
                    safety: classification.safety,
                    reasonKey: classification.category.explanationKey
                ))
            }

            if index == 0 || index.isMultiple(of: 100) || index == records.count - 1 {
                let fraction = progressRange.lowerBound
                    + Double(index + 1) / Double(total)
                    * (progressRange.upperBound - progressRange.lowerBound)
                let containerPath = record.url.deletingLastPathComponent().path(percentEncoded: false)
                await progress(ScanProgressStatus(
                    stage: stage,
                    fractionCompleted: fraction,
                    filesDiscovered: filesDiscovered,
                    completedStageItems: index + 1,
                    totalStageItems: records.count,
                    currentFileName: record.url.lastPathComponent,
                    currentContainerPath: containerPath,
                    startedAt: startedAt
                ))
                await moduleProgress(.progressed(
                    module,
                    fileName: record.url.lastPathComponent,
                    containerPath: containerPath
                ))
                if !ProcessInfo.processInfo.arguments.contains("--ui-test-fixture") {
                    await Task.yield()
                }
            }
        }
        return output
    }

    private func findDuplicates(
        in records: [FileRecord],
        filesDiscovered: Int,
        startedAt: Date,
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void
    ) async throws -> [[URL]] {
        let candidates = Dictionary(grouping: records.filter { $0.size >= minimumDuplicateSize }, by: \.size)
            .values
            .filter { $0.count > 1 }
        let quickCandidates = candidates.flatMap { $0 }
        guard !quickCandidates.isEmpty else {
            await progress(ScanProgressStatus(
                stage: .comparingDuplicates,
                fractionCompleted: 0.91,
                filesDiscovered: filesDiscovered,
                completedStageItems: 0,
                totalStageItems: 0,
                currentFileName: "—",
                currentContainerPath: "",
                startedAt: startedAt
            ))
            return []
        }

        let quickDigests = try await hashRecords(
            quickCandidates,
            mode: .sample,
            progressStart: 0.70,
            progressSpan: 0.11,
            filesDiscovered: filesDiscovered,
            startedAt: startedAt,
            progress: progress
        )
        let quickGroups = Dictionary(grouping: quickDigests) {
            "\($0.record.size):\($0.digest)"
        }.values.filter { $0.count > 1 }

        var duplicateGroups: [[URL]] = []
        var fullHashCandidates: [FileRecord] = []
        for group in quickGroups {
            if group[0].record.size <= HashMode.sampleByteLimit * 2 {
                duplicateGroups.append(group.map { $0.record.url })
            } else {
                fullHashCandidates.append(contentsOf: group.map(\.record))
            }
        }

        guard !fullHashCandidates.isEmpty else { return duplicateGroups }
        let fullDigests = try await hashRecords(
            fullHashCandidates,
            mode: .full,
            progressStart: 0.81,
            progressSpan: 0.10,
            filesDiscovered: filesDiscovered,
            startedAt: startedAt,
            progress: progress
        )
        let fullGroups = Dictionary(grouping: fullDigests) {
            "\($0.record.size):\($0.digest)"
        }.values.filter { $0.count > 1 }
        duplicateGroups.append(contentsOf: fullGroups.map { $0.map { $0.record.url } })
        return duplicateGroups
    }

    private func hashRecords(
        _ records: [FileRecord],
        mode: HashMode,
        progressStart: Double,
        progressSpan: Double,
        filesDiscovered: Int,
        startedAt: Date,
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void
    ) async throws -> [DigestRecord] {
        let operationLimit = min(maxConcurrentHashOperations, records.count)
        var nextIndex = 0
        var completed = 0
        var digests: [DigestRecord] = []
        var lastProgressUpdate = Date.distantPast

        try await withThrowingTaskGroup(of: DigestRecord?.self) { group in
            while nextIndex < operationLimit {
                let record = records[nextIndex]
                group.addTask(priority: .utility) { try Self.digest(record, mode: mode) }
                nextIndex += 1
            }

            while let digest = try await group.next() {
                try Task.checkCancellation()
                completed += 1
                if let digest { digests.append(digest) }
                let current = digest?.record ?? records[min(completed - 1, records.count - 1)]
                let now = Date()
                if completed == records.count || now.timeIntervalSince(lastProgressUpdate) >= 0.05 {
                    lastProgressUpdate = now
                    await progress(ScanProgressStatus(
                        stage: .comparingDuplicates,
                        fractionCompleted: min(0.91, progressStart + Double(completed) / Double(records.count) * progressSpan),
                        filesDiscovered: filesDiscovered,
                        completedStageItems: completed,
                        totalStageItems: records.count,
                        currentFileName: current.url.lastPathComponent,
                        currentContainerPath: current.url.deletingLastPathComponent().path(percentEncoded: false),
                        startedAt: startedAt
                    ))
                }

                if nextIndex < records.count {
                    let record = records[nextIndex]
                    group.addTask(priority: .utility) { try Self.digest(record, mode: mode) }
                    nextIndex += 1
                }
            }
        }
        return digests
    }

    private nonisolated static func digest(_ record: FileRecord, mode: HashMode) throws -> DigestRecord? {
        do {
            let digest: String
            switch mode {
            case .sample: digest = try sampleHash(record.url, size: record.size)
            case .full: digest = try fullHash(record.url)
            }
            return DigestRecord(record: record, digest: digest)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return nil
        }
    }

    private nonisolated static func fullHash(_ url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while autoreleasepool(invoking: {
            if Task.isCancelled { return false }
            let data = try? handle.read(upToCount: 1_048_576)
            guard let data, !data.isEmpty else { return false }
            hasher.update(data: data)
            return true
        }) { }
        try Task.checkCancellation()
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private nonisolated static func sampleHash(_ url: URL, size: Int64) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let sampleSize = HashMode.sampleByteLimit
        var hasher = SHA256()
        if let start = try handle.read(upToCount: Int(sampleSize)) { hasher.update(data: start) }
        if size > sampleSize {
            try handle.seek(toOffset: UInt64(max(sampleSize, size - sampleSize)))
            if let end = try handle.read(upToCount: Int(sampleSize)) { hasher.update(data: end) }
        }
        try Task.checkCancellation()
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private enum HashMode: Sendable {
        case sample
        case full

        static let sampleByteLimit: Int64 = 64 * 1_024
    }

    private struct DigestRecord: Sendable {
        let record: FileRecord
        let digest: String
    }

    private func isSafeJunk(_ url: URL, relativeTo root: URL) -> Bool {
        let absolutePath = url.standardizedFileURL.path.lowercased()
        if absolutePath.contains("/library/caches/") || absolutePath.contains("/library/logs/") {
            return true
        }

        let rootPath = root.standardizedFileURL.path
        guard url.standardizedFileURL.path.hasPrefix(rootPath) else { return false }
        let relativePath = String(url.standardizedFileURL.path.dropFirst(rootPath.count))
        let parentComponents = URL(fileURLWithPath: relativePath)
            .deletingLastPathComponent()
            .pathComponents
            .map { $0.lowercased() }
        return parentComponents.contains("caches")
            || parentComponents.contains("cache")
            || parentComponents.contains("logs")
            || parentComponents.contains("tmp")
            || parentComponents.contains("temp")
    }

    private func classification(
        for url: URL,
        relativeTo root: URL
    ) -> (category: ScanCategory, safety: SafetyLevel)? {
        let path = url.standardizedFileURL.path.lowercased()
        let ext = url.pathExtension.lowercased()
        let category: ScanCategory?

        if path.contains("/library/developer/xcode/")
            || path.contains("/deriveddata/")
            || path.contains("/ios devicesupport/") {
            category = .xcodeJunk
        } else if path.contains("/node_modules/")
                    || path.contains("/.next/")
                    || path.contains("/.venv/") {
            category = .projectBuildCache
        } else if path.contains("/.npm/")
                    || path.contains("/.cache/uv/")
                    || path.contains("/library/pnpm/")
                    || path.contains("/caches/homebrew/") {
            category = .packageCache
        } else if path.contains("shipit")
                    || path.contains("/updater/")
                    || path.contains("/updatecache/") {
            category = .appUpdaterCache
        } else if path.contains("/library/application support/mobilesync/backup/") {
            category = .iosBackups
        } else if path.contains("/library/mail/")
                    || path.contains("/library/mail downloads/") {
            category = .mailAttachments
        } else if path.contains("/containers/com.tencent.xinwechat/")
                    || path.contains("/containers/5zsl2cju2t.com.dingtalk") {
            category = .chatCaches
        } else if path.contains("/library/application support/google/chrome/")
                    && path.contains("/extensions/") {
            category = .browserExtensions
        } else if path.contains("/library/application support/microsoft edge/")
                    && path.contains("/extensions/") {
            category = .browserExtensions
        } else if path.contains("/service worker/")
                    || path.contains("/library/webkit/")
                    || path.contains("/library/httpstorages/") {
            category = .privacyData
        } else if path.contains("/library/launchagents/") {
            category = .loginItems
        } else if path.contains("/launchagents/")
                    || path.contains("/launchdaemons/") {
            category = .backgroundItems
        } else if path.contains("/com.docker.docker/")
                    || path.contains("/docker desktop/") {
            category = .dockerData
        } else if path.contains("/.trash/") {
            category = .trash
        } else if Self.shouldSurfaceQuarantine(for: url, normalizedPath: path, extension: ext) {
            category = .quarantineItems
        } else if path.contains("/downloads/")
                    && Set(["dmg", "pkg", "zip", "rar", "7z", "iso"]).contains(ext) {
            category = .downloadsInstallers
        } else if path.contains("/library/logs/") || path.contains("/logs/") {
            category = .systemLogs
        } else if path.contains("/library/caches/google/")
                    || path.contains("/library/caches/com.google.")
                    || path.contains("/library/caches/com.microsoft.") {
            category = .browserCache
        } else if isSafeJunk(url, relativeTo: root) {
            category = .systemCache
        } else {
            category = nil
        }

        guard let category else { return nil }
        let safety: SafetyLevel
        switch category {
        case .browserExtensions, .dockerData, .iosBackups, .trash, .timeMachineSnapshots:
            safety = .protected
        default:
            safety = category.isAutomaticallySelectable ? .safe : .review
        }
        return (category, safety)
    }

    private nonisolated static func hasExtendedAttribute(named name: String, at url: URL) -> Bool {
        url.path.withCString { path in
            name.withCString { attribute in
                getxattr(path, attribute, nil, 0, 0, 0) >= 0
            }
        }
    }

    private nonisolated static func shouldSurfaceQuarantine(
        for url: URL,
        normalizedPath: String,
        extension fileExtension: String
    ) -> Bool {
        let reviewableExtensions = Set([
            "dmg", "pkg", "mpkg", "command", "tool", "sh", "jar", "workflow"
        ])
        let archiveExtensions = Set(["zip", "rar", "7z", "iso"])
        let isReviewableType = reviewableExtensions.contains(fileExtension)
            || (normalizedPath.contains("/downloads/") && archiveExtensions.contains(fileExtension))
        return isReviewableType
            && hasExtendedAttribute(named: "com.apple.quarantine", at: url)
    }

    private func scanApplicationLeftovers(within authorizedRoot: URL) throws -> [ScanItem] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let eligibleRoots = [
            home.appending(path: "Library/Application Support", directoryHint: .isDirectory),
            home.appending(path: "Library/Caches", directoryHint: .isDirectory),
            home.appending(path: "Library/Preferences", directoryHint: .isDirectory)
        ].filter {
            CleanupPathPolicy.isSameOrDescendant($0, of: authorizedRoot)
                && fileManager.fileExists(atPath: $0.path)
        }
        guard !eligibleRoots.isEmpty else { return [] }

        let installedApps = installedApplicationIndex()
        var output: [ScanItem] = []

        for root in eligibleRoots {
            try Task.checkCancellation()
            guard let children = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for child in children {
                try Task.checkCancellation()
                guard !installedApps.matches(child),
                      (try? child.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) != true else {
                    continue
                }
                let size: Int64
                if (try? child.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    size = try directorySize(at: child)
                } else {
                    let values = try? child.resourceValues(forKeys: [.fileAllocatedSizeKey, .totalFileAllocatedSizeKey])
                    size = Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
                }
                guard size > 50 * 1_024 * 1_024 else { continue }
                output.append(ScanItem(
                    url: child,
                    size: size,
                    modifiedAt: nil,
                    category: .appLeftovers,
                    safety: .review,
                    reasonKey: .possibleSupportDataLeftByAnApplicationThatIsNoLongerInstalledConfirmTheNameAndPathFirst
                ))
            }
        }
        return output
    }

    private func scanStartupLocations(within root: URL) -> [ScanItem] {
        let isUITest = ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
        guard !isUITest else { return [] }
        let home = FileManager.default.homeDirectoryForCurrentUser
        let candidateDirs = [
            home.appending(path: "Library/LaunchAgents", directoryHint: .isDirectory),
            URL(fileURLWithPath: "/Library/LaunchAgents", isDirectory: true),
            URL(fileURLWithPath: "/Library/LaunchDaemons", isDirectory: true)
        ].filter { CleanupPathPolicy.isSameOrDescendant($0, of: root) || root.path == "/" || root.path == home.path }
        
        var output: [ScanItem] = []
        for dir in candidateDirs {
            guard fileManager.fileExists(atPath: dir.path) else { continue }
            guard let files = try? fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for file in files where file.pathExtension.lowercased() == "plist" {
                let isDaemon = dir.path.lowercased().contains("launchdaemons")
                let category: ScanCategory = isDaemon ? .backgroundItems : .loginItems
                let size = Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
                let modDate = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
                output.append(ScanItem(
                    url: file,
                    size: size,
                    modifiedAt: modDate,
                    category: category,
                    safety: .review,
                    reasonKey: category.explanationKey
                ))
            }
        }
        return output
    }

    private struct InstalledApplicationIndex {
        var aliases = Set<String>()
        var bundleIdentifiers = Set<String>()

        func matches(_ url: URL) -> Bool {
            let rawName = url.deletingPathExtension().lastPathComponent.lowercased()
            let normalizedName = FileScanService.normalizedApplicationCandidate(url)
            if aliases.contains(rawName) || aliases.contains(normalizedName) {
                return true
            }
            return bundleIdentifiers.contains {
                rawName == $0 || rawName.hasPrefix($0 + ".")
            }
        }
    }

    private func installedApplicationIndex() -> InstalledApplicationIndex {
        let isUITest = ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
        guard !isUITest else { return InstalledApplicationIndex() }
        let roots = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser
                .appending(path: "Applications", directoryHint: .isDirectory)
        ]
        var index = InstalledApplicationIndex()

        for root in roots where fileManager.fileExists(atPath: root.path) {
            guard let apps = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { continue }
            for app in apps where app.pathExtension.lowercased() == "app" {
                index.aliases.insert(app.deletingPathExtension().lastPathComponent.lowercased())
                guard let bundle = Bundle(url: app) else { continue }
                for key in ["CFBundleDisplayName", "CFBundleName"] {
                    if let value = bundle.object(forInfoDictionaryKey: key) as? String {
                        index.aliases.insert(value.lowercased())
                    }
                }
                if let identifier = bundle.bundleIdentifier?.lowercased(), !identifier.isEmpty {
                    index.bundleIdentifiers.insert(identifier)
                    if let productName = identifier.split(separator: ".").last {
                        index.aliases.insert(String(productName))
                    }
                }
            }
        }
        return index
    }

    private nonisolated static func normalizedApplicationCandidate(_ url: URL) -> String {
        var name = url.deletingPathExtension().lastPathComponent.lowercased()
        for prefix in ["com.", "org.", "io.", "net."] where name.hasPrefix(prefix) {
            name = name.split(separator: ".").last.map(String.init) ?? name
        }
        return name
            .replacingOccurrences(of: " cache", with: "")
            .replacingOccurrences(of: " caches", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func digestLabel(for url: URL) -> String {
        Data(url.path.utf8).base64EncodedString()
    }

    private func directorySize(at root: URL) throws -> Int64 {
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey, .isSymbolicLinkKey]
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles],
            errorHandler: { _, _ in true }
        ) else { return 0 }

        var total: Int64 = 0
        var visited = 0
        while let url = enumerator.nextObject() as? URL {
            visited += 1
            if visited.isMultiple(of: 200) { try Task.checkCancellation() }
            guard let values = try? url.resourceValues(forKeys: Set(keys)),
                  values.isRegularFile == true,
                  values.isSymbolicLink != true else { continue }
            total += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
        }
        try Task.checkCancellation()
        return max(0, total)
    }
}
