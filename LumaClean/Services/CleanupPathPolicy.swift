import Foundation

enum CleanupPathDecision: Equatable {
    case allowed
    case denied(String)
}

enum CleanupPathPolicy {
    private static let protectedSystemRoots = [
        URL(fileURLWithPath: "/System", isDirectory: true),
        URL(fileURLWithPath: "/bin", isDirectory: true),
        URL(fileURLWithPath: "/sbin", isDirectory: true),
        URL(fileURLWithPath: "/usr", isDirectory: true),
        URL(fileURLWithPath: "/private", isDirectory: true),
        URL(fileURLWithPath: "/dev", isDirectory: true),
        URL(fileURLWithPath: "/Library", isDirectory: true)
    ]

    static func decision(
        for candidate: URL,
        authorizedRoots: [URL],
        protectedRuntimeRoots: [URL] = [],
        fileManager: FileManager = .default
    ) -> CleanupPathDecision {
        let original = candidate.standardizedFileURL
        if let values = try? original.resourceValues(forKeys: [.isSymbolicLinkKey]),
           values.isSymbolicLink == true {
            return .denied(AppText.text(.symbolicLinksAreNeverRemovedDirectly))
        }

        let target = canonical(candidate)
        guard target.path != "/" else {
            return .denied(AppText.text(.theDiskRootIsProtected))
        }
        if protectedSystemRoots.contains(where: { isSameOrDescendant(target, of: $0) }) {
            return .denied(AppText.text(.thisSystemLocationIsProtected))
        }
        if protectedRuntimeRoots.contains(where: { isSameOrDescendant(target, of: $0) }) {
            return .denied(AppText.text(.thisLocationIsCurrentlyUsedByLumaclean))
        }
        guard authorizedRoots.map(canonical).contains(where: { isStrictDescendant(target, of: $0) }) else {
            return .denied(AppText.text(.theItemIsOutsideAFolderYouExplicitlyAuthorized))
        }
        if target.pathExtension.lowercased() == "app",
           fileManager.fileExists(atPath: target.lumaAppending(path: "Contents/_MASReceipt/receipt").path) {
            return .denied(AppText.text(.macAppStoreAppsMustBeRemovedInFinderOrLaunchpad))
        }
        return .allowed
    }

    static func isSameOrDescendant(_ candidate: URL, of root: URL) -> Bool {
        let childPath = canonical(candidate).path
        let rootPath = canonical(root).path
        guard rootPath != "/" else { return childPath.hasPrefix("/") }
        return childPath == rootPath || childPath.hasPrefix(rootPath + "/")
    }

    static func isStrictDescendant(_ candidate: URL, of root: URL) -> Bool {
        canonical(candidate).path != canonical(root).path && isSameOrDescendant(candidate, of: root)
    }

    static func canonical(_ url: URL) -> URL {
        url.standardizedFileURL.resolvingSymlinksInPath()
    }
}
