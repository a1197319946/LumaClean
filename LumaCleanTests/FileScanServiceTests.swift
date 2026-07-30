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
        let oldOpenedAt = Date(
            timeIntervalSinceNow: -400 * 24 * 60 * 60
        )
        try setAccessAndModificationDate(oldOpenedAt, for: oldURL)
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
        let oldItem = try XCTUnwrap(output.items.first(where: {
            $0.category == .oldFiles && $0.displayName == "old.dat"
        }))
        XCTAssertEqual(
            try XCTUnwrap(oldItem.lastAccessedAt).timeIntervalSince1970,
            oldOpenedAt.timeIntervalSince1970,
            accuracy: 1
        )
        let duplicates = output.items.filter { $0.category == .duplicateFiles }
        XCTAssertEqual(duplicates.count, 2)
        XCTAssertEqual(duplicates.filter { $0.safety == .protected }.count, 1)
        XCTAssertEqual(duplicates.filter { $0.safety == .review }.count, 1)
        let application = try XCTUnwrap(output.items.first(where: { $0.category == .applicationBundles && $0.displayName == "Sample.app" }))
        XCTAssertGreaterThan(application.size, 0)
        XCTAssertEqual(output.summary.filesScanned, 6)
        XCTAssertGreaterThan(output.summary.reclaimableBytes, 0)
    }

    func testSpaceMapBuildsAReusableIndexForNestedDirectories() async throws {
        try write(Data(repeating: 0x4A, count: 8_192), to: "Parent/Child/file.bin")
        try write(Data(repeating: 0x4B, count: 4_096), to: "sibling.bin")
        try write(Data(repeating: 0x4C, count: 1_024), to: ".hidden.bin")

        let index = try await SpaceMapService().scan(root: fixtureURL)
        let rootItems = index.children(of: fixtureURL)
        let parent = try XCTUnwrap(
            rootItems.first(where: {
                $0.name == "Parent"
            })
        )
        let child = try XCTUnwrap(
            index.children(of: parent.url).first(where: {
                $0.name == "Child"
            })
        )
        let file = try XCTUnwrap(
            index.children(of: child.url).first(where: {
                $0.name == "file.bin"
            })
        )

        XCTAssertTrue(parent.isDirectory)
        XCTAssertTrue(child.isDirectory)
        XCTAssertGreaterThanOrEqual(parent.size, child.size)
        XCTAssertGreaterThanOrEqual(child.size, file.size)
        XCTAssertEqual(
            rootItems.first(where: { $0.name == ".hidden.bin" })?.isHidden,
            true
        )
    }

    func testSpaceMapDoesNotFollowSymbolicLinks() async throws {
        let target = try write(
            Data(repeating: 0x4D, count: 4_096),
            to: "Target/file.bin"
        ).deletingLastPathComponent()
        let link = fixtureURL.appending(path: "Target Alias")
        try FileManager.default.createSymbolicLink(
            at: link,
            withDestinationURL: target
        )

        let index = try await SpaceMapService().scan(root: fixtureURL)
        let rootItems = index.children(of: fixtureURL)

        XCTAssertTrue(rootItems.contains { $0.name == "Target" })
        XCTAssertFalse(rootItems.contains { $0.name == "Target Alias" })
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

    func testCleanupProgressReportsMeasuredDirectories() async throws {
        try write(
            Data(repeating: 0x11, count: 4_096),
            to: "Library/Caches/com.example/cache.bin"
        )
        try write(
            Data(repeating: 0x12, count: 4_096),
            to: "Library/Containers/com.tencent.xinWeChat/Data/Documents/xwechat_files/account/msg/attach/photo.dat"
        )
        let recorder = ScanLocationRecorder()

        _ = try await FileScanService(
            homeDirectory: fixtureURL
        ).scanSingleModule(
            .cleanup,
            root: fixtureURL,
            progress: { status in
                await recorder.append(status.currentFileName)
            }
        )

        let names = await recorder.names
        XCTAssertTrue(names.contains("Caches"))
        XCTAssertTrue(names.contains("attach"))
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

    func testCleanupModuleUsesTargetedAggregatesAndCompletesWithinBudget() async throws {
        for index in 0..<600 {
            try write(
                Data(repeating: UInt8(index % 255), count: 4_096),
                to: "Library/Caches/com.example/cache-\(index).bin"
            )
        }
        try write(
            Data(repeating: 0x31, count: 2 * 1_024 * 1_024),
            to: "Library/Developer/Xcode/DerivedData/SampleProject/build.bin"
        )
        try write(
            Data(repeating: 0x32, count: 3 * 1_024 * 1_024),
            to: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat/4.0/account/Message/MessageTemp/payload.bin"
        )
        try write(
            Data(repeating: 0x33, count: 1 * 1_024 * 1_024),
            to: ".npm/_cacache/package.bin"
        )
        let cacheRoot = fixtureURL.appendingPathComponent("Library/Caches")
        let cacheChildren = try FileManager.default.contentsOfDirectory(
            at: cacheRoot,
            includingPropertiesForKeys: nil
        )
        XCTAssertEqual(cacheChildren.count, 1)
        XCTAssertFalse(
            FastDirectorySizer.isPrivacyRestrictedContainerData(
                cacheChildren[0]
            ),
            "A normal cache directory was mistaken for protected container data"
        )
        let directCacheMeasurement = try FastDirectorySizer.measure(
            at: cacheChildren[0]
        )
        XCTAssertGreaterThan(
            directCacheMeasurement.fileCount,
            0,
            "The direct cache measurement did not enumerate fixture files"
        )
        let directCacheMeasurements = try FastDirectorySizer
            .measureChildrenWithFallback(
                at: cacheRoot
            )
        XCTAssertFalse(
            directCacheMeasurements.isEmpty,
            "The fast directory sizer did not return the cache fixture"
        )

        let scanner = FileScanService(homeDirectory: fixtureURL)
        let startedAt = Date()
        let items = try await scanner.scanSingleModule(.cleanup, root: fixtureURL)
        let elapsed = Date().timeIntervalSince(startedAt)

        XCTAssertTrue(
            items.contains(where: { $0.category == .systemCache }),
            "Cleanup items: \(items.map { "\($0.category.rawValue):\($0.url.lastPathComponent):\($0.size)" })"
        )
        XCTAssertTrue(items.contains(where: { $0.category == .xcodeJunk }))
        XCTAssertTrue(items.contains(where: { $0.category == .chatCaches }))
        XCTAssertTrue(items.contains(where: { $0.category == .packageCache }))
        XCTAssertTrue(items.contains {
            $0.category == .systemCache
                && $0.url.lastPathComponent == "com.example"
                && $0.size >= 600 * 4_096
        })
        XCTAssertTrue(items.contains {
            $0.category == .xcodeJunk
                && $0.url.lastPathComponent == "SampleProject"
                && $0.size >= 2 * 1_024 * 1_024
        })
        XCTAssertTrue(items.contains {
            $0.category == .chatCaches
                && $0.url.lastPathComponent == "MessageTemp"
                && $0.size >= 3 * 1_024 * 1_024
        })
        XCTAssertTrue(items.contains {
            $0.category == .packageCache
                && $0.url.lastPathComponent == "_cacache"
                && $0.size >= 1 * 1_024 * 1_024
        })
        XCTAssertFalse(items.contains(where: { $0.category == .projectBuildCache }))
        XCTAssertFalse(items.contains(where: { $0.category == .dockerData }))
        XCTAssertLessThan(items.count, 20, "Cache trees should be aggregated instead of emitting hundreds of rows")
        XCTAssertLessThan(elapsed, 8, "The deterministic cleanup fixture exceeded the scan-time budget")
    }

    func testModernWeChatMediaIsIncludedForReviewWithoutDatabases() async throws {
        let modernRoot = "Library/Containers/com.tencent.xinWeChat/Data/Documents/xwechat_files/account"
        try write(
            Data(repeating: 0x71, count: 3 * 1_024 * 1_024),
            to: "\(modernRoot)/msg/attach/photo.dat"
        )
        try write(
            Data(repeating: 0x72, count: 2 * 1_024 * 1_024),
            to: "\(modernRoot)/msg/file/document.dat"
        )
        try write(
            Data(repeating: 0x73, count: 1 * 1_024 * 1_024),
            to: "\(modernRoot)/msg/video/clip.dat"
        )
        try write(
            Data(repeating: 0x74, count: 512 * 1_024),
            to: "\(modernRoot)/cache/month/thumbnail.dat"
        )
        try write(
            Data(repeating: 0x75, count: 4 * 1_024 * 1_024),
            to: "\(modernRoot)/db_storage/message/history.db"
        )

        let items = try await FileScanService(
            homeDirectory: fixtureURL
        ).scanSingleModule(
            .cleanup,
            root: fixtureURL
        )
        let modernItems = items.filter {
            $0.category == .chatCaches
                && $0.url.path.contains("/Documents/xwechat_files/")
        }

        XCTAssertTrue(modernItems.contains { $0.url.lastPathComponent == "attach" })
        XCTAssertTrue(modernItems.contains { $0.url.lastPathComponent == "file" })
        XCTAssertTrue(modernItems.contains { $0.url.lastPathComponent == "video" })
        XCTAssertTrue(modernItems.contains { $0.url.lastPathComponent == "cache" })
        XCTAssertFalse(modernItems.contains {
            $0.url.path.contains("/db_storage/")
        })
        XCTAssertTrue(modernItems.allSatisfy { $0.safety == .review })
        XCTAssertGreaterThanOrEqual(
            modernItems.reduce(Int64(0)) { $0 + $1.size },
            6 * 1_024 * 1_024
        )
    }

    func testFullSmartScanCompletesWithinBudgetWithoutDroppingModules() async throws {
        for index in 0..<600 {
            try write(
                Data(repeating: UInt8(index % 255), count: 4_096),
                to: "Library/Caches/com.example/cache-\(index).bin"
            )
        }
        let duplicate = Data(repeating: 0x41, count: 16_384)
        let duplicateA = try write(
            duplicate,
            to: "Documents/duplicate-a.bin"
        )
        try write(duplicate, to: "Documents/duplicate-b.bin")
        try write(
            Data(repeating: 0x42, count: 2 * 1_024 * 1_024),
            to: "Applications/Nested/Sample.app/Contents/MacOS/Sample"
        )
        for index in 0..<5 {
            try write(
                Data("agent".utf8),
                to: "Library/LaunchAgents/com.example.agent\(index).plist"
            )
        }

        let recorder = ModuleEventRecorder()
        let startedAt = Date()
        let output = try await FileScanService(
            largeFileThreshold: 8_192,
            oldFileThreshold: 8_192,
            oldFileAge: 0,
            minimumDuplicateSize: 4_096,
            homeDirectory: fixtureURL
        ).scan(
            roots: [fixtureURL],
            moduleProgress: { event in
                await recorder.append(event)
            }
        )
        let elapsed = Date().timeIntervalSince(startedAt)
        let completedModules = await recorder.completedModules

        XCTAssertEqual(completedModules, SmartScanModule.allCases)
        XCTAssertTrue(
            output.items.contains { $0.category == .systemCache },
            "Smart Scan categories: \(output.items.map(\.category.rawValue))"
        )
        XCTAssertEqual(output.items.filter { $0.category == .duplicateFiles }.count, 2)
        XCTAssertFalse(output.items.contains {
            ($0.category == .largeFiles || $0.category == .oldFiles)
                && $0.url.standardizedFileURL
                    == duplicateA.standardizedFileURL
        })
        XCTAssertTrue(output.items.contains { $0.category == .applicationBundles })
        XCTAssertEqual(output.items.filter { $0.category == .backgroundItems }.count, 5)
        XCTAssertLessThan(elapsed, 8, "The deterministic full smart scan exceeded its time budget")
    }

    @MainActor
    func testSmartScanPublishesFirstActiveModuleBeforeBackgroundWorkStarts() async throws {
        let applications = fixtureURL.appending(
            path: "Applications",
            directoryHint: .isDirectory
        )
        try FileManager.default.createDirectory(
            at: applications,
            withIntermediateDirectories: true
        )
        let suiteName = "LumaCleanScanViewModelTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let permissions = PermissionStore(
            defaults: defaults,
            startupDiskDirectory: fixtureURL,
            homeDirectory: fixtureURL,
            applicationsDirectory: applications
        )
        try permissions.saveStartupDisk(url: fixtureURL)
        let model = ScanViewModel(
            scanner: FileScanService(homeDirectory: fixtureURL),
            permissions: permissions,
            history: HistoryStore(defaults: defaults),
            settings: SettingsStore(defaults: defaults)
        )
        model.bootstrap()
        for _ in 0..<100 where !model.hasSystemScanAccess {
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTAssertTrue(model.hasSystemScanAccess)

        model.startScan()
        XCTAssertEqual(model.phase, .scanning)
        XCTAssertEqual(model.status(for: .cleanup).phase, .scanning)
        model.cancelScan()
    }

    func testDeduplicationKeepsTheSamePathWhenItBelongsToDifferentCategories() {
        let sharedURL = fixtureURL.appendingPathComponent("Applications/Sample.app")
        let scanner = FileScanService(homeDirectory: fixtureURL)
        let items = [
            ScanItem(
                url: sharedURL,
                size: 1_024,
                modifiedAt: nil,
                category: .applicationBundles,
                safety: .review,
                reasonKey: .installedAppBundlesAndTheirStorageFootprint
            ),
            ScanItem(
                url: sharedURL,
                size: 1_024,
                modifiedAt: nil,
                category: .loginItems,
                safety: .review,
                reasonKey: .itemsConfiguredToStartWhenYouSignIn
            )
        ]

        let output = scanner.deduplicatedItems(items)

        XCTAssertEqual(output.count, 2)
        XCTAssertEqual(Set(output.map(\.category)), [.applicationBundles, .loginItems])
    }

    func testFullSmartScanIncludesTheSameDynamicCleanupSourcesAndBrowserExtensions() async throws {
        try write(
            Data(repeating: 0x51, count: 2 * 1_024 * 1_024),
            to: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat/4.0/account/Message/MessageTemp/cache.bin"
        )
        try write(
            Data(repeating: 0x52, count: 1 * 1_024 * 1_024),
            to: "Library/Application Support/Google/Chrome/Default/Cache/cache.bin"
        )
        try write(
            Data(repeating: 0x53, count: 32_768),
            to: "Library/Application Support/Google/Chrome/Default/Extensions/example/1.0/manifest.json"
        )

        let scanner = FileScanService(homeDirectory: fixtureURL)
        let cleanupItems = try await scanner.scanSingleModule(
            .cleanup,
            root: fixtureURL
        )
        let fullOutput = try await scanner.scan(root: fixtureURL)
        let cleanupPaths = Set(
            cleanupItems.map { $0.url.standardizedFileURL.path }
        )
        let fullCleanupPaths = Set(
            fullOutput.items
                .filter { $0.category.section == .cleanupCenter }
                .map { $0.url.standardizedFileURL.path }
        )

        XCTAssertTrue(cleanupPaths.isSubset(of: fullCleanupPaths))
        XCTAssertTrue(fullOutput.items.contains {
            $0.category == .chatCaches
                && $0.url.path.contains("MessageTemp")
                && $0.size > 0
        })
        XCTAssertTrue(fullOutput.items.contains {
            $0.category == .browserCache && $0.size > 0
        })
        XCTAssertTrue(fullOutput.items.contains {
            $0.category == .browserExtensions && $0.size > 0
        })
    }

    func testCleanupModuleReusesKnownDynamicTargetsWithoutDroppingUnifiedResults() async throws {
        let cachedChatTarget = fixtureURL.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat/4.0/account/Message/MessageTemp",
            directoryHint: .isDirectory
        )
        let cachedBrowserTarget = fixtureURL.appending(
            path: "Library/Application Support/Google/Chrome/Default/Cache",
            directoryHint: .isDirectory
        )
        let cachedChatAggregateTarget = fixtureURL.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Library/Caches/account",
            directoryHint: .isDirectory
        )
        let blockedWeChatAggregateRoot = fixtureURL.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Library/Caches",
            directoryHint: .isDirectory
        )
        let blockedDingTalkAggregateRoot = fixtureURL.appending(
            path: "Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/Library/Caches",
            directoryHint: .isDirectory
        )
        try write(
            Data(repeating: 0x61, count: 2 * 1_024 * 1_024),
            to: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat/4.0/account/Message/MessageTemp/chat-cache.bin"
        )
        try write(
            Data(repeating: 0x62, count: 1 * 1_024 * 1_024),
            to: "Library/Application Support/Google/Chrome/Default/Cache/browser-cache.bin"
        )
        try write(
            Data(repeating: 0x63, count: 512 * 1_024),
            to: "Library/Caches/com.example/system-cache.bin"
        )
        try write(
            Data(repeating: 0x64, count: 768 * 1_024),
            to: "Library/Containers/com.tencent.xinWeChat/Data/Library/Caches/account/payload.bin"
        )

        let scanner = FileScanService(homeDirectory: fixtureURL)
        let discoveredItems = try await scanner.scanSingleModule(
            .cleanup,
            root: fixtureURL
        )
        let reusedItems = try await scanner.scanSingleModule(
                .cleanup,
                root: fixtureURL,
                knownDynamicTargets: [
                    cachedChatTarget,
                    cachedBrowserTarget,
                    cachedChatAggregateTarget,
                    blockedWeChatAggregateRoot,
                    blockedDingTalkAggregateRoot
                ]
            )

        let discoveredResults = Set(discoveredItems.map {
            "\($0.category.rawValue):\($0.url.standardizedFileURL.path):\($0.size)"
        })
        let reusedResults = Set(reusedItems.map {
            "\($0.category.rawValue):\($0.url.standardizedFileURL.path):\($0.size)"
        })
        XCTAssertTrue(discoveredResults.isSubset(of: reusedResults))
        XCTAssertTrue(reusedItems.contains {
            $0.category == .chatCaches
                && $0.url.standardizedFileURL == cachedChatTarget.standardizedFileURL
                && $0.size >= 2 * 1_024 * 1_024
        })
        XCTAssertTrue(reusedItems.contains {
            $0.category == .browserCache
                && $0.url.standardizedFileURL == cachedBrowserTarget.standardizedFileURL
                && $0.size >= 1 * 1_024 * 1_024
        })
        XCTAssertTrue(reusedItems.contains {
            $0.category == .systemCache
                && $0.size >= 512 * 1_024
        })
        XCTAssertTrue(reusedItems.contains {
            $0.category == .chatCaches
                && $0.url.standardizedFileURL == cachedChatAggregateTarget.standardizedFileURL
                && $0.size >= 768 * 1_024
        })
        XCTAssertFalse(reusedItems.contains {
            $0.url.standardizedFileURL == blockedWeChatAggregateRoot.standardizedFileURL
                || $0.url.standardizedFileURL == blockedDingTalkAggregateRoot.standardizedFileURL
        })
    }

    func testCleanupModuleUsesLastKnownMeasurementForProtectedApplicationData() async throws {
        let protectedChatTarget = fixtureURL.appending(
            path: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat/4.0/account/Message/MessageTemp",
            directoryHint: .isDirectory
        )
        try write(
            Data(repeating: 0x65, count: 4_096),
            to: "Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat/4.0/account/Message/MessageTemp/live-cache.bin"
        )
        let lastKnownSize: Int64 = 9 * 1_024 * 1_024
        let lastKnownItem = ScanItem(
            url: protectedChatTarget,
            size: lastKnownSize,
            modifiedAt: .distantPast,
            category: .chatCaches,
            safety: .safe,
            reasonKey: ScanCategory.chatCaches.explanationKey
        )

        let items = try await FileScanService(
            homeDirectory: fixtureURL,
            protectedApplicationDataHome: fixtureURL
        ).scanSingleModule(
            .cleanup,
            root: fixtureURL,
            knownDynamicTargets: [protectedChatTarget],
            knownDynamicItems: [lastKnownItem]
        )

        let protectedResult = try XCTUnwrap(items.first {
            $0.url.standardizedFileURL == protectedChatTarget.standardizedFileURL
        })
        XCTAssertEqual(protectedResult.category, .chatCaches)
        XCTAssertEqual(protectedResult.size, lastKnownSize)
    }

    func testSpaceMapMeasuresAllTopLevelFoldersWithinBudget() async throws {
        for directory in 0..<40 {
            for file in 0..<250 {
                try write(
                    Data(repeating: UInt8((directory + file) % 255), count: 512),
                    to: "Folder-\(directory)/file-\(file).bin"
                )
            }
        }

        let progress = ProgressRecorder()
        let startedAt = Date()
        let index = try await SpaceMapService().scan(root: fixtureURL) { value in
            await progress.append(value)
        }
        let items = index.children(of: fixtureURL)
        let elapsed = Date().timeIntervalSince(startedAt)
        let progressValues = await progress.values

        XCTAssertEqual(items.count, 40)
        XCTAssertTrue(items.allSatisfy { $0.isDirectory && $0.size > 0 })
        XCTAssertGreaterThanOrEqual(
            items.reduce(Int64(0)) { $0 + $1.size },
            10_000 * 512
        )
        XCTAssertLessThan(
            elapsed,
            2,
            "The deterministic 10,000-file space-map fixture exceeded its time budget"
        )
        XCTAssertEqual(progressValues.last ?? -1, 1, accuracy: 0.001)
        XCTAssertTrue(
            zip(progressValues, progressValues.dropFirst()).allSatisfy {
                $0.0 <= $0.1
            }
        )
        XCTAssertLessThan(
            progressValues.count,
            30,
            "Space-map progress callbacks should remain throttled"
        )
    }

    func testSpaceMapUsesKnownMeasurementsForRestrictedContainerData() async throws {
        try write(
            Data(repeating: 0x41, count: 4_096),
            to: "Library/ordinary.bin"
        )
        let restrictedURL = try write(
            Data(repeating: 0x42, count: 4_096),
            to: "Library/Containers/com.example.private/Data/cache.bin"
        )
        let knownSize: Int64 = 9 * 1_024 * 1_024
        let knownItem = ScanItem(
            url: restrictedURL,
            size: knownSize,
            modifiedAt: nil,
            category: .chatCaches,
            safety: .safe,
            reasonKey: ScanCategory.chatCaches.explanationKey
        )

        let index = try await SpaceMapService().scan(
            root: fixtureURL,
            knownRestrictedItems: [knownItem]
        )
        let items = index.children(of: fixtureURL)

        let library = try XCTUnwrap(items.first {
            $0.url.lastPathComponent == "Library"
        })
        XCTAssertGreaterThanOrEqual(library.size, knownSize + 4_096)
    }

    func testOrganizerScansPersonalFoldersWithoutEnteringAppContainers() async throws {
        let duplicate = Data(repeating: 0x51, count: 8_192)
        try write(duplicate, to: "Desktop/copy-a.bin")
        try write(duplicate, to: "Documents/copy-b.bin")
        try write(
            duplicate,
            to: "Library/Containers/com.tencent.xinWeChat/Data/copy-c.bin"
        )

        let items = try await FileScanService(
            minimumDuplicateSize: 4_096,
            homeDirectory: fixtureURL,
            protectedApplicationDataHome: fixtureURL
        ).scanSingleModule(
            .organizer,
            roots: [fixtureURL]
        )

        let duplicates = items.filter { $0.category == .duplicateFiles }
        XCTAssertEqual(duplicates.count, 2)
        let restrictedPath = fixtureURL.appending(
            path: "Library/Containers",
            directoryHint: .isDirectory
        ).standardizedFileURL.path
        XCTAssertFalse(duplicates.contains {
            CleanupPathPolicy.isSameOrDescendant(
                $0.url,
                of: URL(
                    fileURLWithPath: restrictedPath,
                    isDirectory: true
                )
            )
        })
    }

    func testSecurityScanTargetsQuarantineAndSuspiciousLaunchSignals() async throws {
        let installer = try write(
            Data(repeating: 0x61, count: 4_096),
            to: "Downloads/review.pkg"
        )
        try addQuarantineAttribute(to: installer)
        let launchPlist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" \
        "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>
        <key>Label</key><string>test.suspicious</string>
        <key>Program</key><string>/tmp/unknown-helper</string>
        </dict></plist>
        """
        try write(
            Data(launchPlist.utf8),
            to: "Library/LaunchAgents/test.suspicious.plist"
        )

        let items = try await FileScanService(
            homeDirectory: fixtureURL
        ).scanSingleModule(.security, root: fixtureURL)

        XCTAssertTrue(items.contains {
            $0.url.standardizedFileURL == installer.standardizedFileURL
                && $0.category == .quarantineItems
        })
        XCTAssertTrue(items.contains {
            $0.url.lastPathComponent == "test.suspicious.plist"
                && $0.category == .malwareSignals
        })
    }

    func testExtensionManagerSeparatesBrowserAndAppBundlePlugins() async throws {
        let manifest = """
        {"name":"Fixture Browser Extension","version":"1.0"}
        """
        try write(
            Data(manifest.utf8),
            to: "Library/Application Support/Google/Chrome/Default/Extensions/fixture/1.0/manifest.json"
        )
        try write(
            Data("plugin".utf8),
            to: "Applications/Demo.app/Contents/PlugIns/Share.appex/Contents/plugin"
        )

        let items = await ExtensionManagerService(
            homeDirectory: fixtureURL
        ).scanExtensions(within: [
            fixtureURL,
            fixtureURL.appending(
                path: "Applications",
                directoryHint: .isDirectory
            )
        ])

        let browser = try XCTUnwrap(items.first {
            $0.category == .browserExtension
        })
        XCTAssertTrue(browser.name.contains("Fixture Browser Extension"))
        XCTAssertTrue(browser.allowsTrashRemoval)
        let appPlugin = try XCTUnwrap(items.first {
            $0.category == .appExtension
        })
        XCTAssertFalse(appPlugin.allowsTrashRemoval)
    }

    func testApplicationModuleFindsNestedApplicationFoldersWithinAuthorizedRoot() async throws {
        try write(Data("one".utf8), to: "Applications/Adobe/Product.app/Contents/MacOS/Product")
        try write(Data("two".utf8), to: "Applications/Utilities/Helper.app/Contents/MacOS/Helper")

        let items = try await FileScanService(homeDirectory: fixtureURL)
            .scanSingleModule(.applications, root: fixtureURL)

        XCTAssertEqual(items.filter { $0.category == .applicationBundles }.count, 2)
        XCTAssertTrue(items.contains { $0.displayName == "Product.app" })
        XCTAssertTrue(items.contains { $0.displayName == "Helper.app" })
    }

    func testApplicationModuleCombinesHomeAndSystemApplicationAuthorizations() async throws {
        try write(
            Data("home".utf8),
            to: "Applications/HomeTool.app/Contents/MacOS/HomeTool"
        )
        let systemBase = FileManager.default.temporaryDirectory
            .appending(
                path: "LumaCleanSystemApplicationRoot-\(UUID().uuidString)",
                directoryHint: .isDirectory
            )
        let systemApplications = systemBase.appending(
            path: "Applications",
            directoryHint: .isDirectory
        )
        let systemExecutable = systemApplications
            .appending(path: "SystemTool.app/Contents/MacOS/SystemTool")
        try FileManager.default.createDirectory(
            at: systemExecutable.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("system".utf8).write(to: systemExecutable)
        defer { try? FileManager.default.removeItem(at: systemBase) }

        let items = try await FileScanService(homeDirectory: fixtureURL)
            .scanSingleModule(
                .applications,
                roots: [fixtureURL, systemApplications]
            )

        let applicationNames = Set(
            items
                .filter { $0.category == .applicationBundles }
                .map(\.displayName)
        )
        XCTAssertEqual(applicationNames, Set(["HomeTool.app", "SystemTool.app"]))
    }

    func testApplicationLeftoversRequireSpecificBundleIdentifierNames() async throws {
        try write(
            Data(repeating: 0x11, count: 8_192),
            to: "Library/Caches/Google/cache.bin"
        )
        try write(
            Data(repeating: 0x22, count: 8_192),
            to: "Library/Caches/com.example.abandoned/cache.bin"
        )

        let items = try await FileScanService(
            applicationLeftoverThreshold: 4_096,
            homeDirectory: fixtureURL
        ).scanSingleModule(
            .applications,
            roots: [fixtureURL]
        )

        let leftovers = items.filter { $0.category == .appLeftovers }
        XCTAssertTrue(leftovers.contains {
            $0.url.lastPathComponent == "com.example.abandoned"
        })
        XCTAssertFalse(leftovers.contains {
            $0.url.lastPathComponent == "Google"
        })
    }

    func testStartupModuleDoesNotGuessLoginItemsFromInstalledApplicationNames() async throws {
        try write(Data("app".utf8), to: "Applications/WeChat.app/Contents/MacOS/WeChat")
        for index in 0..<5 {
            try write(
                Data("agent".utf8),
                to: "Library/LaunchAgents/com.example.agent\(index).plist"
            )
        }

        let items = try await FileScanService(homeDirectory: fixtureURL)
            .scanSingleModule(.startup, root: fixtureURL)

        XCTAssertEqual(items.filter { $0.category == .backgroundItems }.count, 5)
        XCTAssertTrue(items.filter { $0.category == .loginItems }.isEmpty)
    }

    func testStartupModuleUsesApplicationsAuthorizationForConfiguredLoginItems() async throws {
        let systemBase = FileManager.default.temporaryDirectory
            .appending(
                path: "LumaCleanStartupApplicationRoot-\(UUID().uuidString)",
                directoryHint: .isDirectory
            )
        let applications = systemBase.appending(
            path: "Applications",
            directoryHint: .isDirectory
        )
        let executable = applications.appending(
            path: "LaunchMe.app/Contents/MacOS/LaunchMe"
        )
        try FileManager.default.createDirectory(
            at: executable.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("launch".utf8).write(to: executable)
        defer { try? FileManager.default.removeItem(at: systemBase) }

        let loginItems: [String: Any] = [
            "SessionItems": [
                "CustomListItems": [
                    ["Name": "LaunchMe"]
                ]
            ]
        ]
        let loginItemsData = try PropertyListSerialization.data(
            fromPropertyList: loginItems,
            format: .binary,
            options: 0
        )
        try write(
            loginItemsData,
            to: "Library/Preferences/com.apple.loginitems.plist"
        )

        let items = try await FileScanService(homeDirectory: fixtureURL)
            .scanSingleModule(
                .startup,
                roots: [fixtureURL, applications]
            )

        let loginItem = try XCTUnwrap(
            items.first { $0.category == .loginItems }
        )
        XCTAssertEqual(loginItem.displayName, "LaunchMe.app")
        XCTAssertTrue(
            CleanupPathPolicy.isSameOrDescendant(loginItem.url, of: applications)
        )
    }

    func testAppUpdaterFindsNestedAppsAndDoesNotClaimUnknownAppsAreCurrent() async throws {
        let info: [String: Any] = [
            "CFBundleName": "Nested App",
            "CFBundleIdentifier": "com.example.nested",
            "CFBundleShortVersionString": "1.2.3"
        ]
        let plist = try PropertyListSerialization.data(
            fromPropertyList: info,
            format: .xml,
            options: 0
        )
        try write(plist, to: "Applications/Utilities/Nested.app/Contents/Info.plist")
        try write(
            Data(repeating: 0x51, count: 32_768),
            to: "Applications/Utilities/Nested.app/Contents/MacOS/Nested"
        )

        let results = await AppUpdaterService()
            .scanInstalledApps(within: fixtureURL, checkForUpdates: false)

        let app = try XCTUnwrap(results.first)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(app.appName, "Nested App")
        XCTAssertEqual(app.bundleIdentifier, "com.example.nested")
        XCTAssertEqual(app.currentVersion, "1.2.3")
        XCTAssertEqual(app.updateStatus, .unavailable)
        XCTAssertGreaterThan(app.size, 0)
    }

    func testExtensionManagerStaysInsideAuthorizedRootAndMeasuresPackages() async throws {
        try write(
            Data(repeating: 0x61, count: 16_384),
            to: "Library/QuickLook/Demo.qlgenerator/Contents/MacOS/Demo"
        )
        try write(
            Data(repeating: 0x62, count: 24_576),
            to: "Applications/Sample.app/Contents/PlugIns/Share.appex/Contents/MacOS/Share"
        )

        let service = ExtensionManagerService(homeDirectory: fixtureURL)
        let allItems = await service.scanExtensions(within: fixtureURL)
        let appOnlyItems = await service.scanExtensions(
            within: fixtureURL.appending(path: "Applications", directoryHint: .isDirectory)
        )

        XCTAssertEqual(allItems.count, 2)
        XCTAssertTrue(allItems.contains { $0.category == .quickLook && $0.size > 0 })
        XCTAssertTrue(allItems.contains { $0.category == .appExtension && $0.size > 0 })
        XCTAssertEqual(appOnlyItems.count, 1)
        XCTAssertEqual(appOnlyItems.first?.category, .appExtension)
    }

    func testRealStartupDiskSpaceMapBenchmarkWhenExplicitlyEnabled() async throws {
        let markerPath = FileManager.default.temporaryDirectory
            .appendingPathComponent("lumaclean-real-spacemap-benchmark")
            .path
        guard ProcessInfo.processInfo.environment["LUMACLEAN_REAL_SPACEMAP_BENCHMARK"] == "1"
                || FileManager.default.fileExists(atPath: markerPath) else {
            throw XCTSkip(
                "Set LUMACLEAN_REAL_SPACEMAP_BENCHMARK=1 for the read-only startup-disk benchmark"
            )
        }

        let preferencesURL = SystemPathResolver.currentUserHomeDirectory
            .appending(
                path: "Library/Containers/app.lumaclean.mac/Data/Library/Preferences/app.lumaclean.mac.plist",
                directoryHint: .notDirectory
            )
        let preferencesData = try Data(contentsOf: preferencesURL)
        let preferences = try XCTUnwrap(
            PropertyListSerialization.propertyList(
                from: preferencesData,
                options: [],
                format: nil
            ) as? [String: Any]
        )
        let bookmarkData = try XCTUnwrap(
            preferences["systemScanBookmark.startupDisk"] as? Data
        )
        var bookmarkIsStale = false
        let startupDisk = try URL(
            resolvingBookmarkData: bookmarkData,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &bookmarkIsStale
        )
        guard startupDisk.path == "/" else {
            throw XCTSkip(
                "Grant Macintosh HD access in LumaClean before running the real benchmark"
            )
        }
        guard startupDisk.startAccessingSecurityScopedResource() else {
            XCTFail("The saved Macintosh HD security-scoped bookmark could not be opened")
            return
        }
        defer { startupDisk.stopAccessingSecurityScopedResource() }

        let startedAt = Date()
        let index = try await SpaceMapService().scan(root: startupDisk)
        let elapsed = Date().timeIntervalSince(startedAt)
        let itemCount = index.itemCount
        let rootBytes = index.children(of: startupDisk).reduce(Int64(0)) {
            $0 + $1.size
        }

        print(
            "LUMACLEAN_REAL_SPACEMAP_BENCHMARK "
                + "elapsed=\(elapsed) items=\(itemCount) bytes=\(rootBytes)"
        )
        XCTAssertGreaterThan(
            itemCount,
            100_000,
            "The benchmark did not cover enough of the real startup disk"
        )
        XCTAssertGreaterThan(
            rootBytes,
            10 * 1_024 * 1_024 * 1_024,
            "The benchmark byte coverage is too small for a startup-disk comparison"
        )
        XCTAssertLessThan(
            elapsed,
            90,
            "The real startup-disk space-map scan exceeded its performance budget"
        )
    }

    func testRealHomeCleanupBenchmarkWhenExplicitlyEnabled() async throws {
        let markerPath = FileManager.default.temporaryDirectory
            .appendingPathComponent("lumaclean-real-home-benchmark")
            .path
        guard ProcessInfo.processInfo.environment["LUMACLEAN_REAL_HOME_BENCHMARK"] == "1"
                || FileManager.default.fileExists(atPath: markerPath) else {
            throw XCTSkip("Set LUMACLEAN_REAL_HOME_BENCHMARK=1 for the read-only physical-Mac comparison")
        }
        let home = SystemPathResolver.currentUserHomeDirectory
        let scanner = FileScanService(homeDirectory: home)
        let startedAt = Date()
        let items = try await scanner.scanSingleModule(.cleanup, root: home)
        let elapsed = Date().timeIntervalSince(startedAt)
        let total = items.reduce(Int64(0)) { $0 + $1.size }
        let categories = Dictionary(grouping: items, by: \.category)
            .mapValues { $0.reduce(Int64(0)) { $0 + $1.size } }
            .sorted { $0.key.rawValue < $1.key.rawValue }
            .map { "\($0.key.rawValue)=\($0.value)" }
            .joined(separator: ",")
        print("LUMACLEAN_REAL_HOME_BENCHMARK elapsed=\(elapsed) items=\(items.count) bytes=\(total) categories=\(categories)")
        XCTAssertGreaterThan(
            items.count,
            10,
            "The benchmark did not cover the real Home folder; grant the app Home access before comparing scan time"
        )
        XCTAssertGreaterThan(
            total,
            1_024 * 1_024 * 1_024,
            "The benchmark coverage is too small to compare against CleanMyMac"
        )
        XCTAssertLessThan(elapsed, 36, "Cleanup scan is slower than the measured CleanMyMac baseline")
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

    private func setAccessAndModificationDate(
        _ date: Date,
        for url: URL
    ) throws {
        let value = timeval(
            tv_sec: time_t(date.timeIntervalSince1970),
            tv_usec: 0
        )
        var values = [value, value]
        let result = values.withUnsafeMutableBufferPointer { buffer in
            url.path.withCString { path in
                utimes(path, buffer.baseAddress)
            }
        }
        if result != 0 {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
    }
}

private actor ProgressRecorder {
    private(set) var values: [Double] = []
    func append(_ value: Double) { values.append(value) }
}

private actor ScanLocationRecorder {
    private(set) var names: [String] = []
    func append(_ name: String) { names.append(name) }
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
