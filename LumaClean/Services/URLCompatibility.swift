import Foundation

extension URL {
    enum LumaDirectoryHint {
        case inferFromPath
        case isDirectory
        case notDirectory
    }

    func lumaAppending(
        path component: String,
        directoryHint: LumaDirectoryHint = .inferFromPath
    ) -> URL {
        switch directoryHint {
        case .isDirectory:
            return appendingPathComponent(component, isDirectory: true)
        case .notDirectory:
            return appendingPathComponent(component, isDirectory: false)
        case .inferFromPath:
            return appendingPathComponent(component)
        }
    }
}
