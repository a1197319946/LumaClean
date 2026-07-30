import Darwin
import Foundation

actor SpaceMapService {
    private struct PendingDirectory: Sendable {
        let nodeIndex: Int
        let url: URL
    }

    private struct BulkDirectoryEntry: Sendable {
        let name: String
        let objectType: UInt32
        let allocatedBytes: Int64
        let isHidden: Bool
    }

    private struct ScannedDirectory: Sendable {
        let directory: PendingDirectory
        let entries: [BulkDirectoryEntry]?
    }

    private struct BulkDirectoryReader {
        private var attributes = SpaceMapService.bulkAttributeList()
        private var buffer = [UInt8](repeating: 0, count: 64 * 1_024)

        mutating func entries(at directory: URL) -> [BulkDirectoryEntry]? {
            let descriptor = directory.path.withCString {
                open(
                    $0,
                    O_RDONLY | O_CLOEXEC | O_DIRECTORY | O_NOFOLLOW | O_NONBLOCK
                )
            }
            guard descriptor >= 0 else { return nil }
            defer { close(descriptor) }

            var entries: [BulkDirectoryEntry] = []
            while true {
                guard !Task.isCancelled else { return nil }
                let count = buffer.withUnsafeMutableBytes {
                    getattrlistbulk(
                        descriptor,
                        &attributes,
                        $0.baseAddress,
                        $0.count,
                        UInt64(FSOPT_PACK_INVAL_ATTRS)
                    )
                }
                guard count >= 0 else { return nil }
                guard count > 0 else { return entries }

                buffer.withUnsafeBytes { rawBuffer in
                    guard let bufferStart = rawBuffer.baseAddress else { return }
                    var entryOffset = 0
                    for _ in 0..<count {
                        guard entryOffset + MemoryLayout<UInt32>.size <= rawBuffer.count else {
                            return
                        }
                        let entryStart = bufferStart.advanced(by: entryOffset)
                        let length = Int(entryStart.loadUnaligned(as: UInt32.self))
                        guard length >= MemoryLayout<UInt32>.size
                                + MemoryLayout<attribute_set_t>.size,
                              entryOffset + length <= rawBuffer.count else {
                            return
                        }
                        defer { entryOffset += length }

                        var fieldOffset = MemoryLayout<UInt32>.size
                        let returned = entryStart
                            .advanced(by: fieldOffset)
                            .loadUnaligned(as: attribute_set_t.self)
                        fieldOffset += MemoryLayout<attribute_set_t>.size

                        var entryError: UInt32 = 0
                        if returned.commonattr & UInt32(ATTR_CMN_ERROR) != 0 {
                            guard fieldOffset + MemoryLayout<UInt32>.size <= length else {
                                continue
                            }
                            entryError = entryStart
                                .advanced(by: fieldOffset)
                                .loadUnaligned(as: UInt32.self)
                            fieldOffset += MemoryLayout<UInt32>.size
                        }

                        guard returned.commonattr & UInt32(ATTR_CMN_NAME) != 0,
                              fieldOffset + MemoryLayout<attrreference_t>.size <= length else {
                            continue
                        }
                        let nameFieldOffset = fieldOffset
                        let nameField = entryStart.advanced(by: fieldOffset)
                        let nameReference = nameField.loadUnaligned(as: attrreference_t.self)
                        fieldOffset += MemoryLayout<attrreference_t>.size

                        var objectType: UInt32 = 0
                        if returned.commonattr & UInt32(ATTR_CMN_OBJTYPE) != 0 {
                            guard fieldOffset + MemoryLayout<UInt32>.size <= length else {
                                continue
                            }
                            objectType = entryStart
                                .advanced(by: fieldOffset)
                                .loadUnaligned(as: UInt32.self)
                            fieldOffset += MemoryLayout<UInt32>.size
                        }

                        var fileFlags: UInt32 = 0
                        if returned.commonattr & UInt32(ATTR_CMN_FLAGS) != 0 {
                            guard fieldOffset + MemoryLayout<UInt32>.size <= length else {
                                continue
                            }
                            fileFlags = entryStart
                                .advanced(by: fieldOffset)
                                .loadUnaligned(as: UInt32.self)
                            fieldOffset += MemoryLayout<UInt32>.size
                        }

                        var allocatedBytes: Int64 = 0
                        if returned.fileattr & UInt32(ATTR_FILE_ALLOCSIZE) != 0 {
                            guard fieldOffset + MemoryLayout<Int64>.size <= length else {
                                continue
                            }
                            allocatedBytes = entryStart
                                .advanced(by: fieldOffset)
                                .loadUnaligned(as: Int64.self)
                        }

                        let nameOffset = nameFieldOffset
                            + Int(nameReference.attr_dataoffset)
                        let nameLength = Int(nameReference.attr_length)
                        if entryError == 0,
                           nameOffset >= 0,
                           nameLength > 0,
                           nameOffset + nameLength <= length {
                            let nameBytes = UnsafeRawBufferPointer(
                                start: entryStart.advanced(by: nameOffset),
                                count: nameLength
                            )
                            let terminator = nameBytes.firstIndex(of: 0)
                                ?? nameBytes.endIndex
                            let name = String(
                                decoding: nameBytes[..<terminator],
                                as: UTF8.self
                            )
                            if name != "." && name != ".." {
                                entries.append(
                                    BulkDirectoryEntry(
                                        name: name,
                                        objectType: objectType,
                                        allocatedBytes: returned.fileattr
                                            & UInt32(ATTR_FILE_ALLOCSIZE) != 0
                                            ? max(0, allocatedBytes)
                                            : 0,
                                        isHidden: name.hasPrefix(".")
                                            || fileFlags & UInt32(UF_HIDDEN) != 0
                                    )
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    func scan(
        root: URL,
        knownRestrictedItems: [ScanItem] = [],
        progress: @escaping @Sendable (Double) async -> Void = { _ in }
    ) async throws -> SpaceMapIndex {
        let normalizedRoot = root.standardizedFileURL
        let normalizedRootPath = normalizedRoot.path
        let isStartupDiskScan = normalizedRootPath == "/"
        let excludesRestrictedContainerData =
            !FastDirectorySizer.isPrivacyRestrictedContainerData(normalizedRoot)
        let restrictedFallbackBytes = Self.restrictedFallbackBytesByVisibleParent(
            from: knownRestrictedItems,
            root: normalizedRoot
        )
        var nodes = [
            SpaceMapIndex.Node(
                name: "",
                parentIndex: -1,
                firstChildIndex: -1,
                nextSiblingIndex: -1,
                totalSize: 4_096
                    + restrictedFallbackBytes[normalizedRootPath, default: 0],
                isDirectory: true,
                isHidden: false
            )
        ]
        var pendingDirectories = [
            PendingDirectory(nodeIndex: 0, url: normalizedRoot)
        ]
        let workerLimit = max(
            2,
            min(8, ProcessInfo.processInfo.activeProcessorCount)
        )
        let directoryBatchSize = workerLimit * 16
        var completedDirectories = 0
        var maximumProgress = 0.01
        var lastProgressUpdate = ContinuousClock.now
        await progress(maximumProgress)

        while !pendingDirectories.isEmpty {
            try Task.checkCancellation()
            let batchCount = min(directoryBatchSize, pendingDirectories.count)
            let batchStart = pendingDirectories.count - batchCount
            let batch = Array(pendingDirectories[batchStart...])
            pendingDirectories.removeSubrange(batchStart...)
            let scannedDirectories = await Self.scanDirectoryBatch(
                batch,
                workerLimit: workerLimit
            )
            try Task.checkCancellation()

            for scannedDirectory in scannedDirectories {
                let directory = scannedDirectory.directory
                guard let entries = scannedDirectory.entries else {
                    if directory.nodeIndex == 0 {
                        throw CocoaError(.fileReadNoPermission)
                    }
                    completedDirectories += 1
                    continue
                }
                if directory.nodeIndex == 0,
                   isStartupDiskScan,
                   entries.isEmpty {
                    throw CocoaError(.fileReadNoPermission)
                }

                for entry in entries {
                    let isDirectory = entry.objectType == UInt32(VDIR.rawValue)
                    let isRegularFile = entry.objectType == UInt32(VREG.rawValue)
                    guard isDirectory || isRegularFile else { continue }

                    let childURL: URL?
                    if isDirectory {
                        if isStartupDiskScan,
                           directory.nodeIndex == 0,
                           Self.isStartupDiskPseudoDirectory(entry.name) {
                            continue
                        }
                        if isStartupDiskScan,
                           entry.name == "Volumes",
                           directory.url.path == "/System" {
                            continue
                        }
                        let url = directory.url.appending(
                            path: entry.name,
                            directoryHint: .isDirectory
                        )
                        if excludesRestrictedContainerData,
                           Self.mayBeRestrictedContainerData(entry.name),
                           FastDirectorySizer.isPrivacyRestrictedContainerData(url) {
                            continue
                        }
                        childURL = url
                    } else {
                        childURL = nil
                    }

                    let nodeIndex = nodes.count
                    let previousFirstChild = nodes[directory.nodeIndex].firstChildIndex
                    nodes[directory.nodeIndex].firstChildIndex = nodeIndex
                    let restrictedBytes: Int64
                    if !restrictedFallbackBytes.isEmpty,
                       let childURL {
                        restrictedBytes = restrictedFallbackBytes[
                            childURL.path,
                            default: 0
                        ]
                    } else {
                        restrictedBytes = 0
                    }
                    nodes.append(
                        SpaceMapIndex.Node(
                            name: entry.name,
                            parentIndex: directory.nodeIndex,
                            firstChildIndex: -1,
                            nextSiblingIndex: previousFirstChild,
                            totalSize: isDirectory
                                ? 4_096 + restrictedBytes
                                : max(0, entry.allocatedBytes),
                            isDirectory: isDirectory,
                            isHidden: entry.isHidden
                        )
                    )

                    if let childURL {
                        pendingDirectories.append(
                            PendingDirectory(
                                nodeIndex: nodeIndex,
                                url: childURL
                            )
                        )
                    }
                }

                completedDirectories += 1
                let now = ContinuousClock.now
                if lastProgressUpdate.duration(to: now) >= .milliseconds(120) {
                    let discoveredDirectories = completedDirectories
                        + pendingDirectories.count
                    let completedFraction = Double(completedDirectories)
                        / Double(max(1, discoveredDirectories))
                    maximumProgress = max(
                        maximumProgress,
                        min(0.88, 0.02 + 0.86 * completedFraction)
                    )
                    await progress(maximumProgress)
                    lastProgressUpdate = now
                }
            }
        }

        try Task.checkCancellation()
        await progress(max(maximumProgress, 0.96))

        if nodes.count > 1 {
            for nodeIndex in stride(
                from: nodes.count - 1,
                through: 1,
                by: -1
            ) {
                let parentIndex = nodes[nodeIndex].parentIndex
                nodes[parentIndex].totalSize += nodes[nodeIndex].totalSize
            }
        }

        try Task.checkCancellation()
        await progress(1)
        return SpaceMapIndex(
            root: normalizedRoot,
            nodes: nodes
        )
    }

    private nonisolated static func directoryEntries(
        at directory: URL,
        reader: inout BulkDirectoryReader
    ) -> [BulkDirectoryEntry]? {
        if let entries = reader.entries(at: directory) {
            let hasUsableObjectType = entries.contains {
                $0.objectType == UInt32(VDIR.rawValue)
                    || $0.objectType == UInt32(VREG.rawValue)
            }
            if entries.isEmpty || hasUsableObjectType {
                return entries
            }
        }
        return foundationDirectoryEntries(at: directory)
    }

    private nonisolated static func scanDirectoryBatch(
        _ directories: [PendingDirectory],
        workerLimit: Int
    ) async -> [ScannedDirectory] {
        let workerCount = min(workerLimit, directories.count)
        let chunkSize = max(
            1,
            (directories.count + workerCount - 1) / workerCount
        )
        return await withTaskGroup(
            of: [ScannedDirectory].self,
            returning: [ScannedDirectory].self
        ) { group in
            for chunkStart in stride(
                from: 0,
                to: directories.count,
                by: chunkSize
            ) {
                let chunkEnd = min(
                    directories.count,
                    chunkStart + chunkSize
                )
                let chunk = Array(directories[chunkStart..<chunkEnd])
                group.addTask(priority: .utility) {
                    var reader = BulkDirectoryReader()
                    var output: [ScannedDirectory] = []
                    output.reserveCapacity(chunk.count)
                    for directory in chunk {
                        guard !Task.isCancelled else { break }
                        output.append(
                            ScannedDirectory(
                                directory: directory,
                                entries: directoryEntries(
                                    at: directory.url,
                                    reader: &reader
                                )
                            )
                        )
                    }
                    return output
                }
            }

            var output: [ScannedDirectory] = []
            output.reserveCapacity(directories.count)
            for await chunk in group {
                output.append(contentsOf: chunk)
            }
            return output
        }
    }

    private nonisolated static func foundationDirectoryEntries(
        at directory: URL
    ) -> [BulkDirectoryEntry]? {
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .isHiddenKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .fileSizeKey
        ]
        guard let children = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: Array(keys),
            options: []
        ) else {
            return nil
        }
        return children.compactMap { child in
            guard let values = try? child.resourceValues(forKeys: keys),
                  values.isSymbolicLink != true else {
                return nil
            }
            let objectType: UInt32
            if values.isDirectory == true {
                objectType = UInt32(VDIR.rawValue)
            } else if values.isRegularFile == true {
                objectType = UInt32(VREG.rawValue)
            } else {
                return nil
            }
            return BulkDirectoryEntry(
                name: child.lastPathComponent,
                objectType: objectType,
                allocatedBytes: Int64(
                    values.totalFileAllocatedSize
                        ?? values.fileAllocatedSize
                        ?? values.fileSize
                        ?? 0
                ),
                isHidden: values.isHidden == true
                    || child.lastPathComponent.hasPrefix(".")
            )
        }
    }

    private nonisolated static func bulkAttributeList() -> attrlist {
        var attributes = attrlist()
        attributes.bitmapcount = UInt16(ATTR_BIT_MAP_COUNT)
        attributes.commonattr = UInt32(ATTR_CMN_RETURNED_ATTRS)
            | UInt32(ATTR_CMN_ERROR)
            | UInt32(ATTR_CMN_NAME)
            | UInt32(ATTR_CMN_OBJTYPE)
            | UInt32(ATTR_CMN_FLAGS)
        attributes.fileattr = UInt32(ATTR_FILE_ALLOCSIZE)
        return attributes
    }

    private nonisolated static func isStartupDiskPseudoDirectory(
        _ name: String
    ) -> Bool {
        switch name {
        case ".file",
             ".nofollow",
             ".resolve",
             ".vol",
             "dev",
             "net",
             "Network",
             "Volumes":
            return true
        default:
            return false
        }
    }

    private nonisolated static func mayBeRestrictedContainerData(
        _ name: String
    ) -> Bool {
        switch name {
        case "CloudStorage",
             "Data",
             "Group Containers",
             "Mobile Documents":
            return true
        default:
            return false
        }
    }

    private nonisolated static func restrictedFallbackBytesByVisibleParent(
        from items: [ScanItem],
        root: URL
    ) -> [String: Int64] {
        var fallbackBytes: [String: Int64] = [:]
        var seen = Set<String>()
        for item in items {
            let itemURL = item.url.standardizedFileURL
            guard item.size > 0,
                  seen.insert(itemURL.path).inserted,
                  CleanupPathPolicy.isSameOrDescendant(itemURL, of: root),
                  FastDirectorySizer.isPrivacyRestrictedContainerData(itemURL) else {
                continue
            }

            var visibleParent = itemURL
            while visibleParent.path != root.path,
                  FastDirectorySizer.isPrivacyRestrictedContainerData(visibleParent) {
                let parent = visibleParent.deletingLastPathComponent().standardizedFileURL
                guard parent.path != visibleParent.path else { break }
                visibleParent = parent
            }
            fallbackBytes[visibleParent.path, default: 0] += item.size
        }
        return fallbackBytes
    }
}
