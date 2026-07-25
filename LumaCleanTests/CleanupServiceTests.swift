import XCTest
@testable import LumaClean

final class CleanupServiceTests: XCTestCase {
    func testCleanupMovesFileToSystemTrash() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("LumaCleanTrashTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("throw-away.log")
        let bytes = Data(repeating: 0x7A, count: 4_096)
        try bytes.write(to: file)
        let item = ScanItem(
            url: file,
            size: Int64(bytes.count),
            modifiedAt: .now,
            category: .systemCache,
            safety: .safe,
            reason: "Test fixture"
        )

        let result = await CleanupService().moveToTrash(items: [item])

        XCTAssertEqual(result.reclaimedBytes, 4_096)
        XCTAssertEqual(result.removedURLs, [file])
        XCTAssertTrue(result.failures.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        try? FileManager.default.removeItem(at: folder)
    }

    func testProtectedItemIsNeverRemoved() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("LumaCleanProtected-\(UUID().uuidString).dat")
        try Data("keep".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let item = ScanItem(url: file, size: 4, modifiedAt: .now, category: .duplicateFiles, safety: .protected, reason: "Keeper")
        let result = await CleanupService().moveToTrash(items: [item])
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertEqual(result.reclaimedBytes, 0)
        XCTAssertTrue(result.removedURLs.isEmpty)
    }

    func testCleanupReportsLiveProgressForEveryFile() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("LumaCleanProgressTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        var items: [ScanItem] = []
        for index in 1...8 {
            let file = folder.appendingPathComponent("progress-\(index).tmp")
            try Data(repeating: UInt8(index), count: 1_024).write(to: file)
            items.append(ScanItem(
                url: file,
                size: 1_024,
                modifiedAt: .now,
                category: .systemCache,
                safety: .safe,
                reason: "Progress fixture"
            ))
        }

        let recorder = CleanupProgressRecorder()
        let result = await CleanupService(maxConcurrentOperations: 4).moveToTrash(items: items) { event in
            await recorder.record(event)
        }
        let snapshot = await recorder.snapshot

        XCTAssertEqual(result.removedURLs.count, items.count)
        XCTAssertEqual(snapshot.startedTotal, items.count)
        XCTAssertEqual(snapshot.processingNames.count, items.count)
        XCTAssertEqual(snapshot.succeededNames.count, items.count)
        XCTAssertTrue(snapshot.failedNames.isEmpty)
    }
}

private actor CleanupProgressRecorder {
    private var startedTotalValue = 0
    private var processingNamesValue = Set<String>()
    private var succeededNamesValue = Set<String>()
    private var failedNamesValue = Set<String>()

    func record(_ event: CleanupServiceEvent) {
        switch event {
        case .started(let totalItems, _): startedTotalValue = totalItems
        case .processing(let item): processingNamesValue.insert(item.displayName)
        case .succeeded(let item, _): succeededNamesValue.insert(item.displayName)
        case .failed(let item, _): failedNamesValue.insert(item.displayName)
        }
    }

    var snapshot: Snapshot {
        Snapshot(
            startedTotal: startedTotalValue,
            processingNames: processingNamesValue,
            succeededNames: succeededNamesValue,
            failedNames: failedNamesValue
        )
    }

    struct Snapshot {
        let startedTotal: Int
        let processingNames: Set<String>
        let succeededNames: Set<String>
        let failedNames: Set<String>
    }
}
