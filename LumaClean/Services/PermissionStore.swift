import Foundation

enum SystemScanLocation: String, CaseIterable, Hashable, Sendable {
    case home
    case applications
}

struct SystemScanAuthorization: Equatable {
    var locations: [SystemScanLocation: URL] = [:]

    var homeURL: URL? { locations[.home] }
    var applicationsURL: URL? { locations[.applications] }
    var isComplete: Bool { homeURL != nil && applicationsURL != nil }

    var authorizedRoots: [URL] {
        SystemScanLocation.allCases.compactMap { locations[$0] }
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
    private let homeDirectory: URL
    private let applicationsDirectory: URL

    init(
        defaults: UserDefaults = .standard,
        homeDirectory: URL? = nil,
        applicationsDirectory: URL = URL(fileURLWithPath: "/Applications", isDirectory: true)
    ) {
        self.defaults = defaults
        self.homeDirectory = homeDirectory ?? SystemPathResolver.currentUserHomeDirectory
        self.applicationsDirectory = applicationsDirectory
    }

    func expectedURL(for location: SystemScanLocation) -> URL {
        switch location {
        case .home: return homeDirectory
        case .applications: return applicationsDirectory
        }
    }

    func save(url: URL, for location: SystemScanLocation) throws {
        guard Self.canonical(url) == Self.canonical(expectedURL(for: location)) else {
            throw PermissionError.unexpectedLocation
        }
        do {
            let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
            defaults.set(data, forKey: bookmarkKey(for: location))
        } catch {
            throw PermissionError.bookmarkCreationFailed
        }
    }

    func restoreSystemAuthorization() throws -> SystemScanAuthorization {
        try migrateLegacyBookmarkIfPossible()
        var restored: [SystemScanLocation: URL] = [:]
        for location in SystemScanLocation.allCases {
            do {
                if let url = try restore(location) {
                    restored[location] = url
                }
            } catch {
                clear(location)
            }
        }
        return SystemScanAuthorization(locations: restored)
    }

    func clear(_ location: SystemScanLocation? = nil) {
        if let location {
            defaults.removeObject(forKey: bookmarkKey(for: location))
        } else {
            for location in SystemScanLocation.allCases {
                defaults.removeObject(forKey: bookmarkKey(for: location))
            }
            defaults.removeObject(forKey: legacyBookmarkKey)
        }
    }

    private func restore(_ location: SystemScanLocation) throws -> URL? {
        guard let data = defaults.data(forKey: bookmarkKey(for: location)) else { return nil }
        var stale = false
        do {
            let url = try URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            )
            guard Self.canonical(url) == Self.canonical(expectedURL(for: location)) else {
                defaults.removeObject(forKey: bookmarkKey(for: location))
                throw PermissionError.unexpectedLocation
            }
            if stale { try save(url: url, for: location) }
            return url
        } catch {
            if error is PermissionError { throw error }
            throw PermissionError.bookmarkResolutionFailed
        }
    }

    private func migrateLegacyBookmarkIfPossible() throws {
        guard let data = defaults.data(forKey: legacyBookmarkKey) else { return }
        var stale = false
        guard let legacyURL = try? URL(
            resolvingBookmarkData: data,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        ) else {
            defaults.removeObject(forKey: legacyBookmarkKey)
            return
        }

        if Self.canonical(legacyURL) == Self.canonical(homeDirectory) {
            try save(url: legacyURL, for: .home)
        } else if Self.canonical(legacyURL) == Self.canonical(applicationsDirectory) {
            try save(url: legacyURL, for: .applications)
        }
        defaults.removeObject(forKey: legacyBookmarkKey)
    }

    private func bookmarkKey(for location: SystemScanLocation) -> String {
        "systemScanBookmark.\(location.rawValue)"
    }

    private static func canonical(_ url: URL) -> String {
        url.standardizedFileURL.resolvingSymlinksInPath().path
    }
}
