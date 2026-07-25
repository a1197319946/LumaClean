import XCTest
import Darwin
@testable import LumaClean

final class FileScanServiceTests: XCTestCase {
    private var fixtureURL: URL!

    override func setUpWithError() throws {
        fixtureURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("LumaCleanScanTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: fixtureURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let fixtureURL { try? FileManager.default.removeItem(at: fixtureURL) }
    }

    func testScanClassifiesJunkLargeOldDuplicatesAndApplications() async throws {
        try write(Data(repeating: 0x41, count: 512), to: "Library/Caches/com.example/cache.tmp")
        try write(Data(repeating: 0x42, count: 2_048), to: "Movies/large.bin")
        let oldURL = try write(Data(repeating: 0x43, count: 1_200), to: "Archive/old.dat")
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -400 * 24 * 60 * 60)], ofItemAtPath: oldURL.path)
        let duplicate = Data(repeating: 0x44, count: 8_192)
        try write(duplicate, to: "Duplicates/copy-a.dat")
        try write(duplicate, to: "Duplicates/copy-b.dat")
        let appURL = fixtureURL.appendingPathComponent("Applications/Sample.app/Contents", isDirectory: true)
        try FileManager.default.createDirectory(at: appURL, withIntermediateDirectories: true)
        try write(Data("binary".utf8), to: "Applications/Sample.app/Contents/Sample")

        let scanner = FileScanService(
            largeFileThreshold: 1_500,
            oldFileThreshold: 1_000,
            oldFileAge: 180 * 24 * 60 * 60,
            minimumDuplicateSize: 4_096
        )
        let output = try await scanner.scan(root: fixtureURL)

        XCTAssertTrue(output.items.contains(where: { $0.category == .systemCache && $0.displayName == "cache.tmp" }))
        XCTAssertTrue(output.items.contains(where: { $0.category == .largeFiles && $0.displayName == "large.bin" }))
        XCTAssertTrue(output.items.contains(where: { $0.category == .oldFiles && $0.displayName == "old.dat" }))
        let duplicates = output.items.filter { $0.category == .duplicateFiles }
        XCTAssertEqual(duplicates.count, 2)
        XCTAssertEqual(duplicates.filter { $0.safety == .protected }.count, 1)
        XCTAssertEqual(duplicates.filter { $0.safety == .review }.count, 1)
        let application = try XCTUnwrap(output.items.first(where: { $0.category == .applicationBundles && $0.displayName == "Sample.app" }))
        XCTAssertGreaterThan(application.size, 0)
        XCTAssertEqual(output.summary.filesScanned, 6)
        XCTAssertGreaterThan(output.summary.reclaimableBytes, 0)
    }

    func testPersonalLogOutsideCacheOrLogsFolderIsNotAutoSelected() async throws {
        try write(Data("valuable notes".utf8), to: "Documents/research.log")
        let output = try await FileScanService().scan(root: fixtureURL)
        XCTAssertFalse(output.items.contains(where: { $0.displayName == "research.log" && $0.safety == .safe }))
    }

    func testDifferentContentWithSameSizeIsNotDuplicate() async throws {
        try write(Data(repeating: 0x01, count: 8_192), to: "one.dat")
        try write(Data(repeating: 0x02, count: 8_192), to: "two.dat")
        let output = try await FileScanService(minimumDuplicateSize: 4_096).scan(root: fixtureURL)
        XCTAssertFalse(output.items.contains(where: { $0.category == .duplicateFiles }))
    }

    func testProgressReachesOne() async throws {
        try write(Data(repeating: 0x01, count: 5_000), to: "file.dat")
        let progress = ProgressRecorder()
        _ = try await FileScanService().scan(root: fixtureURL) { status in
            await progress.append(status.fractionCompleted)
        }
        let values = await progress.values
        XCTAssertEqual(values.last ?? -1, 1, accuracy: 0.001)
        XCTAssertTrue(values.allSatisfy { (0...1).contains($0) })
    }

    func testSmartScanModulesCompleteInVisibleOrder() async throws {
        try write(Data(repeating: 0x01, count: 5_000), to: "Library/Caches/com.example/cache.tmp")
        let recorder = ModuleEventRecorder()

        _ = try await FileScanService().scan(
            root: fixtureURL,
            moduleProgress: { event in
                await recorder.append(event)
            }
        )

        let completedModules = await recorder.completedModules
        XCTAssertEqual(completedModules, SmartScanModule.allCases)
    }

    func testScanHandlesSparseLargeFileAndApplicationPackage() async throws {
        let large = fixtureURL.appendingPathComponent("Movies/sparse-video.mov")
        try FileManager.default.createDirectory(
            at: large.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        FileManager.default.createFile(atPath: large.path, contents: nil)
        let handle = try FileHandle(forWritingTo: large)
        try handle.truncate(atOffset: 105 * 1_024 * 1_024)
        try handle.close()

        let executable = fixtureURL
            .appendingPathComponent("Applications/Demo.app/Contents/MacOS/Demo")
        try FileManager.default.createDirectory(
            at: executable.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("demo".utf8).write(to: executable)

        let output = try await FileScanService().scan(root: fixtureURL)

        XCTAssertTrue(output.items.contains {
            $0.url.standardizedFileURL.path == large.standardizedFileURL.path
                && $0.category == .largeFiles
        })
        XCTAssertTrue(output.items.contains {
            $0.url.lastPathComponent == "Demo.app"
                && $0.category == .applicationBundles
        })
    }

    func testQuarantineSignalOnlySurfacesReviewableDownloads() async throws {
        let movie = try write(Data(repeating: 0x21, count: 2_048), to: "Movies/video.mov")
        let installer = try write(Data(repeating: 0x22, count: 2_048), to: "Downloads/tool.pkg")
        try addQuarantineAttribute(to: movie)
        try addQuarantineAttribute(to: installer)

        let output = try await FileScanService(
            largeFileThreshold: 1_024,
            oldFileThreshold: .max
        ).scan(root: fixtureURL)
        let categories = output.items.map {
            "\($0.url.lastPathComponent):\($0.category.rawValue)"
        }.joined(separator: ", ")

        XCTAssertTrue(output.items.contains {
            $0.url.standardizedFileURL.path == movie.standardizedFileURL.path
                && $0.category == .largeFiles
        }, categories)
        XCTAssertFalse(output.items.contains {
            $0.url.standardizedFileURL.path == movie.standardizedFileURL.path
                && $0.category == .quarantineItems
        })
        XCTAssertTrue(output.items.contains {
            $0.url.standardizedFileURL.path == installer.standardizedFileURL.path
                && $0.category == .quarantineItems
        }, categories)
    }

    @discardableResult
    private func write(_ data: Data, to relativePath: String) throws -> URL {
        let url = fixtureURL.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)
        return url
    }

    private func addQuarantineAttribute(to url: URL) throws {
        let value = Data("0081;00000000;LumaCleanTests;".utf8)
        let result = value.withUnsafeBytes { bytes in
            url.path.withCString { path in
                "com.apple.quarantine".withCString { name in
                    setxattr(path, name, bytes.baseAddress, bytes.count, 0, XATTR_NOFOLLOW)
                }
            }
        }
        if result != 0 && errno != EPERM {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
    }
}

private actor ProgressRecorder {
    private(set) var values: [Double] = []
    func append(_ value: Double) { values.append(value) }
}

private actor ModuleEventRecorder {
    private var completed: [SmartScanModule] = []

    func append(_ event: SmartScanModuleEvent) {
        if case .completed(let module, _) = event {
            completed.append(module)
        }
    }

    var completedModules: [SmartScanModule] { completed }
}
