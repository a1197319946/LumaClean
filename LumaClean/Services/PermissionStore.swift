import Foundation

struct SystemScanAuthorization: Equatable {
    var startupDiskURL: URL?
    var homeURL: URL?
    var applicationsURL: URL?

    var isComplete: Bool { startupDiskURL != nil }

    var authorizedRoots: [URL] {
        startupDiskURL.map { [$0] } ?? []
    }
}

final class PermissionStore {
    enum PermissionError: LocalizedError {
        case bookmarkCreationFailed
        case bookmarkResolutionFailed
        case unexpectedLocation

        var errorDescription: String? {
            switch self {
            case .bookmarkCreationFailed:
                return AppText.text(.lumacleanCouldNotRememberThisFolder)
            case .bookmarkResolutionFailed:
                return AppText.text(.folderAccessExpiredPleaseChooseTheFolderAgain)
            case .unexpectedLocation:
                return AppText.text(.grantTheRequestedSystemFolderToContinue)
            }
        }
    }

    private let defaults: UserDefaults
    private let legacyBookmarkKey = "selectedFolderBookmark"
    private let startupDiskBookmarkKey = "systemScanBookmark.startupDisk"
    private let legacyHomeBookmarkKey = "systemScanBookmark.home"
    private let legacyApplicationsBookmarkKey = "systemScanBookmark.applications"
    private let startupDiskDirectory: URL
    private let homeDirectory: URL
    private let applicationsDirectory: URL

    init(
        defaults: UserDefaults = .standard,
        startupDiskDirectory: URL = URL(fileURLWithPath: "/", isDirectory: true),
        homeDirectory: URL? = nil,
        applicationsDirectory: URL = URL(fileURLWithPath: "/Applications", isDirectory: true)
    ) {
        self.defaults = defaults
        self.startupDiskDirectory = startupDiskDirectory
        self.homeDirectory = homeDirectory ?? SystemPathResolver.currentUserHomeDirectory
        self.applicationsDirectory = applicationsDirectory
    }

    var expectedStartupDiskURL: URL { startupDiskDirectory }

    func saveStartupDisk(url: URL) throws {
        guard Self.canonical(url) == Self.canonical(startupDiskDirectory) else {
            throw PermissionError.unexpectedLocation
        }
        do {
            let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
            defaults.set(data, forKey: startupDiskBookmarkKey)
        } catch {
            throw PermissionError.bookmarkCreationFailed
        }
    }

    func restoreSystemAuthorization() throws -> SystemScanAuthorization {
        clearLegacyBookmarks()
        guard let startupDiskURL = try restoreStartupDisk() else {
            return SystemScanAuthorization()
        }
        return authorization(for: startupDiskURL)
    }

    func clear() {
        defaults.removeObject(forKey: startupDiskBookmarkKey)
        clearLegacyBookmarks()
    }

    func authorization(for startupDiskURL: URL) -> SystemScanAuthorization {
        SystemScanAuthorization(
            startupDiskURL: startupDiskURL,
            homeURL: homeDirectory,
            applicationsURL: applicationsDirectory
        )
    }

    private func restoreStartupDisk() throws -> URL? {
        guard let data = defaults.data(forKey: startupDiskBookmarkKey) else {
            return nil
        }
        var stale = false
        do {
            let url = try URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            )
            guard Self.canonical(url) == Self.canonical(startupDiskDirectory) else {
                defaults.removeObject(forKey: startupDiskBookmarkKey)
                throw PermissionError.unexpectedLocation
            }
            if stale { try saveStartupDisk(url: url) }
            return url
        } catch {
            if error is PermissionError { throw error }
            throw PermissionError.bookmarkResolutionFailed
        }
    }

    private func clearLegacyBookmarks() {
        defaults.removeObject(forKey: legacyBookmarkKey)
        defaults.removeObject(forKey: legacyHomeBookmarkKey)
        defaults.removeObject(forKey: legacyApplicationsBookmarkKey)
    }

    private static func canonical(_ url: URL) -> String {
        url.standardizedFileURL.resolvingSymlinksInPath().path
    }
}
