#if DEBUG
import Foundation

enum UITestFixtureFactory {
    static func create(fileManager: FileManager = .default) throws -> URL {
        let support = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let root = support.appendingPathComponent("LumaClean/UITestFixture", isDirectory: true)
        if fileManager.fileExists(atPath: root.path) {
            try fileManager.removeItem(at: root)
        }
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)

        try write(Data(repeating: 0x11, count: 12_000), to: "Library/Caches/session.log", root: root, fileManager: fileManager)
        for index in 1...3 {
            try write(
                Data(repeating: UInt8(index), count: 8_000 + index),
                to: "Library/Caches/live-progress-\(index).tmp",
                root: root,
                fileManager: fileManager
            )
        }
        let duplicate = Data(repeating: 0x22, count: 300_000)
        try write(duplicate, to: "Documents/report-copy-a.bin", root: root, fileManager: fileManager)
        try write(duplicate, to: "Documents/report-copy-b.bin", root: root, fileManager: fileManager)

        let large = root.appendingPathComponent("Movies/large-video.mov")
        try fileManager.createDirectory(at: large.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x33, count: 2 * 1_024 * 1_024).write(to: large)

        let appExecutable = root.appendingPathComponent("Applications/Demo.app/Contents/MacOS/Demo")
        try fileManager.createDirectory(at: appExecutable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("demo".utf8).write(to: appExecutable)
        return root
    }

    private static func write(_ data: Data, to relativePath: String, root: URL, fileManager: FileManager) throws {
        let url = root.appendingPathComponent(relativePath)
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)
    }
}
#endif
