import Darwin
import Foundation

enum SystemPathResolver {
    static var currentUserHomeDirectory: URL {
        resolvedHomeDirectory(
            fileManagerHome: FileManager.default.homeDirectoryForCurrentUser,
            passwdHome: posixHomeDirectory()
        )
    }

    static func resolvedHomeDirectory(
        fileManagerHome: URL,
        passwdHome: URL?
    ) -> URL {
        (passwdHome ?? fileManagerHome).standardizedFileURL
    }

    private static func posixHomeDirectory() -> URL? {
        let suggestedSize = sysconf(_SC_GETPW_R_SIZE_MAX)
        let bufferSize = suggestedSize > 0 ? Int(suggestedSize) : 16_384
        var entry = passwd()
        var result: UnsafeMutablePointer<passwd>?
        var buffer = [CChar](repeating: 0, count: bufferSize)
        let status = getpwuid_r(
            getuid(),
            &entry,
            &buffer,
            buffer.count,
            &result
        )
        guard status == 0, result != nil, let directory = entry.pw_dir else {
            return nil
        }
        return URL(
            fileURLWithPath: String(cString: directory),
            isDirectory: true
        )
    }
}
