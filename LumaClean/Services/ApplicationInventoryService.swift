import CoreServices
import Foundation

enum ApplicationInventoryService {
    static func scan(items: [ScanItem]) async -> [InstalledApplication] {
        await Task.detached(priority: .utility) {
            items.compactMap { item in
                makeApplication(
                    url: item.url,
                    size: item.size,
                    modifiedAt: item.modifiedAt
                )
            }
            .sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name)
                    == .orderedAscending
            }
        }.value
    }

    static func scan(urls: [URL]) async -> [InstalledApplication] {
        await Task.detached(priority: .utility) {
            urls.compactMap { url in
                makeApplication(
                    url: url,
                    size: allocatedSize(at: url),
                    modifiedAt: (
                        try? url.resourceValues(
                            forKeys: [.contentModificationDateKey]
                        )
                    )?.contentModificationDate
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value
    }

    private static func makeApplication(
        url: URL,
        size: Int64,
        modifiedAt: Date?
    ) -> InstalledApplication? {
        guard url.pathExtension.lowercased() == "app" else { return nil }
        let bundle = Bundle(url: url)
        let version = bundle?.object(
            forInfoDictionaryKey: "CFBundleShortVersionString"
        ) as? String
            ?? bundle?.object(forInfoDictionaryKey: "CFBundleVersion") as? String
            ?? AppText.text(.unknown)
        let build = bundle?.object(
            forInfoDictionaryKey: "CFBundleVersion"
        ) as? String
        let hasReceipt = FileManager.default.fileExists(
            atPath: url.lumaAppending(path: "Contents/_MASReceipt/receipt").path
        )
        let hasUpdateFeed = (
            bundle?.object(forInfoDictionaryKey: "SUFeedURL") as? String
        )?.isEmpty == false
        let source: InstalledApplicationSource = hasReceipt
            ? .appStore
            : (hasUpdateFeed ? .selfUpdating : .manual)
        return InstalledApplication(
            url: url,
            name: bundle?.object(
                forInfoDictionaryKey: "CFBundleDisplayName"
            ) as? String
                ?? bundle?.object(
                    forInfoDictionaryKey: "CFBundleName"
                ) as? String
                ?? url.deletingPathExtension().lastPathComponent,
            bundleIdentifier: bundle?.bundleIdentifier,
            version: version,
            build: build,
            source: source,
            size: max(0, size),
            lastUsedAt: lastUsedDate(at: url),
            modifiedAt: modifiedAt
        )
    }

    private static func lastUsedDate(at url: URL) -> Date? {
        guard let item = MDItemCreate(
            kCFAllocatorDefault,
            url.path as CFString
        ) else {
            return nil
        }
        return MDItemCopyAttribute(
            item,
            kMDItemLastUsedDate
        ) as? Date
    }

    private static func allocatedSize(at root: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in enumerator {
            if Task.isCancelled { break }
            let values = try? url.resourceValues(forKeys: [
                .isRegularFileKey,
                .fileAllocatedSizeKey,
                .totalFileAllocatedSizeKey
            ])
            guard values?.isRegularFile == true else { continue }
            total += Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        }
        return total
    }
}
