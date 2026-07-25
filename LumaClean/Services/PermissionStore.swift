import Foundation

final class PermissionStore {
    enum PermissionError: LocalizedError {
        case bookmarkCreationFailed
        case bookmarkResolutionFailed

        var errorDescription: String? {
            switch self {
            case .bookmarkCreationFailed:
                return AppText.text(.lumacleanCouldNotRememberThisFolder)
            case .bookmarkResolutionFailed:
                return AppText.text(.folderAccessExpiredPleaseChooseTheFolderAgain)
            }
        }
    }

    private let defaults: UserDefaults
    private let bookmarkKey = "selectedFolderBookmark"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(url: URL) throws {
        do {
            let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
            defaults.set(data, forKey: bookmarkKey)
        } catch {
            throw PermissionError.bookmarkCreationFailed
        }
    }

    func restore() throws -> URL? {
        guard let data = defaults.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        do {
            let url = try URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            )
            if stale { try save(url: url) }
            return url
        } catch {
            throw PermissionError.bookmarkResolutionFailed
        }
    }

    func clear() {
        defaults.removeObject(forKey: bookmarkKey)
    }
}

