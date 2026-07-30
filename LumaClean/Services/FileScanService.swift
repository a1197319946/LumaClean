import CryptoKit
import CoreServices
import Darwin
import Foundation

enum FastDirectorySizer {
    struct Measurement: Sendable {
        let allocatedBytes: Int64
        let fileCount: Int
    }

    struct ChildMeasurement: Sendable {
        let url: URL
        let allocatedBytes: Int64
        let fileCount: Int
    }

    private struct BulkDirectoryEntry {
        let name: String
        let objectType: UInt32
        let allocatedBytes: Int64
    }

    private struct PendingDirectory {
        let url: URL
        let firstChildName: String?
    }

    static func measure(
        at root: URL,
        allowingContainerTraversal: Bool = false
    ) throws -> Measurement {
        let measurements = try walk(
            root: root,
            aggregatesChildren: false,
            allowingContainerTraversal: allowingContainerTraversal
        )
        let measurement = measurements[""]
            ?? Measurement(allocatedBytes: 0, fileCount: 0)
        guard measurement.allocatedBytes == 0 else {
            return measurement
        }
        let fallback = try logicalSizeMeasurement(
            at: root,
            allowingContainerTraversal: allowingContainerTraversal
        )
        return fallback.fileCount > 0 ? fallback : measurement
    }

    static func allocatedSize(at root: URL) -> Int64 {
        (try? measure(at: root).allocatedBytes) ?? 0
    }

    static func measureChildren(at root: URL) throws -> [ChildMeasurement] {
        let root = root.standardizedFileURL
        return try walk(
            root: root,
            aggregatesChildren: true,
            allowingContainerTraversal: false
        ).map { childName, measurement in
            ChildMeasurement(
                url: root.appending(path: childName),
                allocatedBytes: max(0, measurement.allocatedBytes),
                fileCount: measurement.fileCount
            )
        }
    }

    static func measureChildrenWithFallback(
        at root: URL
    ) throws -> [ChildMeasurement] {
        let fastMeasurements = try measureChildren(at: root)
        guard !fastMeasurements.contains(where: {
            $0.fileCount > 0 && $0.allocatedBytes == 0
        }) else {
            return try measureChildrenIndividually(at: root)
        }
        guard fastMeasurements.isEmpty else {
            return fastMeasurements
        }
        return try measureChildrenIndividually(at: root)
    }

    private static func measureChildrenIndividually(
        at root: URL
    ) throws -> [ChildMeasurement] {
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .fileSizeKey
        ]
        let children = try FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: Array(keys),
            options: []
        )
        return try children.compactMap { child in
            try Task.checkCancellation()
            guard !isPrivacyRestrictedContainerData(child),
                  let values = try? child.resourceValues(forKeys: keys),
                  values.isSymbolicLink != true else {
                return nil
            }
            if values.isDirectory == true {
                let measurement = try measure(at: child)
                guard measurement.fileCount > 0 else { return nil }
                return ChildMeasurement(
                    url: child,
                    allocatedBytes: measurement.allocatedBytes,
                    fileCount: measurement.fileCount
                )
            }
            guard values.isRegularFile == true else { return nil }
            let allocatedBytes = values.totalFileAllocatedSize
                ?? values.fileAllocatedSize
                ?? values.fileSize
                ?? 0
            return ChildMeasurement(
                url: child,
                allocatedBytes: Int64(max(0, allocatedBytes)),
                fileCount: 1
            )
        }
    }

    private static func walk(
        root: URL,
        aggregatesChildren: Bool,
        allowingContainerTraversal: Bool
    ) throws -> [String: Measurement] {
        try Task.checkCancellation()
        var attributes = bulkAttributeList()
        var buffer = [UInt8](repeating: 0, count: 64 * 1_024)
        var pending = [
            PendingDirectory(
                url: root.standardizedFileURL,
                firstChildName: nil
            )
        ]
        var measurements: [String: Measurement] = [:]
        var filesVisited = 0
        var directoriesVisited = 0

        while let directory = pending.popLast() {
            let entries = readDirectoryEntries(
                at: directory.url,
                attributes: &attributes,
                buffer: &buffer
            )
            directoriesVisited += 1
            if directoriesVisited.isMultiple(of: 128) {
                try Task.checkCancellation()
            }

            for entry in entries {
                let firstChildName = directory.firstChildName ?? entry.name
                guard !firstChildName.isEmpty else { continue }
                if entry.objectType == UInt32(VDIR.rawValue) {
                    let childURL = directory.url.appending(
                        path: entry.name,
                        directoryHint: .isDirectory
                    )
                    guard allowingContainerTraversal
                            || !isPrivacyRestrictedContainerData(childURL) else {
                        continue
                    }
                    pending.append(PendingDirectory(
                        url: childURL,
                        firstChildName: firstChildName
                    ))
                } else if entry.objectType == UInt32(VREG.rawValue) {
                    let key = aggregatesChildren ? firstChildName : ""
                    let current = measurements[key]
                        ?? Measurement(allocatedBytes: 0, fileCount: 0)
                    measurements[key] = Measurement(
                        allocatedBytes: current.allocatedBytes
                            + max(0, entry.allocatedBytes),
                        fileCount: current.fileCount + 1
                    )
                    filesVisited += 1
                    if filesVisited.isMultiple(of: 512) {
                        try Task.checkCancellation()
                    }
                }
            }
        }
        return measurements
    }

    private static func logicalSizeMeasurement(
        at root: URL,
        allowingContainerTraversal: Bool
    ) throws -> Measurement {
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileSizeKey
        ]
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else {
            return Measurement(allocatedBytes: 0, fileCount: 0)
        }
        var bytes: Int64 = 0
        var fileCount = 0
        while let url = enumerator.nextObject() as? URL {
            try Task.checkCancellation()
            if !allowingContainerTraversal
                && isPrivacyRestrictedContainerData(url) {
                enumerator.skipDescendants()
                continue
            }
            guard let values = try? url.resourceValues(forKeys: keys),
                  values.isSymbolicLink != true else {
                continue
            }
            if values.isDirectory == true {
                continue
            }
            guard values.isRegularFile == true else { continue }
            bytes += Int64(max(0, values.fileSize ?? 0))
            fileCount += 1
        }
        return Measurement(
            allocatedBytes: bytes,
            fileCount: fileCount
        )
    }

    static func isPrivacyRestrictedContainerData(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.path.lowercased()
        let marker = "/library/containers/"
        let currentIdentifier = Bundle.main.bundleIdentifier?.lowercased()
        var searchStart = path.startIndex
        while let containerRange = path.range(
            of: marker,
            range: searchStart..<path.endIndex
        ) {
            let suffix = path[containerRange.upperBound...]
            let components = suffix.split(separator: "/", omittingEmptySubsequences: true)
            if components.count >= 2, components[1] == "data" {
                let containerIdentifier = String(components[0])
                if containerIdentifier != currentIdentifier {
                    return true
                }
            }
            searchStart = containerRange.upperBound
        }
        return path.contains("/library/group containers")
            || path.contains("/library/mobile documents")
            || path.contains("/library/cloudstorage")
    }

    private static func bulkAttributeList() -> attrlist {
        var attributes = attrlist()
        attributes.bitmapcount = UInt16(ATTR_BIT_MAP_COUNT)
        attributes.commonattr = UInt32(ATTR_CMN_RETURNED_ATTRS)
            | UInt32(ATTR_CMN_ERROR)
            | UInt32(ATTR_CMN_NAME)
            | UInt32(ATTR_CMN_OBJTYPE)
        attributes.fileattr = UInt32(ATTR_FILE_ALLOCSIZE)
        return attributes
    }

    private static func readDirectoryEntries(
        at directory: URL,
        attributes: inout attrlist,
        buffer: inout [UInt8]
    ) -> [BulkDirectoryEntry] {
        let descriptor = directory.path.withCString {
            open(
                $0,
                O_RDONLY | O_CLOEXEC | O_DIRECTORY | O_NOFOLLOW | O_NONBLOCK
            )
        }
        guard descriptor >= 0 else { return [] }
        defer { close(descriptor) }

        var entries: [BulkDirectoryEntry] = []
        while true {
            let count = buffer.withUnsafeMutableBytes {
                getattrlistbulk(
                    descriptor,
                    &attributes,
                    $0.baseAddress,
                    $0.count,
                    UInt64(FSOPT_PACK_INVAL_ATTRS)
                )
            }
            guard count >= 0 else { return entries }
            guard count > 0 else { return entries }

            buffer.withUnsafeBytes { rawBuffer in
                guard let bufferStart = rawBuffer.baseAddress else { return }
                var entryOffset = 0
                for _ in 0..<count {
                    guard entryOffset + MemoryLayout<UInt32>.size <= rawBuffer.count else {
                        return
                    }
                    let entryStart = bufferStart.advanced(by: entryOffset)
                    let length = Int(entryStart.load(as: UInt32.self))
                    guard length >= 48, entryOffset + length <= rawBuffer.count else {
                        return
                    }

                    var fieldOffset = MemoryLayout<UInt32>.size
                    let returned = entryStart
                        .advanced(by: fieldOffset)
                        .load(as: attribute_set_t.self)
                    fieldOffset += MemoryLayout<attribute_set_t>.size
                    let entryError = entryStart
                        .advanced(by: fieldOffset)
                        .load(as: UInt32.self)
                    fieldOffset += MemoryLayout<UInt32>.size
                    let nameField = entryStart.advanced(by: fieldOffset)
                    let nameReference = nameField.load(as: attrreference_t.self)
                    fieldOffset += MemoryLayout<attrreference_t>.size
                    let objectType = entryStart
                        .advanced(by: fieldOffset)
                        .load(as: UInt32.self)
                    fieldOffset += MemoryLayout<UInt32>.size
                    let allocatedBytes = entryStart
                        .advanced(by: fieldOffset)
                        .load(as: Int64.self)

                    let nameOffset = fieldOffset
                        - MemoryLayout<UInt32>.size
                        - MemoryLayout<attrreference_t>.size
                        + Int(nameReference.attr_dataoffset)
                    let nameLength = Int(nameReference.attr_length)
                    if entryError == 0,
                       returned.commonattr & UInt32(ATTR_CMN_NAME) != 0,
                       returned.commonattr & UInt32(ATTR_CMN_OBJTYPE) != 0,
                       nameOffset >= 0,
                       nameLength > 0,
                       nameOffset + nameLength <= length {
                        let name = String(
                            cString: nameField
                                .advanced(by: Int(nameReference.attr_dataoffset))
                                .assumingMemoryBound(to: CChar.self)
                        )
                        if name != "." && name != ".." {
                            entries.append(BulkDirectoryEntry(
                                name: name,
                                objectType: objectType,
                                allocatedBytes: returned.fileattr
                                    & UInt32(ATTR_FILE_ALLOCSIZE) != 0
                                    ? max(0, allocatedBytes)
                                    : 0
                            ))
                        }
                    }
                    entryOffset += length
                }
            }
        }
    }
}

private actor ScanProgressLedger {
    private var maximumFilesByModule: [SmartScanModule: Int] = [:]

    func record(_ count: Int, for module: SmartScanModule) {
        maximumFilesByModule[module] = max(
            maximumFilesByModule[module, default: 0],
            count
        )
    }

    var totalFiles: Int {
        maximumFilesByModule.values.reduce(0, +)
    }
}

actor FileScanService {
    struct FileRecord: Sendable {
        let url: URL
        let size: Int64
        let modifiedAt: Date?
        let lastAccessedAt: Date?
        let isApplication: Bool
        let fileCount: Int

        init(
            url: URL,
            size: Int64,
            modifiedAt: Date?,
            lastAccessedAt: Date? = nil,
            isApplication: Bool,
            fileCount: Int = 1
        ) {
            self.url = url
            self.size = size
            self.modifiedAt = modifiedAt
            self.lastAccessedAt = lastAccessedAt
            self.isApplication = isApplication
            self.fileCount = max(1, fileCount)
        }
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
    private let applicationLeftoverThreshold: Int64
    private let maxConcurrentHashOperations: Int
    private let maxConcurrentDirectoryMeasurements: Int
    private let homeDirectory: URL
    private let protectedApplicationDataHome: URL

    init(
        fileManager: FileManager = .default,
        largeFileThreshold: Int64 = 100 * 1_024 * 1_024,
        oldFileThreshold: Int64 = 10 * 1_024 * 1_024,
        oldFileAge: TimeInterval = 180 * 24 * 60 * 60,
        minimumDuplicateSize: Int64 = 256 * 1_024,
        applicationLeftoverThreshold: Int64 = 50 * 1_024 * 1_024,
        maxConcurrentHashOperations: Int = 4,
        maxConcurrentDirectoryMeasurements: Int = 8,
        homeDirectory: URL? = nil,
        protectedApplicationDataHome: URL? = nil
    ) {
        self.fileManager = fileManager
        self.largeFileThreshold = largeFileThreshold
        self.oldFileThreshold = oldFileThreshold
        self.oldFileAge = oldFileAge
        self.minimumDuplicateSize = minimumDuplicateSize
        self.applicationLeftoverThreshold = max(
            0,
            applicationLeftoverThreshold
        )
        self.maxConcurrentHashOperations = max(1, maxConcurrentHashOperations)
        self.maxConcurrentDirectoryMeasurements = max(
            1,
            maxConcurrentDirectoryMeasurements
        )
        self.homeDirectory = homeDirectory ?? SystemPathResolver.currentUserHomeDirectory
        self.protectedApplicationDataHome = protectedApplicationDataHome
            ?? SystemPathResolver.currentUserHomeDirectory
    }

    func scan(
        roots: [URL],
        knownDynamicTargets: [URL] = [],
        knownDynamicItems: [ScanItem] = [],
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void = { _ in },
        moduleProgress: @escaping @Sendable (SmartScanModuleEvent) async -> Void = { _ in }
    ) async throws -> ScanOutput {
        let startedAt = Date()
        let scanRoots = uniqueReadableRoots(roots)
        guard let primaryRoot = preferredPrimaryRoot(in: scanRoots) else {
            throw ScanError.noAccess
        }
        let modules = SmartScanModule.allCases
        let ledger = ScanProgressLedger()
        var combinedItems: [ScanItem] = []

        for (moduleIndex, module) in modules.enumerated() {
            try Task.checkCancellation()
            let moduleStartFraction = Double(moduleIndex)
                / Double(max(1, modules.count))
            let discoveredBeforeModule = await ledger.totalFiles
            await progress(ScanProgressStatus(
                stage: progressStage(for: module),
                fractionCompleted: moduleStartFraction,
                filesDiscovered: discoveredBeforeModule,
                completedStageItems: 0,
                totalStageItems: nil,
                currentFileName: module.title,
                currentContainerPath: primaryRoot.path(percentEncoded: false),
                startedAt: startedAt
            ))

            let moduleItems = try await scanSingleModule(
                module,
                roots: scanRoots,
                knownDynamicTargets: knownDynamicTargets,
                knownDynamicItems: knownDynamicItems,
                progress: { status in
                    await ledger.record(
                        status.filesDiscovered,
                        for: module
                    )
                    let totalFiles = await ledger.totalFiles
                    let localFraction = min(
                        1,
                        max(0, status.fractionCompleted)
                    )
                    let overallFraction = (
                        Double(moduleIndex) + localFraction
                    ) / Double(max(1, modules.count))
                    await progress(ScanProgressStatus(
                        stage: status.stage,
                        fractionCompleted: overallFraction,
                        filesDiscovered: totalFiles,
                        completedStageItems: status.completedStageItems,
                        totalStageItems: status.totalStageItems,
                        currentFileName: status.currentFileName,
                        currentContainerPath: status.currentContainerPath,
                        startedAt: startedAt
                    ))
                },
                moduleProgress: moduleProgress
            )
            await ledger.record(
                moduleItems.count,
                for: module
            )
            combinedItems.append(contentsOf: moduleItems)
        }

        let items = deduplicatedItems(combinedItems)
        let safeBytes = items
            .filter { $0.safety == .safe }
            .reduce(Int64(0)) { $0 + $1.size }
        let reviewBytes = items
            .filter { $0.safety == .review }
            .reduce(Int64(0)) { $0 + $1.size }
        let protectedBytes = items
            .filter { $0.safety == .protected }
            .reduce(Int64(0)) { $0 + $1.size }
        let filesScanned = await ledger.totalFiles
        let finishedAt = Date()
        await progress(ScanProgressStatus(
            stage: .finalizing,
            fractionCompleted: 1,
            filesDiscovered: filesScanned,
            completedStageItems: items.count,
            totalStageItems: items.count,
            currentFileName: AppText.text(.macintoshHd),
            currentContainerPath: primaryRoot.path(percentEncoded: false),
            startedAt: startedAt
        ))
        return ScanOutput(
            items: items,
            summary: ScanSummary(
                rootName: AppText.text(.macintoshHd),
                filesScanned: filesScanned,
                totalBytesScanned: items.reduce(Int64(0)) {
                    $0 + $1.size
                },
                safeBytes: safeBytes,
                reviewBytes: reviewBytes,
                protectedBytes: protectedBytes,
                startedAt: startedAt,
                finishedAt: finishedAt
            )
        )
    }

    private func progressStage(
        for module: SmartScanModule
    ) -> ScanProgressStage {
        switch module {
        case .cleanup: return .cleanup
        case .security: return .security
        case .startup: return .startup
        case .applications: return .applications
        case .updater: return .discovering
        case .organizer: return .comparingDuplicates
        }
    }

    func scan(
        root: URL,
        knownDynamicTargets: [URL] = [],
        knownDynamicItems: [ScanItem] = [],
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
            .contentAccessDateKey,
            .isSymbolicLinkKey
        ]
        let keySet = Set(keys)

        var records = protectedDynamicFallbackRecords(
            from: knownDynamicItems,
            within: root
        )
        var visited = records.reduce(0) { $0 + $1.fileCount }
        var lastProgressUpdate = Date.distantPast

        let scanTargets = targetedJunkDirectories(
            relativeTo: root,
            knownDynamicTargets: knownDynamicTargets
        )

        for target in scanTargets {
            try Task.checkCancellation()
            if shouldAggregateTarget(target),
               let aggregate = try? Self.measureRecord(
                   at: target,
                   allowingContainerTraversal: isChatDynamicTarget(target)
               ) {
                records.append(aggregate)
                visited += aggregate.fileCount
                await progress(ScanProgressStatus(
                    stage: .discovering,
                    fractionCompleted: min(
                        0.32,
                        0.32 * (1 - exp(-Double(visited) / 4_000))
                    ),
                    filesDiscovered: visited,
                    completedStageItems: visited,
                    totalStageItems: nil,
                    currentFileName: target.lastPathComponent,
                    currentContainerPath: target.deletingLastPathComponent()
                        .path(percentEncoded: false),
                    startedAt: startedAt
                ))
                await moduleProgress(.progressed(
                    .cleanup,
                    fileName: target.lastPathComponent,
                    containerPath: target.deletingLastPathComponent()
                        .path(percentEncoded: false)
                ))
                continue
            }
            guard let enumerator = fileManager.enumerator(
                at: target,
                includingPropertiesForKeys: keys,
                options: [.skipsPackageDescendants],
                errorHandler: { _, _ in true }
            ) else { continue }

            while let url = enumerator.nextObject() as? URL {
                try Task.checkCancellation()
                let lowPath = url.path.lowercased()
                let name = url.lastPathComponent.lowercased()
                if name == ".git" || name == ".svn" || name == ".hg"
                    || lowPath == "/system" || lowPath.hasPrefix("/system/")
                    || lowPath == "/volumes" || lowPath.hasPrefix("/volumes/")
                    || lowPath == "/dev" || lowPath.hasPrefix("/dev/")
                    || lowPath == "/private/var/vm" || lowPath.hasPrefix("/private/var/vm/")
                    || lowPath == "/private/var/db" || lowPath.hasPrefix("/private/var/db/")
                    || name == ".spotlight-v100" || name == ".fseventsd" {
                    enumerator.skipDescendants()
                    continue
                }
                guard let values = try? url.resourceValues(forKeys: keySet), values.isSymbolicLink != true else { continue }
                if values.isDirectory == true,
                   shouldAggregateDirectory(url, within: target) {
                    enumerator.skipDescendants()
                    if let aggregate = try? Self.measureRecord(
                        at: url,
                        allowingContainerTraversal: isChatDynamicTarget(target)
                    ) {
                        records.append(aggregate)
                        visited += aggregate.fileCount
                    }
                    continue
                }
                let isApplication = values.isPackage == true && url.pathExtension.lowercased() == "app"
                guard values.isRegularFile == true || isApplication else { continue }
                let size: Int64
                if isApplication {
                    if lowPath.hasPrefix("/system/") {
                        records.append(FileRecord(url: url, size: 0, modifiedAt: values.contentModificationDate, isApplication: true))
                    } else {
                        records.append(FileRecord(url: url, size: -1, modifiedAt: values.contentModificationDate, isApplication: true))
                    }
                } else {
                    size = Int64(values.fileSize ?? 0)
                    records.append(FileRecord(url: url, size: max(0, size), modifiedAt: values.contentModificationDate, isApplication: false))
                }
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
        }

        // Parallelize application bundle size computations across worker threads
        var updatedRecords: [FileRecord] = []
        let pendingApps = records.filter { $0.isApplication && $0.size == -1 }
        let nonPendingApps = records.filter { !$0.isApplication || $0.size != -1 }
        updatedRecords.append(contentsOf: nonPendingApps)

        if !pendingApps.isEmpty {
            let appSizes = await withTaskGroup(of: (URL, Int64).self) { group in
                for app in pendingApps {
                    group.addTask {
                        let size = (try? Self.fastDirectorySize(at: app.url)) ?? 10_000_000
                        return (app.url, size)
                    }
                }
                var map: [URL: Int64] = [:]
                for await (url, size) in group {
                    map[url] = size
                }
                return map
            }

            for app in pendingApps {
                let computedSize = appSizes[app.url] ?? 10_000_000
                updatedRecords.append(FileRecord(url: app.url, size: computedSize, modifiedAt: app.modifiedAt, isApplication: true))
            }
        }
        records = updatedRecords

        let regularRecords = records.filter { !$0.isApplication }
        var items: [ScanItem] = []

        var classifiedByModule: [SmartScanModule: [ScanItem]] = [
            .cleanup: [],
            .security: [],
            .startup: []
        ]
        for record in regularRecords {
            if let classification = classification(for: record.url, relativeTo: root) {
                switch classification.category.section {
                case .cleanupCenter:
                    classifiedByModule[.cleanup]?.append(ScanItem(
                        url: record.url, size: record.size, modifiedAt: record.modifiedAt,
                        category: classification.category, safety: classification.safety,
                        reasonKey: classification.category.explanationKey
                    ))
                case .security:
                    classifiedByModule[.security]?.append(ScanItem(
                        url: record.url, size: record.size, modifiedAt: record.modifiedAt,
                        category: classification.category, safety: classification.safety,
                        reasonKey: classification.category.explanationKey
                    ))
                case .startup:
                    classifiedByModule[.startup]?.append(ScanItem(
                        url: record.url, size: record.size, modifiedAt: record.modifiedAt,
                        category: classification.category, safety: classification.safety,
                        reasonKey: classification.category.explanationKey
                    ))
                default: break
                }
            }
        }

        let cleanupItems = classifiedByModule[.cleanup] ?? []
        items.append(contentsOf: cleanupItems)
        await progress(ScanProgressStatus(
            stage: .cleanup, fractionCompleted: 0.44, filesDiscovered: records.count,
            completedStageItems: cleanupItems.count, totalStageItems: cleanupItems.count,
            currentFileName: root.lastPathComponent, currentContainerPath: root.path(percentEncoded: false), startedAt: startedAt
        ))
        await moduleProgress(.completed(.cleanup, items: cleanupItems))

        await moduleProgress(.started(.security, fileName: root.lastPathComponent, containerPath: root.path(percentEncoded: false)))
        let securityItems = try await buildSecurityItems(
            within: root,
            existingRecords: records
        )
        items.append(contentsOf: securityItems)
        await progress(ScanProgressStatus(
            stage: .security, fractionCompleted: 0.54, filesDiscovered: records.count,
            completedStageItems: securityItems.count, totalStageItems: securityItems.count,
            currentFileName: root.lastPathComponent, currentContainerPath: root.path(percentEncoded: false), startedAt: startedAt
        ))
        await moduleProgress(.completed(.security, items: securityItems))

        await moduleProgress(.started(.startup, fileName: root.lastPathComponent, containerPath: root.path(percentEncoded: false)))
        let startupItemsFromScan = classifiedByModule[.startup] ?? []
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
        await progress(ScanProgressStatus(
            stage: .startup, fractionCompleted: 0.62, filesDiscovered: records.count,
            completedStageItems: startupItems.count, totalStageItems: startupItems.count,
            currentFileName: root.lastPathComponent, currentContainerPath: root.path(percentEncoded: false), startedAt: startedAt
        ))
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
            .updater,
            fileName: root.lastPathComponent,
            containerPath: root.path(percentEncoded: false)
        ))
        let updateInfos = await AppUpdaterService.shared.scanInstalledApps(
            within: applicationSearchRoots(within: [root]),
            checkForUpdates: true
        )
        let pendingUpdates = updateInfos.filter { $0.isUpdateAvailable }
        let targetApps = pendingUpdates.isEmpty ? updateInfos : pendingUpdates
        let updaterItems = targetApps.map { app in
            ScanItem(
                url: app.appURL,
                size: app.size,
                modifiedAt: nil,
                category: .appUpdaterCache,
                safety: .review,
                reasonKey: .softwareUpdater
            )
        }
        items.append(contentsOf: updaterItems)
        await moduleProgress(.completed(.updater, items: updaterItems))

        await moduleProgress(.started(
            .organizer,
            fileName: root.lastPathComponent,
            containerPath: root.path(percentEncoded: false)
        ))
        let claimedPaths = Set(items.map { $0.url.standardizedFileURL.path })
        let organizerItems = try await buildOrganizerItems(
            from: regularRecords,
            root: root,
            claimedPaths: claimedPaths,
            filesDiscovered: records.count,
            startedAt: startedAt,
            progress: progress
        )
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

    func scanSingleModule(
        _ module: SmartScanModule,
        roots: [URL],
        knownDynamicTargets: [URL] = [],
        knownDynamicItems: [ScanItem] = [],
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void = { _ in },
        moduleProgress: @escaping @Sendable (SmartScanModuleEvent) async -> Void = { _ in }
    ) async throws -> [ScanItem] {
        let scanRoots = uniqueReadableRoots(roots)
        guard let primaryRoot = preferredPrimaryRoot(in: scanRoots) else {
            throw ScanError.noAccess
        }
        if module == .startup {
            await moduleProgress(.started(
                .startup,
                fileName: AppText.text(.startupManager),
                containerPath: AppText.text(.macintoshHd)
            ))
            let items = scanStartupLocations(within: scanRoots)
            await moduleProgress(.completed(.startup, items: items))
            return items
        }
        if module == .organizer {
            let startedAt = Date()
            await moduleProgress(.started(
                .organizer,
                fileName: AppText.text(.fileOrganizer),
                containerPath: primaryRoot.path(percentEncoded: false)
            ))
            let searchRoots = organizerSearchRoots(
                within: scanRoots,
                primaryRoot: primaryRoot
            )
            var records: [FileRecord] = []
            for (index, searchRoot) in searchRoots.enumerated() {
                try Task.checkCancellation()
                records.append(contentsOf: try await discoverPersonalRecords(
                    root: searchRoot
                ))
                await progress(ScanProgressStatus(
                    stage: .discovering,
                    fractionCompleted: 0.55
                        * Double(index + 1)
                        / Double(max(1, searchRoots.count)),
                    filesDiscovered: records.count,
                    completedStageItems: index + 1,
                    totalStageItems: searchRoots.count,
                    currentFileName: searchRoot.lastPathComponent,
                    currentContainerPath: searchRoot.path(percentEncoded: false),
                    startedAt: startedAt
                ))
            }
            let items = try await buildOrganizerItems(
                from: records,
                root: primaryRoot,
                claimedPaths: [],
                filesDiscovered: records.count,
                startedAt: startedAt,
                progress: progress
            )
            await moduleProgress(.completed(.organizer, items: items))
            return items
        }
        if module == .updater {
            await moduleProgress(.started(
                .updater,
                fileName: AppText.text(.appUpdater),
                containerPath: primaryRoot.path(percentEncoded: false)
            ))
            let updateInfos = await AppUpdaterService.shared.scanInstalledApps(
                within: applicationSearchRoots(within: scanRoots),
                checkForUpdates: true
            )
            let pendingUpdates = updateInfos.filter { $0.isUpdateAvailable }
            let targetApps = pendingUpdates.isEmpty ? updateInfos : pendingUpdates
            let items = targetApps.map { app in
                ScanItem(
                    url: app.appURL,
                    size: app.size,
                    modifiedAt: nil,
                    category: .appUpdaterCache,
                    safety: .review,
                    reasonKey: .softwareUpdater
                )
            }
            await moduleProgress(.completed(.updater, items: items))
            return items
        }
        guard module == .applications else {
            return try await scanSingleModule(
                module,
                root: primaryRoot,
                knownDynamicTargets: knownDynamicTargets,
                knownDynamicItems: knownDynamicItems,
                progress: progress,
                moduleProgress: moduleProgress
            )
        }

        let startedAt = Date()
        await moduleProgress(.started(
            .applications,
            fileName: AppText.text(.applications),
            containerPath: AppText.text(.macintoshHd)
        ))

        var items: [ScanItem] = []
        for (index, root) in scanRoots.enumerated() {
            try Task.checkCancellation()
            let records = try await discoverApplicationRecords(root: root)
            items.append(contentsOf: records.map {
                ScanItem(
                    url: $0.url,
                    size: $0.size,
                    modifiedAt: $0.modifiedAt,
                    category: .applicationBundles,
                    safety: .review,
                    reasonKey: .applicationBundleReviewItsVersionAndSourceBeforeMovingItToTrash
                )
            })
            await progress(ScanProgressStatus(
                stage: .applications,
                fractionCompleted: Double(index + 1) / Double(max(1, scanRoots.count)),
                filesDiscovered: items.count,
                completedStageItems: index + 1,
                totalStageItems: scanRoots.count,
                currentFileName: root.lastPathComponent,
                currentContainerPath: root.path(percentEncoded: false),
                startedAt: startedAt
            ))
        }
        items.append(contentsOf: (try? scanApplicationLeftovers(within: primaryRoot)) ?? [])
        let result = deduplicatedItems(items)
        await moduleProgress(.completed(.applications, items: result))
        return result
    }

    func scanSingleModule(
        _ module: SmartScanModule,
        root: URL,
        knownDynamicTargets: [URL] = [],
        knownDynamicItems: [ScanItem] = [],
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void = { _ in },
        moduleProgress: @escaping @Sendable (SmartScanModuleEvent) async -> Void = { _ in }
    ) async throws -> [ScanItem] {
        let startedAt = Date()
        guard fileManager.isReadableFile(atPath: root.path) else { throw ScanError.noAccess }

        await moduleProgress(.started(
            module,
            fileName: root.lastPathComponent,
            containerPath: root.deletingLastPathComponent().path(percentEncoded: false)
        ))

        switch module {
        case .cleanup:
            let records = try await discoverCleanupRecords(
                root: root,
                knownDynamicTargets: knownDynamicTargets,
                knownDynamicItems: knownDynamicItems
            ) { record, completed, total in
                let containerPath = record.url.deletingLastPathComponent().path(percentEncoded: false)
                await progress(ScanProgressStatus(
                    stage: .cleanup,
                    fractionCompleted: Double(completed) / Double(max(1, total)),
                    filesDiscovered: completed,
                    completedStageItems: completed,
                    totalStageItems: total,
                    currentFileName: record.url.lastPathComponent,
                    currentContainerPath: containerPath,
                    startedAt: startedAt
                ))
                await moduleProgress(.progressed(
                    module,
                    fileName: record.url.lastPathComponent,
                    containerPath: containerPath
                ))
            }
            let items = classifiedItems(from: records, for: module, relativeTo: root)
            await moduleProgress(.completed(module, items: items))
            return items

        case .startup:
            let items = scanStartupLocations(within: root)
            await moduleProgress(.completed(module, items: items))
            return items

        case .applications:
            let appRecords = try await discoverApplicationRecords(root: root)
            let applicationItems = appRecords.map { record in
                ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    category: .applicationBundles,
                    safety: .review,
                    reasonKey: .applicationBundleReviewItsVersionAndSourceBeforeMovingItToTrash
                )
            }
            let leftovers = (try? scanApplicationLeftovers(within: root)) ?? []
            let total = applicationItems + leftovers
            await moduleProgress(.completed(module, items: total))
            return total

        case .security:
            let items = try await buildSecurityItems(
                within: root,
                existingRecords: []
            )
            await moduleProgress(.completed(module, items: items))
            return items

        case .updater:
            let updateInfos = await AppUpdaterService.shared.scanInstalledApps(
                within: applicationSearchRoots(within: [root]),
                checkForUpdates: true
            )
            let pendingUpdates = updateInfos.filter { $0.isUpdateAvailable }
            let targetApps = pendingUpdates.isEmpty ? updateInfos : pendingUpdates
            let items = targetApps.map { app in
                ScanItem(
                    url: app.appURL,
                    size: app.size,
                    modifiedAt: nil,
                    category: .appUpdaterCache,
                    safety: .review,
                    reasonKey: .softwareUpdater
                )
            }
            await moduleProgress(.completed(module, items: items))
            return items

        case .organizer:
            let records = try await discoverRegularRecords(root: root)
            let items = try await buildOrganizerItems(
                from: records,
                root: root,
                claimedPaths: [],
                filesDiscovered: records.reduce(0) { $0 + $1.fileCount },
                startedAt: startedAt,
                progress: progress
            )
            await moduleProgress(.completed(module, items: items))
            return items
        }
    }

    private func uniqueReadableRoots(_ roots: [URL]) -> [URL] {
        Array(Dictionary(
            roots
                .map(\.standardizedFileURL)
                .filter { fileManager.isReadableFile(atPath: $0.path) }
                .map { ($0.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values).sorted { $0.path < $1.path }
    }

    private func preferredPrimaryRoot(in roots: [URL]) -> URL? {
        let canonicalHome = homeDirectory.standardizedFileURL.resolvingSymlinksInPath().path
        return roots.first {
            $0.standardizedFileURL.resolvingSymlinksInPath().path == canonicalHome
        } ?? roots.first { $0.lastPathComponent.lowercased() != "applications" }
            ?? roots.first
    }

    private func organizerSearchRoots(
        within authorizedRoots: [URL],
        primaryRoot: URL
    ) -> [URL] {
        let normalizedHome = homeDirectory.standardizedFileURL
        let homeIsAuthorized = authorizedRoots.contains {
            CleanupPathPolicy.isSameOrDescendant(normalizedHome, of: $0)
        }
        guard homeIsAuthorized,
              CleanupPathPolicy.isSameOrDescendant(
                normalizedHome,
                of: primaryRoot
              ) else {
            return [primaryRoot]
        }

        let personalFolders = [
            "Desktop",
            "Documents",
            "Downloads",
            "Movies",
            "Music",
            "Pictures"
        ].map {
            normalizedHome.appending(path: $0, directoryHint: .isDirectory)
        }.filter {
            fileManager.isReadableFile(atPath: $0.path)
        }
        return personalFolders.isEmpty ? [primaryRoot] : personalFolders
    }

    private func applicationSearchRoots(within authorizedRoots: [URL]) -> [URL] {
        var roots: [URL] = []
        for authorizedRoot in authorizedRoots {
            let normalizedRoot = authorizedRoot.standardizedFileURL
            if normalizedRoot.pathExtension.lowercased() == "app"
                || normalizedRoot.lastPathComponent.lowercased() == "applications" {
                roots.append(normalizedRoot)
                continue
            }

            let systemApplications = URL(
                fileURLWithPath: "/Applications",
                isDirectory: true
            )
            if CleanupPathPolicy.isSameOrDescendant(
                systemApplications,
                of: normalizedRoot
            ) {
                roots.append(systemApplications)
            }

            let userApplications = homeDirectory.appending(
                path: "Applications",
                directoryHint: .isDirectory
            )
            if CleanupPathPolicy.isSameOrDescendant(
                userApplications,
                of: normalizedRoot
            ) {
                roots.append(userApplications)
            }

            let nestedApplications = normalizedRoot.appending(
                path: "Applications",
                directoryHint: .isDirectory
            )
            if nestedApplications.standardizedFileURL != systemApplications.standardizedFileURL,
               nestedApplications.standardizedFileURL != userApplications.standardizedFileURL {
                roots.append(nestedApplications)
            }
        }

        return Array(Dictionary(
            roots
                .map(\.standardizedFileURL)
                .filter { fileManager.isReadableFile(atPath: $0.path) }
                .map { ($0.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values).sorted { $0.path < $1.path }
    }

    nonisolated func deduplicatedItems(_ items: [ScanItem]) -> [ScanItem] {
        var seen = Set<String>()
        return items
            .sorted { $0.size > $1.size }
            .filter {
                let key = $0.category.rawValue
                    + "\u{0}"
                    + $0.url.standardizedFileURL.path
                return seen.insert(key).inserted
            }
    }

    private func discoverRegularRecords(root: URL) async throws -> [FileRecord] {
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isDirectoryKey,
            .fileSizeKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .contentModificationDateKey,
            .contentAccessDateKey,
            .isSymbolicLinkKey
        ]
        let keySet = Set(keys)
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else { return [] }

        var records: [FileRecord] = []
        var visited = 0
        while let url = enumerator.nextObject() as? URL {
            if visited.isMultiple(of: 300) { try Task.checkCancellation() }
            let name = url.lastPathComponent.lowercased()
            if name == ".git" || name == ".spotlight-v100" || name == ".fseventsd" {
                enumerator.skipDescendants()
                continue
            }
            guard let values = try? url.resourceValues(forKeys: keySet),
                  values.isSymbolicLink != true,
                  values.isRegularFile == true else { continue }
            let allocatedSize = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0
            records.append(FileRecord(
                url: url,
                size: max(0, Int64(allocatedSize)),
                modifiedAt: values.contentModificationDate,
                lastAccessedAt: values.contentAccessDate,
                isApplication: false
            ))
            visited += 1
        }
        return records
    }

    private func discoverPersonalRecords(root: URL) async throws -> [FileRecord] {
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isDirectoryKey,
            .fileSizeKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .contentModificationDateKey,
            .contentAccessDateKey,
            .isSymbolicLinkKey
        ]
        let keySet = Set(keys)
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else {
            return []
        }

        let ignoredDirectoryNames = Set([
            ".git",
            ".next",
            ".venv",
            ".build",
            ".cache",
            ".swiftpm",
            ".turbo",
            "build",
            "coverage",
            "deriveddata",
            "dist",
            "node_modules",
            "pods",
            "testresults",
            "vendor"
        ])
        var records: [FileRecord] = []
        var visited = 0
        while let url = enumerator.nextObject() as? URL {
            if visited.isMultiple(of: 300) {
                try Task.checkCancellation()
            }
            let values = try? url.resourceValues(forKeys: keySet)
            guard values?.isSymbolicLink != true else {
                enumerator.skipDescendants()
                continue
            }
            if values?.isDirectory == true {
                let directoryName = url.lastPathComponent.lowercased()
                if ignoredDirectoryNames.contains(directoryName)
                    || isOrganizerProjectDirectory(url) {
                    enumerator.skipDescendants()
                }
                continue
            }
            guard values?.isRegularFile == true else { continue }
            let size = Int64(
                values?.totalFileAllocatedSize
                    ?? values?.fileAllocatedSize
                    ?? values?.fileSize
                    ?? 0
            )
            guard size >= minimumDuplicateSize else { continue }
            records.append(FileRecord(
                url: url,
                size: max(0, size),
                modifiedAt: values?.contentModificationDate,
                lastAccessedAt: values?.contentAccessDate,
                isApplication: false
            ))
            visited += 1
        }
        return records
    }

    private func isOrganizerProjectDirectory(_ directory: URL) -> Bool {
        let projectMarkers = [
            ".git",
            "package.json",
            "Package.swift",
            "project.yml",
            "Podfile",
            "Cargo.toml",
            "go.mod",
            "pyproject.toml"
        ]
        return projectMarkers.contains { marker in
            fileManager.fileExists(
                atPath: directory
                    .appending(path: marker)
                    .path(percentEncoded: false)
            )
        }
    }

    private func buildSecurityItems(
        within authorizedRoot: URL,
        existingRecords: [FileRecord]
    ) async throws -> [ScanItem] {
        var records = existingRecords
        if records.isEmpty {
            let downloads = homeDirectory.appending(
                path: "Downloads",
                directoryHint: .isDirectory
            )
            if CleanupPathPolicy.isSameOrDescendant(
                downloads,
                of: authorizedRoot
            ), fileManager.isReadableFile(atPath: downloads.path) {
                records.append(contentsOf: try await discoverRegularRecords(
                    root: downloads
                ))
            } else if !CleanupPathPolicy.isSameOrDescendant(
                homeDirectory,
                of: authorizedRoot
            ) {
                records.append(contentsOf: try await discoverRegularRecords(
                    root: authorizedRoot
                ))
            }
        }

        var privacyTargets = [
            homeDirectory.appending(
                path: "Library/WebKit",
                directoryHint: .isDirectory
            ),
            homeDirectory.appending(
                path: "Library/HTTPStorages",
                directoryHint: .isDirectory
            )
        ]
        let browserRoots = [
            homeDirectory.appending(
                path: "Library/Application Support/Google/Chrome",
                directoryHint: .isDirectory
            ),
            homeDirectory.appending(
                path: "Library/Application Support/Microsoft Edge",
                directoryHint: .isDirectory
            )
        ]
        for browserRoot in browserRoots {
            for profile in directoryChildren(at: browserRoot) {
                privacyTargets.append(profile.appending(
                    path: "Service Worker",
                    directoryHint: .isDirectory
                ))
            }
        }

        let additionalTargets = privacyTargets
            + browserExtensionDirectories(home: homeDirectory)
        let readableTargets = additionalTargets.filter {
            CleanupPathPolicy.isSameOrDescendant($0, of: authorizedRoot)
                && fileManager.isReadableFile(atPath: $0.path)
        }
        records.append(contentsOf: try await measuredRecords(
            for: readableTargets
        ) { _, _, _ in })

        var items = classifiedItems(
            from: records,
            for: .security,
            relativeTo: authorizedRoot
        )
        items.append(contentsOf: suspiciousLaunchItems(
            within: authorizedRoot
        ))
        return deduplicatedItems(items)
    }

    private func suspiciousLaunchItems(
        within authorizedRoot: URL
    ) -> [ScanItem] {
        let launchDirectories = [
            homeDirectory.appending(
                path: "Library/LaunchAgents",
                directoryHint: .isDirectory
            ),
            URL(fileURLWithPath: "/Library/LaunchAgents", isDirectory: true),
            URL(fileURLWithPath: "/Library/LaunchDaemons", isDirectory: true)
        ].filter {
            CleanupPathPolicy.isSameOrDescendant($0, of: authorizedRoot)
                && fileManager.isReadableFile(atPath: $0.path)
        }

        var items: [ScanItem] = []
        for directory in launchDirectories {
            guard let urls = try? fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [
                    .fileSizeKey,
                    .contentModificationDateKey
                ],
                options: [.skipsHiddenFiles]
            ) else { continue }
            for url in urls where url.pathExtension.lowercased() == "plist" {
                guard let data = try? Data(contentsOf: url),
                      let plist = try? PropertyListSerialization.propertyList(
                        from: data,
                        options: [],
                        format: nil
                      ) as? [String: Any] else {
                    continue
                }
                let program = plist["Program"] as? String
                let arguments = plist["ProgramArguments"] as? [String]
                let executable = program ?? arguments?.first
                guard let executable,
                      Self.isSuspiciousLaunchExecutable(executable) else {
                    continue
                }
                let values = try? url.resourceValues(forKeys: [
                    .fileSizeKey,
                    .contentModificationDateKey
                ])
                items.append(ScanItem(
                    url: url,
                    size: Int64(values?.fileSize ?? 0),
                    modifiedAt: values?.contentModificationDate,
                    category: .malwareSignals,
                    safety: .review,
                    reasonKey: .suspiciousLaunchSignals
                ))
            }
        }
        return items
    }

    private nonisolated static func isSuspiciousLaunchExecutable(
        _ executable: String
    ) -> Bool {
        let path = executable.lowercased()
        return path == "/tmp"
            || path.hasPrefix("/tmp/")
            || path == "/private/tmp"
            || path.hasPrefix("/private/tmp/")
            || path == "/var/tmp"
            || path.hasPrefix("/var/tmp/")
    }

    private typealias CleanupDiscoveryProgress = @Sendable (
        _ record: FileRecord,
        _ completed: Int,
        _ total: Int
    ) async -> Void

    private func discoverCleanupRecords(
        root: URL,
        knownDynamicTargets: [URL],
        knownDynamicItems: [ScanItem],
        progress: @escaping CleanupDiscoveryProgress = { _, _, _ in }
    ) async throws -> [FileRecord] {
        let home = homeDirectory
        guard CleanupPathPolicy.isSameOrDescendant(home, of: root) else {
            let records = try await discoverRegularRecords(root: root)
            for (index, record) in records.enumerated()
                where index == 0 || index.isMultiple(of: 100) || index == records.count - 1 {
                await progress(record, index + 1, records.count)
            }
            return records
        }

        var aggregateChildrenRoots = [
            home.appending(path: "Library/Caches", directoryHint: .isDirectory),
            home.appending(path: "Library/Logs", directoryHint: .isDirectory),
            home.appending(path: "Library/Developer/Xcode/DerivedData", directoryHint: .isDirectory),
            home.appending(path: "Library/Developer/Xcode/Archives", directoryHint: .isDirectory),
            home.appending(path: "Library/Developer/Xcode/iOS DeviceSupport", directoryHint: .isDirectory),
            home.appending(path: ".cache", directoryHint: .isDirectory),
            home.appending(path: ".npm", directoryHint: .isDirectory),
            home.appending(path: ".cocoapods", directoryHint: .isDirectory),
            home.appending(path: ".gradle", directoryHint: .isDirectory),
            home.appending(path: ".yarn", directoryHint: .isDirectory),
            home.appending(path: "Library/pnpm", directoryHint: .isDirectory),
            home.appending(path: ".Trash", directoryHint: .isDirectory),
            home.appending(path: "Library/Containers/com.apple.mail/Data/Library/Mail Downloads", directoryHint: .isDirectory),
            home.appending(path: "Library/Application Support/MobileSync/Backup", directoryHint: .isDirectory)
        ]

        if CleanupPathPolicy.isSameOrDescendant(URL(fileURLWithPath: "/Library"), of: root) {
            aggregateChildrenRoots.append(URL(fileURLWithPath: "/Library/Caches", isDirectory: true))
            aggregateChildrenRoots.append(URL(fileURLWithPath: "/Library/Logs", isDirectory: true))
        }

        let cachedDynamicTargets = validatedDynamicTargets(
            knownDynamicTargets,
            within: root
        )
        let cachedChatTargets = cachedDynamicTargets.filter {
            isChatDynamicTarget($0)
        }
        let cachedBrowserTargets = cachedDynamicTargets.filter {
            isBrowserDynamicTarget($0)
        }
        aggregateChildrenRoots = aggregateChildrenRoots.filter {
            CleanupPathPolicy.isSameOrDescendant($0, of: root)
                && fileManager.isReadableFile(atPath: $0.path)
        }

        var urlsToMeasure = cachedChatTargets.isEmpty
            ? chatCacheDirectories(home: home).filter {
                CleanupPathPolicy.isSameOrDescendant($0, of: root)
                    && fileManager.isReadableFile(atPath: $0.path)
            }
            : cachedChatTargets
        urlsToMeasure.append(contentsOf: cachedBrowserTargets.isEmpty
            ? browserCacheDirectories(home: home).filter {
                CleanupPathPolicy.isSameOrDescendant($0, of: root)
                    && fileManager.isReadableFile(atPath: $0.path)
            }
            : cachedBrowserTargets
        )
        urlsToMeasure.removeAll(where: { isProtectedApplicationDataTarget($0) && !fileManager.isReadableFile(atPath: $0.path) })

        var records = protectedDynamicFallbackRecords(
            from: knownDynamicItems,
            within: root
        )
        records.append(contentsOf: try await measuredChildrenRecords(
            for: aggregateChildrenRoots,
            progress: { url, completed, total in
                await progress(
                    FileRecord(
                        url: url,
                        size: 0,
                        modifiedAt: nil,
                        isApplication: false
                    ),
                    completed,
                    total
                )
            }
        ))
        records.append(contentsOf: try await measuredRecords(
            for: urlsToMeasure,
            progress: progress
        ))
        let discoveredFileCount = records.reduce(0) { $0 + $1.fileCount }
        let progressCheckpoints = Set([
            0,
            records.count / 3,
            (records.count * 2) / 3,
            max(0, records.count - 1)
        ])
        var completedFileCount = 0
        for (index, record) in records.enumerated() {
            completedFileCount += record.fileCount
            if progressCheckpoints.contains(index) {
                await progress(record, completedFileCount, discoveredFileCount)
            }
        }
        let installerRecords = try discoverInstallerRecords(
            root: home.appending(path: "Downloads", directoryHint: .isDirectory),
            authorizedRoot: root
        )
        let startingCount = records.reduce(0) { $0 + $1.fileCount }
        records.append(contentsOf: installerRecords)
        for (index, record) in installerRecords.enumerated() {
            await progress(record, startingCount + index + 1, startingCount + installerRecords.count)
        }

        let nonEmptyRecords = records.filter { $0.size > 0 }
        return nonEmptyRecords.sorted { $0.size > $1.size }
    }

    private func measuredChildrenRecords(
        for roots: [URL],
        progress: @escaping @Sendable (
            _ url: URL,
            _ completed: Int,
            _ total: Int
        ) async -> Void
    ) async throws -> [FileRecord] {
        let uniqueRoots = Dictionary(
            roots.map { ($0.standardizedFileURL.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values.sorted { $0.path < $1.path }
        guard !uniqueRoots.isEmpty else { return [] }

        let operationLimit = min(
            maxConcurrentDirectoryMeasurements,
            uniqueRoots.count
        )
        var nextIndex = 0
        var completed = 0
        var records: [FileRecord] = []

        try await withThrowingTaskGroup(
            of: (URL, [FastDirectorySizer.ChildMeasurement]).self
        ) { group in
            while nextIndex < operationLimit {
                let root = uniqueRoots[nextIndex]
                group.addTask(priority: .utility) {
                    (
                        root,
                        try FastDirectorySizer.measureChildrenWithFallback(
                            at: root
                        )
                    )
                }
                nextIndex += 1
            }

            while let (root, measurements) = try await group.next() {
                try Task.checkCancellation()
                completed += 1
                await progress(root, completed, uniqueRoots.count)
                records.append(contentsOf: measurements.map {
                    FileRecord(
                        url: $0.url,
                        size: $0.allocatedBytes,
                        modifiedAt: nil,
                        isApplication: false,
                        fileCount: $0.fileCount
                    )
                })
                if nextIndex < uniqueRoots.count {
                    let root = uniqueRoots[nextIndex]
                    group.addTask(priority: .utility) {
                        (
                            root,
                            try FastDirectorySizer.measureChildren(at: root)
                        )
                    }
                    nextIndex += 1
                }
            }
        }
        return records
    }

    private func discoverInstallerRecords(
        root: URL,
        authorizedRoot: URL
    ) throws -> [FileRecord] {
        guard CleanupPathPolicy.isSameOrDescendant(root, of: authorizedRoot),
              fileManager.isReadableFile(atPath: root.path) else { return [] }
        let extensions = Set(["dmg", "pkg", "mpkg", "zip", "rar", "7z", "iso"])
        let keys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .fileSizeKey,
            .contentModificationDateKey
        ]
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else { return [] }

        var records: [FileRecord] = []
        while let url = enumerator.nextObject() as? URL {
            try Task.checkCancellation()
            guard extensions.contains(url.pathExtension.lowercased()),
                  let values = try? url.resourceValues(forKeys: keys),
                  values.isRegularFile == true,
                  values.isSymbolicLink != true else { continue }
            let size = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0
            records.append(FileRecord(
                url: url,
                size: Int64(max(0, size)),
                modifiedAt: values.contentModificationDate,
                isApplication: false
            ))
        }
        return records
    }

    private func measuredRecords(
        for urls: [URL],
        progress: @escaping CleanupDiscoveryProgress
    ) async throws -> [FileRecord] {
        let uniqueURLs = Dictionary(
            urls.map { ($0.standardizedFileURL.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values.sorted { $0.path < $1.path }
        guard !uniqueURLs.isEmpty else { return [] }

        let operationLimit = min(
            maxConcurrentDirectoryMeasurements,
            uniqueURLs.count
        )
        var nextIndex = 0
        var completed = 0
        var records: [FileRecord] = []

        try await withThrowingTaskGroup(of: FileRecord?.self) { group in
            while nextIndex < operationLimit {
                let url = uniqueURLs[nextIndex]
                let allowsContainerTraversal = isChatDynamicTarget(url)
                group.addTask(priority: .utility) {
                    try Self.measureRecord(
                        at: url,
                        allowingContainerTraversal: allowsContainerTraversal
                    )
                }
                nextIndex += 1
            }

            while let record = try await group.next() {
                try Task.checkCancellation()
                completed += 1
                if let record {
                    records.append(record)
                    await progress(record, completed, uniqueURLs.count)
                }
                if nextIndex < uniqueURLs.count {
                    let url = uniqueURLs[nextIndex]
                    let allowsContainerTraversal = isChatDynamicTarget(url)
                    group.addTask(priority: .utility) {
                        try Self.measureRecord(
                            at: url,
                            allowingContainerTraversal: allowsContainerTraversal
                        )
                    }
                    nextIndex += 1
                }
            }
        }
        return records
    }

    private nonisolated static func measureRecord(
        at url: URL,
        allowingContainerTraversal: Bool = false
    ) throws -> FileRecord? {
        try Task.checkCancellation()
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .fileSizeKey,
            .contentModificationDateKey
        ]
        guard let values = try? url.resourceValues(forKeys: keys),
              values.isSymbolicLink != true else { return nil }
        if values.isDirectory == true {
            let measurement = try measureDirectory(
                at: url,
                allowingContainerTraversal: allowingContainerTraversal
            )
            return FileRecord(
                url: url,
                size: measurement.size,
                modifiedAt: values.contentModificationDate,
                isApplication: url.pathExtension.lowercased() == "app",
                fileCount: measurement.fileCount
            )
        }
        guard values.isRegularFile == true else { return nil }
        let size = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0
        return FileRecord(
            url: url,
            size: Int64(max(0, size)),
            modifiedAt: values.contentModificationDate,
            isApplication: false
        )
    }

    private nonisolated static func measureDirectory(
        at root: URL,
        allowingContainerTraversal: Bool = false
    ) throws -> (size: Int64, fileCount: Int) {
        let measurement = try FastDirectorySizer.measure(
            at: root,
            allowingContainerTraversal: allowingContainerTraversal
        )
        return (
            measurement.allocatedBytes,
            max(1, measurement.fileCount)
        )
    }

    private func chatCacheDirectories(home: URL) -> [URL] {
        var results: [URL] = []
        let weChatBase = home.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat",
            directoryHint: .isDirectory
        )
        let weChatGlobalCaches = home.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Library/Caches",
            directoryHint: .isDirectory
        )
        if fileManager.fileExists(atPath: weChatGlobalCaches.path) {
            results.append(weChatGlobalCaches)
        }
        let versions = directoryChildren(at: weChatBase)
        for version in versions {
            let accounts = directoryChildren(at: version)
            if !accounts.isEmpty {
                for account in accounts {
                    for relativePath in ["Message/MessageTemp", "Caches", "Avatar"] {
                        let target = account.appending(
                            path: relativePath,
                            directoryHint: .isDirectory
                        )
                        if fileManager.fileExists(atPath: target.path) {
                            results.append(target)
                        }
                    }
                }
            }
        }

        let modernWeChatRoot = home.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Documents/xwechat_files",
            directoryHint: .isDirectory
        )
        let modernReviewPaths = [
            "cache",
            "temp",
            "msg/attach",
            "msg/file",
            "msg/video",
            "business/emoticon"
        ]
        for account in directoryChildren(at: modernWeChatRoot) {
            for relativePath in modernReviewPaths {
                let target = account.appending(
                    path: relativePath,
                    directoryHint: .isDirectory
                )
                if fileManager.fileExists(atPath: target.path) {
                    results.append(target)
                }
            }
        }
        let modernGlobalCaches = [
            "Library/Containers/com.tencent.xinWeChat/Data/Documents/app_data/radium/cache",
            "Library/Containers/com.tencent.xinWeChat/Data/Documents/app_data/radium/xeditor/cache",
            "Library/Containers/com.tencent.xinWeChat/Data/Documents/app_data/radium/xfile/cache",
            "Library/Containers/com.tencent.xinWeChat/Data/Documents/Caches",
            "Library/Containers/com.tencent.xinWeChat/Data/Documents/cacheDir"
        ]
        results.append(contentsOf: modernGlobalCaches.map {
            home.appending(path: $0, directoryHint: .isDirectory)
        }.filter { fileManager.fileExists(atPath: $0.path) })

        let dingTalkBase = home.appending(
            path: "Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/Library/Application Support/DingTalkMac",
            directoryHint: .isDirectory
        )
        let fixedDingTalkPaths = [
            "globalStorage/resource_cache",
            "globalStorage/dtwork/GPUCache",
            "globalStorage/dtwork/Cache",
            "globalStorage/dtwork/Code Cache",
            "image_res_cache",
            "wukong/file_cache"
        ]
        results.append(contentsOf: fixedDingTalkPaths.map {
            dingTalkBase.appending(path: $0, directoryHint: .isDirectory)
        }.filter { fileManager.fileExists(atPath: $0.path) })
        for account in directoryChildren(at: dingTalkBase)
            where account.lastPathComponent.hasSuffix("_v2") {
            for relativePath in ["resource_cache", "Sync_v2/cache"] {
                let cache = account.appending(path: relativePath, directoryHint: .isDirectory)
                if fileManager.fileExists(atPath: cache.path) {
                    results.append(cache)
                }
            }
        }
        let privateCache = home.appending(
            path: "Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/Library/Private Documents/CTGlobalCache",
            directoryHint: .isDirectory
        )
        if fileManager.fileExists(atPath: privateCache.path) {
            results.append(privateCache)
        }
        return results
    }

    private func browserCacheDirectories(home: URL) -> [URL] {
        var results: [URL] = []
        let browserRoots = [
            home.appending(
                path: "Library/Application Support/Google/Chrome",
                directoryHint: .isDirectory
            ),
            home.appending(
                path: "Library/Application Support/Microsoft Edge",
                directoryHint: .isDirectory
            )
        ]
        for browserRoot in browserRoots {
            let profiles = directoryChildren(at: browserRoot)
            for profile in profiles {
                for relativePath in ["Cache", "Code Cache", "GPUCache", "Service Worker/CacheStorage"] {
                    let cache = profile.appending(path: relativePath, directoryHint: .isDirectory)
                    if fileManager.fileExists(atPath: cache.path) {
                        results.append(cache)
                    }
                }
            }
        }
        return results
    }

    private func directoryChildren(at root: URL) -> [URL] {
        root.path.withCString { path in
            guard let directory = opendir(path) else { return [] }
            defer { closedir(directory) }

            var children: [URL] = []
            while let entry = readdir(directory) {
                let name = withUnsafePointer(to: entry.pointee.d_name) { pointer in
                    pointer.withMemoryRebound(
                        to: CChar.self,
                        capacity: Int(MAXNAMLEN) + 1
                    ) {
                        String(cString: $0)
                    }
                }
                guard name != ".", name != "..", !name.hasPrefix(".") else {
                    continue
                }
                children.append(
                    root.appending(path: name, directoryHint: .isDirectory)
                )
            }
            return children
        }
    }

    private func classifiedItems(
        from records: [FileRecord],
        for module: SmartScanModule,
        relativeTo root: URL
    ) -> [ScanItem] {
        records.compactMap { record in
            guard let classification = classification(for: record.url, relativeTo: root),
                  classification.category.section == module.section else { return nil }
            return ScanItem(
                url: record.url,
                size: record.size,
                modifiedAt: record.modifiedAt,
                category: classification.category,
                safety: classification.safety,
                reasonKey: classification.category.explanationKey
            )
        }
    }

    private func buildOrganizerItems(
        from records: [FileRecord],
        root: URL,
        claimedPaths: Set<String>,
        filesDiscovered: Int,
        startedAt: Date,
        progress: @escaping @Sendable (ScanProgressStatus) async -> Void
    ) async throws -> [ScanItem] {
        let regularRecords = records.filter { !$0.isApplication }
        let reviewableRecords = regularRecords.filter {
            !isSafeJunk($0.url, relativeTo: root)
                && classification(for: $0.url, relativeTo: root) == nil
        }
        let duplicateGroups = try await findDuplicates(
            in: reviewableRecords,
            filesDiscovered: filesDiscovered,
            startedAt: startedAt,
            progress: progress
        )
        let duplicateURLs = Set(duplicateGroups.flatMap { $0 })
        let recordsByURL = Dictionary(
            uniqueKeysWithValues: reviewableRecords.map { ($0.url, $0) }
        )
        let modifiedDates = Dictionary(
            uniqueKeysWithValues: reviewableRecords.map {
                ($0.url, $0.modifiedAt ?? .distantPast)
            }
        )
        var output: [ScanItem] = []

        for group in duplicateGroups {
            let sorted = group.sorted {
                modifiedDates[$0, default: .distantPast]
                    > modifiedDates[$1, default: .distantPast]
            }
            let groupID = sorted.first.map { digestLabel(for: $0) } ?? UUID().uuidString
            for (index, url) in sorted.enumerated() {
                guard let record = recordsByURL[url] else { continue }
                output.append(ScanItem(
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
            filesDiscovered: filesDiscovered,
            completedStageItems: 0,
            totalStageItems: nil,
            currentFileName: root.lastPathComponent,
            currentContainerPath: root.path(percentEncoded: false),
            startedAt: startedAt
        ))

        let isUITest = ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
        let similarImageGroups = isUITest ? [] : await SimilarImageAnalysisService.similarImageGroups(
            in: reviewableRecords
                .filter { !duplicateURLs.contains($0.url) }
                .filter { !claimedPaths.contains($0.url.standardizedFileURL.path) }
                .map(\.url)
        )
        var similarImagePaths = Set<String>()
        for group in similarImageGroups {
            let candidates = group.compactMap { recordsByURL[$0] }
                .sorted {
                    if $0.size != $1.size { return $0.size > $1.size }
                    return ($0.modifiedAt ?? .distantPast)
                        > ($1.modifiedAt ?? .distantPast)
                }
            let groupID = candidates.first.map { digestLabel(for: $0.url) }
                ?? UUID().uuidString
            for (index, record) in candidates.enumerated() {
                similarImagePaths.insert(record.url.standardizedFileURL.path)
                output.append(ScanItem(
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

        let now = Date()
        for record in reviewableRecords
            where !duplicateURLs.contains(record.url)
                && !claimedPaths.contains(record.url.standardizedFileURL.path) {
            if similarImagePaths.contains(record.url.standardizedFileURL.path) {
                continue
            }
            let lastOpenedAt = Self.lastOpenedDate(at: record.url)
                ?? record.lastAccessedAt
                ?? record.modifiedAt
            if record.size >= largeFileThreshold {
                output.append(ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    lastAccessedAt: lastOpenedAt,
                    category: .largeFiles,
                    safety: .review,
                    reasonKey: .largePersonalFileOpenOrRevealItBeforeRemoving
                ))
            } else if record.size >= oldFileThreshold,
                      let lastOpenedAt,
                      now.timeIntervalSince(lastOpenedAt) >= oldFileAge {
                output.append(ScanItem(
                    url: record.url,
                    size: record.size,
                    modifiedAt: record.modifiedAt,
                    lastAccessedAt: lastOpenedAt,
                    category: .oldFiles,
                    safety: .review,
                    reasonKey: .notOpenedForAtLeastSixMonths
                ))
            }
        }
        return output.sorted { $0.size > $1.size }
    }

    private nonisolated static func lastOpenedDate(at url: URL) -> Date? {
        guard let item = MDItemCreate(
            kCFAllocatorDefault,
            url.path as CFString
        ) else {
            return nil
        }
        return MDItemCopyAttribute(
            item,
            kMDItemLastUsedDate
        ) as? Date
    }

    private func shouldAggregateDirectory(_ url: URL, within target: URL) -> Bool {
        let normalizedName = url.lastPathComponent.lowercased()
        if Set(["node_modules", ".next", ".venv", "deriveddata"]).contains(normalizedName) {
            return true
        }

        guard url.deletingLastPathComponent().standardizedFileURL
            == target.standardizedFileURL else { return false }
        let path = target.standardizedFileURL.path.lowercased()
        let personalFolderNames = ["/downloads", "/documents", "/desktop", "/movies", "/pictures"]
        if personalFolderNames.contains(where: { path.hasSuffix($0) }) {
            return false
        }
        if path.hasSuffix("/applications") {
            return false
        }
        return path.contains("/library/caches")
            || path.contains("/library/logs")
            || path.contains("/library/developer/xcode/")
            || path.contains("/mail downloads")
            || path.contains("/mobilesync/backup")
            || path.hasSuffix("/.cache")
            || path.hasSuffix("/.npm")
            || path.hasSuffix("/.cocoapods")
            || path.hasSuffix("/.gradle")
            || path.hasSuffix("/.yarn")
            || path.hasSuffix("/.trash")
    }

    private func targetedJunkDirectories(
        relativeTo root: URL,
        knownDynamicTargets: [URL]
    ) -> [URL] {
        let home = homeDirectory
        guard CleanupPathPolicy.isSameOrDescendant(home, of: root) else {
            return [root]
        }

        var candidates = [
            home.appendingPathComponent("Library/Caches"),
            URL(fileURLWithPath: "/Library/Caches"),
            home.appendingPathComponent("Library/Logs"),
            URL(fileURLWithPath: "/Library/Logs"),
            home.appendingPathComponent("Library/Developer/Xcode/DerivedData"),
            home.appendingPathComponent("Library/Developer/Xcode/Archives"),
            home.appendingPathComponent("Library/Developer/Xcode/iOS DeviceSupport"),
            home.appendingPathComponent(".cocoapods"),
            home.appendingPathComponent(".npm"),
            home.appendingPathComponent(".gradle"),
            home.appendingPathComponent(".yarn"),
            home.appendingPathComponent(".Trash"),
            home.appendingPathComponent("Library/Containers/com.apple.mail/Data/Library/Mail Downloads"),
            home.appendingPathComponent("Library/Application Support/MobileSync/Backup"),
            home.appendingPathComponent("Downloads"),
            home.appendingPathComponent("Documents"),
            home.appendingPathComponent("Desktop"),
            home.appendingPathComponent("Movies"),
            home.appendingPathComponent("Pictures"),
            home.appendingPathComponent("Applications"),
            URL(fileURLWithPath: "/Applications")
        ]
        let cachedDynamicTargets = validatedDynamicTargets(
            knownDynamicTargets,
            within: root
        )
        let cachedChatTargets = cachedDynamicTargets.filter {
            isChatDynamicTarget($0)
        }
        let cachedBrowserTargets = cachedDynamicTargets.filter {
            isBrowserDynamicTarget($0)
        }
        let cachedBrowserExtensionTargets = cachedDynamicTargets.filter {
            isBrowserExtensionDynamicTarget($0)
        }
        candidates.append(contentsOf: cachedChatTargets.isEmpty
            ? chatCacheDirectories(home: home)
            : cachedChatTargets
        )
        candidates.append(contentsOf: cachedBrowserTargets.isEmpty
            ? browserCacheDirectories(home: home)
            : cachedBrowserTargets
        )
        candidates.append(contentsOf: cachedBrowserExtensionTargets.isEmpty
            ? browserExtensionDirectories(home: home)
            : cachedBrowserExtensionTargets
        )

        let cachedPaths = Set(cachedDynamicTargets.map(\.path))
        return Array(Dictionary(
            candidates
                .filter {
                    CleanupPathPolicy.isSameOrDescendant($0, of: root)
                        && (!isProtectedApplicationDataTarget($0) || fileManager.isReadableFile(atPath: $0.path))
                        && (
                            cachedPaths.contains($0.path)
                                || fileManager.isReadableFile(atPath: $0.path)
                        )
                }
                .map { ($0.standardizedFileURL.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values).sorted { $0.path < $1.path }
    }

    private func protectedDynamicFallbackRecords(
        from items: [ScanItem],
        within root: URL
    ) -> [FileRecord] {
        Array(Dictionary(
            items
                .filter {
                    $0.category.section == .cleanupCenter
                        && $0.size > 0
                        && CleanupPathPolicy.isSameOrDescendant($0.url, of: root)
                        && isProtectedApplicationDataTarget($0.url)
                }
                .map {
                    (
                        $0.url.standardizedFileURL.path,
                        FileRecord(
                            url: $0.url,
                            size: $0.size,
                            modifiedAt: $0.modifiedAt,
                            isApplication: false
                        )
                    )
                },
            uniquingKeysWith: { first, _ in first }
        ).values).sorted { $0.url.path < $1.url.path }
    }

    private func isProtectedApplicationDataTarget(_ url: URL) -> Bool {
        let currentHome = protectedApplicationDataHome.standardizedFileURL
        guard CleanupPathPolicy.canonical(homeDirectory).path
                == CleanupPathPolicy.canonical(currentHome).path,
              CleanupPathPolicy.isSameOrDescendant(url, of: currentHome) else {
            return false
        }
        let path = url.standardizedFileURL.path.lowercased()
        return path.contains(
            "/library/containers/com.tencent.xinwechat/data/"
        ) || path.contains(
            "/library/containers/5zsl2cju2t.com.dingtalk.mac/data/"
        )
    }

    private func shouldAggregateTarget(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.path.lowercased()
        return path.contains("/message/messagetemp")
            || isModernWeChatReviewTarget(url)
            || path.contains("/dingtalkmac/")
            || path.contains("/private documents/ctglobalcache")
            || path.contains("/application support/google/chrome/")
            || path.contains("/application support/microsoft edge/")
            || path.contains("/com.docker.docker/data/vms")
    }

    private func validatedDynamicTargets(
        _ targets: [URL],
        within root: URL
    ) -> [URL] {
        Array(Dictionary(
            targets
                .map(\.standardizedFileURL)
                .filter {
                    CleanupPathPolicy.isSameOrDescendant($0, of: root)
                        && (
                            isChatDynamicTarget($0)
                                || isBrowserDynamicTarget($0)
                                || isBrowserExtensionDynamicTarget($0)
                        )
                }
                .map { ($0.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values).sorted { $0.path < $1.path }
    }

    private func isChatDynamicTarget(_ url: URL) -> Bool {
        let path = url.path.lowercased()
        let protectedCacheRoots = [
            "/library/containers/com.tencent.xinwechat/data/library/caches",
            "/library/containers/5zsl2cju2t.com.dingtalk.mac/data/library/caches"
        ]
        let isProtectedCacheRoot = protectedCacheRoots.contains {
            path.hasSuffix($0)
        }
        let isKnownProtectedCacheChild = protectedCacheRoots.contains {
            path.contains("\($0)/")
        }
        return path.contains("/message/messagetemp")
            || isModernWeChatReviewTarget(url)
            || path.contains("/dingtalkmac/")
            || path.contains("/private documents/ctglobalcache")
            || (!isProtectedCacheRoot && isKnownProtectedCacheChild)
    }

    private func isModernWeChatReviewTarget(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.path.lowercased()
        let marker = "/documents/xwechat_files/"
        guard let markerRange = path.range(of: marker) else {
            return path.contains(
                "/documents/app_data/radium/cache"
            ) || path.contains(
                "/documents/app_data/radium/xeditor/cache"
            ) || path.contains(
                "/documents/app_data/radium/xfile/cache"
            ) || path.hasSuffix(
                "/documents/caches"
            ) || path.hasSuffix(
                "/documents/cachedir"
            )
        }
        let relativePath = path[markerRange.upperBound...]
        let components = relativePath.split(separator: "/")
        guard components.count >= 2 else { return false }
        switch components[1] {
        case "cache", "temp":
            return true
        case "msg":
            guard components.count >= 3 else { return false }
            return ["attach", "file", "video"].contains(components[2])
        case "business":
            return components.count >= 3 && components[2] == "emoticon"
        default:
            return false
        }
    }

    private func isBrowserDynamicTarget(_ url: URL) -> Bool {
        let path = url.path.lowercased()
        return (
            path.contains("/application support/google/chrome/")
                || path.contains("/application support/microsoft edge/")
        ) && !path.contains("/extensions/")
    }

    private func isBrowserExtensionDynamicTarget(_ url: URL) -> Bool {
        let path = url.path.lowercased()
        return (
            path.contains("/application support/google/chrome/")
                || path.contains("/application support/microsoft edge/")
        ) && path.contains("/extensions/")
    }

    private func browserExtensionDirectories(home: URL) -> [URL] {
        let browserRoots = [
            home.appending(
                path: "Library/Application Support/Google/Chrome",
                directoryHint: .isDirectory
            ),
            home.appending(
                path: "Library/Application Support/Microsoft Edge",
                directoryHint: .isDirectory
            )
        ]
        var results: [URL] = []
        for browserRoot in browserRoots {
            let profiles = directoryChildren(at: browserRoot)
            for profile in profiles {
                let extensions = profile.appending(
                    path: "Extensions",
                    directoryHint: .isDirectory
                )
                let installedExtensions = directoryChildren(at: extensions)
                results.append(contentsOf: installedExtensions.filter {
                    (try? $0.resourceValues(
                        forKeys: [.isDirectoryKey, .isSymbolicLinkKey]
                    )).map {
                        $0.isDirectory == true && $0.isSymbolicLink != true
                    } ?? false
                })
            }
        }
        return results
    }

    private func discoverApplicationRecords(root: URL) async throws -> [FileRecord] {
        let home = homeDirectory
        var searchRoots: [URL] = []
        if root.pathExtension.lowercased() == "app" {
            searchRoots.append(root)
        } else if root.lastPathComponent.lowercased() == "applications" {
            searchRoots.append(root)
        } else {
            searchRoots.append(root.appending(path: "Applications", directoryHint: .isDirectory))
        }
        if CleanupPathPolicy.isSameOrDescendant(URL(fileURLWithPath: "/Applications"), of: root) {
            searchRoots.append(URL(fileURLWithPath: "/Applications", isDirectory: true))
        }
        if CleanupPathPolicy.isSameOrDescendant(home, of: root) {
            searchRoots.append(home.appending(path: "Applications", directoryHint: .isDirectory))
        }
        searchRoots = Array(Dictionary(
            searchRoots
                .filter { fileManager.isReadableFile(atPath: $0.path) }
                .map { ($0.standardizedFileURL.path, $0) },
            uniquingKeysWith: { first, _ in first }
        ).values)

        var applicationURLs: [URL] = []
        for searchRoot in searchRoots {
            try Task.checkCancellation()
            if searchRoot.pathExtension.lowercased() == "app" {
                applicationURLs.append(searchRoot)
                continue
            }
            let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey]
            guard let enumerator = fileManager.enumerator(
                at: searchRoot,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles],
                errorHandler: { _, _ in true }
            ) else { continue }
            while let url = enumerator.nextObject() as? URL {
                try Task.checkCancellation()
                guard let values = try? url.resourceValues(forKeys: Set(keys)),
                      values.isSymbolicLink != true else { continue }
                if url.pathExtension.lowercased() == "app", values.isDirectory == true {
                    let path = url.standardizedFileURL.path.lowercased()
                    if !path.contains(
                        "/scripting.localized/sample scripts.localized/"
                    ) {
                        applicationURLs.append(url)
                    }
                    enumerator.skipDescendants()
                } else if values.isPackage == true {
                    enumerator.skipDescendants()
                }
            }
        }
        return try await measuredRecords(for: applicationURLs) { _, _, _ in }
            .map {
                FileRecord(
                    url: $0.url,
                    size: $0.size,
                    modifiedAt: $0.modifiedAt,
                    isApplication: true,
                    fileCount: $0.fileCount
                )
            }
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
        case .updater: stage = .discovering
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
        } else if path.contains("/containers/com.tencent.xinwechat/")
                    || path.contains("/containers/5zsl2cju2t.com.dingtalk") {
            category = .chatCaches
        } else if path.contains("/.npm/")
                    || path.contains("/.cache/")
                    || path.contains("/.cocoapods/")
                    || path.contains("/.gradle/")
                    || path.contains("/.yarn/")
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
        } else if path.contains("/library/application support/google/chrome/")
                    && path.contains("/extensions/") {
            category = .browserExtensions
        } else if path.contains("/library/application support/microsoft edge/")
                    && path.contains("/extensions/") {
            category = .browserExtensions
        } else if (path.contains("/library/application support/google/chrome/")
                    || path.contains("/library/application support/microsoft edge/"))
                    && (path.contains("/cache/")
                        || path.hasSuffix("/cache")
                        || path.contains("/code cache/")
                        || path.hasSuffix("/code cache")
                        || path.contains("/gpucache/")
                        || path.hasSuffix("/gpucache")
                        || path.contains("/service worker/cachestorage/")
                        || path.hasSuffix("/service worker/cachestorage")) {
            category = .browserCache
        } else if path.contains("/service worker/")
                    || path.hasSuffix("/service worker")
                    || path.contains("/library/webkit/")
                    || path.hasSuffix("/library/webkit")
                    || path.contains("/library/httpstorages/")
                    || path.hasSuffix("/library/httpstorages") {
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
        let home = homeDirectory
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
                guard isPlausibleApplicationLeftover(
                    child,
                    under: root
                ),
                      !installedApps.matches(child),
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
                guard size > applicationLeftoverThreshold else { continue }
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

    private func isPlausibleApplicationLeftover(
        _ url: URL,
        under root: URL
    ) -> Bool {
        let rootName = root.lastPathComponent.lowercased()
        let candidate = rootName == "preferences"
            ? url.deletingPathExtension().lastPathComponent.lowercased()
            : url.lastPathComponent.lowercased()
        if rootName == "preferences",
           url.pathExtension.lowercased() != "plist" {
            return false
        }
        let components = candidate.split(
            separator: ".",
            omittingEmptySubsequences: true
        )
        guard components.count >= 3,
              ["com", "org", "net", "io", "ai", "app", "dev"]
                .contains(String(components[0])),
              !candidate.hasPrefix("com.apple."),
              !candidate.hasPrefix("group.com.apple.") else {
            return false
        }
        return true
    }

    private func scanStartupLocations(within root: URL) -> [ScanItem] {
        scanStartupLocations(within: [root])
    }

    private func scanStartupLocations(within authorizedRoots: [URL]) -> [ScanItem] {
        let isUITest = ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
        guard !isUITest else { return [] }
        let home = homeDirectory
        let isAuthorized: (URL) -> Bool = { candidate in
            authorizedRoots.contains {
                CleanupPathPolicy.isSameOrDescendant(candidate, of: $0)
            }
        }

        var output: [ScanItem] = []

        // 1. Background Items: LaunchAgents and LaunchDaemons
        var backgroundDirs = [
            home.appending(path: "Library/LaunchAgents", directoryHint: .isDirectory)
        ].filter(isAuthorized)
        for systemDirectory in [
            URL(fileURLWithPath: "/Library/LaunchAgents", isDirectory: true),
            URL(fileURLWithPath: "/Library/LaunchDaemons", isDirectory: true)
        ] where isAuthorized(systemDirectory) {
            backgroundDirs.append(systemDirectory)
        }

        for dir in backgroundDirs {
            guard fileManager.fileExists(atPath: dir.path) else { continue }
            guard let files = try? fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for file in files {
                let ext = file.pathExtension.lowercased()
                guard ext == "plist" || ext == "service" else { continue }
                let size = Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
                let modDate = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
                output.append(ScanItem(
                    url: file,
                    size: size,
                    modifiedAt: modDate,
                    category: .backgroundItems,
                    safety: .review,
                    reasonKey: .loginItemsAndBackgroundComponentsThatCanAffectStartup
                ))
            }
        }

        // 2. Login Items: Actual user applications configured for login startup
        let loginItemApps = getSystemLoginItemApplications(
            authorizedRoots: authorizedRoots
        )
        for appURL in loginItemApps
            where isAuthorized(appURL) {
            let size = (try? Self.fastDirectorySize(at: appURL)) ?? 10_000_000
            let modDate = (try? appURL.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
            output.append(ScanItem(
                url: appURL,
                size: size,
                modifiedAt: modDate,
                category: .loginItems,
                safety: .review,
                reasonKey: .loginItemsAndBackgroundComponentsThatCanAffectStartup
            ))
        }

        return output
    }

    private func getSystemLoginItemApplications(
        authorizedRoots: [URL]
    ) -> [URL] {
        let home = homeDirectory
        var results: [URL] = []
        var seenPaths = Set<String>()
        let isAuthorized: (URL) -> Bool = { candidate in
            authorizedRoots.contains {
                CleanupPathPolicy.isSameOrDescendant(candidate, of: $0)
            }
        }
        for appURL in sharedFileListLoginItemApplications()
            where appURL.pathExtension.lowercased() == "app"
                && isAuthorized(appURL)
                && fileManager.fileExists(atPath: appURL.path) {
            let path = appURL.standardizedFileURL.path
            if seenPaths.insert(path).inserted {
                results.append(appURL)
            }
        }
        let applicationRoots = authorizedRoots.flatMap { root -> [URL] in
            if root.lastPathComponent.lowercased() == "applications" {
                return [root]
            }
            return [
                root.appending(path: "Applications", directoryHint: .isDirectory)
            ]
        }

        let plistURL = home.appendingPathComponent("Library/Preferences/com.apple.loginitems.plist")
        if let data = try? Data(contentsOf: plistURL),
           let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
           let session = plist["SessionItems"] as? [String: Any],
           let CustomListItems = session["CustomListItems"] as? [[String: Any]] {
            for item in CustomListItems {
                if let name = item["Name"] as? String {
                    for applicationRoot in applicationRoots {
                        let appURL = applicationRoot.appending(
                            path: "\(name).app",
                            directoryHint: .isDirectory
                        )
                        let appPath = appURL.standardizedFileURL.path
                        if fileManager.fileExists(atPath: appPath),
                           seenPaths.insert(appPath).inserted {
                            results.append(appURL)
                            break
                        }
                    }
                }
            }
        }

        return results
    }

    private func sharedFileListLoginItemApplications() -> [URL] {
        let listKind = kLSSharedFileListSessionLoginItems
            .takeUnretainedValue()
        guard let unmanagedList = LSSharedFileListCreate(
            nil,
            listKind,
            nil
        ) else {
            return []
        }
        let list = unmanagedList.takeRetainedValue()
        var seed: UInt32 = 0
        guard let unmanagedSnapshot = LSSharedFileListCopySnapshot(
            list,
            &seed
        ) else {
            return []
        }
        let snapshot = unmanagedSnapshot.takeRetainedValue() as NSArray
        var results: [URL] = []
        for case let item as LSSharedFileListItem in snapshot {
            guard let value = LSSharedFileListItemCopyResolvedURL(
                item,
                0,
                nil
            ) else {
                continue
            }
            results.append(
                value.takeRetainedValue() as URL
            )
        }
        return results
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
            homeDirectory
                .appending(path: "Applications", directoryHint: .isDirectory)
        ]
        var index = InstalledApplicationIndex()
        if let currentIdentifier = Bundle.main.bundleIdentifier?.lowercased(),
           !currentIdentifier.isEmpty {
            index.bundleIdentifiers.insert(currentIdentifier)
        }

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

    private nonisolated static func fastDirectorySize(at root: URL) throws -> Int64 {
        try measureDirectory(at: root).size
    }

    private func directorySize(at root: URL) throws -> Int64 {
        try Self.fastDirectorySize(at: root)
    }
}
