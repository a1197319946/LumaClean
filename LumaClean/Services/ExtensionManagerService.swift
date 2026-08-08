import Foundation

enum ExtensionCategory: String, CaseIterable, Identifiable, Sendable {
    case quickLook
    case preferencePane
    case internetPlugin
    case inputMethod
    case browserExtension
    case appExtension
    case audioPlugin

    var id: String { rawValue }

    var titleKey: AppTextKey {
        switch self {
        case .quickLook: return .quickLookPlugins
        case .preferencePane: return .preferencePanes
        case .internetPlugin: return .internetPlugins
        case .inputMethod: return .inputMethods
        case .browserExtension: return .browserExtensions
        case .appExtension: return .appExtensions
        case .audioPlugin: return .audioPlugins
        }
    }
}

struct ExtensionItem: Identifiable, Sendable, Hashable {
    let id: String
    let url: URL
    let name: String
    let category: ExtensionCategory
    let size: Int64
    let modifiedAt: Date?

    var allowsTrashRemoval: Bool {
        category != .appExtension
    }
}

actor ExtensionManagerService {
    static let shared = ExtensionManagerService()

    private struct Candidate: Sendable {
        let url: URL
        let name: String
        let category: ExtensionCategory
        let modifiedAt: Date?
    }

    private let fileManager: FileManager
    private let homeDirectory: URL
    private let maxConcurrentOperations: Int

    init(
        fileManager: FileManager = .default,
        homeDirectory: URL? = nil,
        maxConcurrentOperations: Int = 4
    ) {
        self.fileManager = fileManager
        self.homeDirectory = homeDirectory ?? SystemPathResolver.currentUserHomeDirectory
        self.maxConcurrentOperations = max(1, maxConcurrentOperations)
    }

    func scanExtensions(within authorizedRoot: URL) async -> [ExtensionItem] {
        await scanExtensions(within: [authorizedRoot])
    }

    func scanExtensions(within authorizedRoots: [URL]) async -> [ExtensionItem] {
        let readableRoots = authorizedRoots.filter {
            fileManager.isReadableFile(atPath: $0.path)
        }
        var candidates: [Candidate] = []
        for root in readableRoots {
            candidates.append(contentsOf: scanKnownLocations(within: root))
            candidates.append(contentsOf: scanBrowserExtensions(within: root))
            candidates.append(contentsOf: scanApplicationExtensions(within: root))
        }

        var seen = Set<String>()
        candidates = candidates.filter {
            seen.insert($0.url.standardizedFileURL.path).inserted
        }

        let operationLimit = min(maxConcurrentOperations, candidates.count)
        var nextIndex = 0
        var items: [ExtensionItem] = []
        await withTaskGroup(of: ExtensionItem.self) { group in
            while nextIndex < operationLimit {
                let candidate = candidates[nextIndex]
                group.addTask(priority: .utility) {
                    Self.makeItem(from: candidate)
                }
                nextIndex += 1
            }
            while let item = await group.next() {
                items.append(item)
                if nextIndex < candidates.count {
                    let candidate = candidates[nextIndex]
                    group.addTask(priority: .utility) {
                        Self.makeItem(from: candidate)
                    }
                    nextIndex += 1
                }
            }
        }
        return items.sorted {
            if $0.category != $1.category { return $0.category.rawValue < $1.category.rawValue }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    private func scanKnownLocations(within root: URL) -> [Candidate] {
        let locations: [(ExtensionCategory, URL)] = [
            (.quickLook, URL(fileURLWithPath: "/Library/QuickLook", isDirectory: true)),
            (.quickLook, homeDirectory.lumaAppending(path: "Library/QuickLook", directoryHint: .isDirectory)),
            (.preferencePane, URL(fileURLWithPath: "/Library/PreferencePanes", isDirectory: true)),
            (.preferencePane, homeDirectory.lumaAppending(path: "Library/PreferencePanes", directoryHint: .isDirectory)),
            (.internetPlugin, URL(fileURLWithPath: "/Library/Internet Plug-Ins", isDirectory: true)),
            (.internetPlugin, homeDirectory.lumaAppending(path: "Library/Internet Plug-Ins", directoryHint: .isDirectory)),
            (.inputMethod, URL(fileURLWithPath: "/Library/Input Methods", isDirectory: true)),
            (.inputMethod, homeDirectory.lumaAppending(path: "Library/Input Methods", directoryHint: .isDirectory)),
            (.audioPlugin, URL(fileURLWithPath: "/Library/Audio/Plug-Ins/Components", isDirectory: true)),
            (.audioPlugin, homeDirectory.lumaAppending(path: "Library/Audio/Plug-Ins/Components", directoryHint: .isDirectory)),
            (.audioPlugin, URL(fileURLWithPath: "/Library/Audio/Plug-Ins/VST", isDirectory: true)),
            (.audioPlugin, homeDirectory.lumaAppending(path: "Library/Audio/Plug-Ins/VST", directoryHint: .isDirectory)),
            (.appExtension, homeDirectory.lumaAppending(path: "Library/Services", directoryHint: .isDirectory)),
            (.appExtension, URL(fileURLWithPath: "/Library/Services", isDirectory: true)),
            (.appExtension, URL(fileURLWithPath: "/Library/SystemExtensions", isDirectory: true))
        ]

        var candidates: [Candidate] = []
        for (category, knownLocation) in locations {
            let scanLocation: URL
            if CleanupPathPolicy.isSameOrDescendant(knownLocation, of: root) {
                scanLocation = knownLocation
            } else if CleanupPathPolicy.isSameOrDescendant(root, of: knownLocation) {
                scanLocation = root
            } else {
                continue
            }
            guard fileManager.fileExists(atPath: scanLocation.path),
                  let contents = try? fileManager.contentsOfDirectory(
                    at: scanLocation,
                    includingPropertiesForKeys: [.contentModificationDateKey, .isSymbolicLinkKey],
                    options: [.skipsHiddenFiles]
                  ) else {
                continue
            }
            for itemURL in contents {
                let values = try? itemURL.resourceValues(
                    forKeys: [.contentModificationDateKey, .isSymbolicLinkKey]
                )
                guard values?.isSymbolicLink != true else { continue }
                candidates.append(Candidate(
                    url: itemURL,
                    name: itemURL.deletingPathExtension().lastPathComponent,
                    category: category,
                    modifiedAt: values?.contentModificationDate
                ))
            }
        }
        return candidates
    }

    private func scanApplicationExtensions(within root: URL) -> [Candidate] {
        let scanRoot: URL
        if root.pathExtension.lowercased() == "app"
            || root.lastPathComponent.lowercased() == "applications" {
            scanRoot = root
        } else if CleanupPathPolicy.isSameOrDescendant(
            homeDirectory,
            of: root
        ) {
            scanRoot = homeDirectory.lumaAppending(
                path: "Applications",
                directoryHint: .isDirectory
            )
        } else {
            return []
        }
        guard fileManager.isReadableFile(atPath: scanRoot.path) else {
            return []
        }
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isSymbolicLinkKey,
            .contentModificationDateKey
        ]
        guard let enumerator = fileManager.enumerator(
            at: scanRoot,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles],
            errorHandler: { _, _ in true }
        ) else {
            return []
        }

        var candidates: [Candidate] = []
        for case let url as URL in enumerator {
            if Task.isCancelled { break }
            let values = try? url.resourceValues(forKeys: keys)
            guard values?.isSymbolicLink != true else {
                enumerator.skipDescendants()
                continue
            }
            guard values?.isDirectory == true,
                  url.pathExtension.lowercased() == "app" else {
                continue
            }
            enumerator.skipDescendants()

            let pluginsURL = url.lumaAppending(path: "Contents/PlugIns", directoryHint: .isDirectory)
            guard let plugins = try? fileManager.contentsOfDirectory(
                at: pluginsURL,
                includingPropertiesForKeys: [.contentModificationDateKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }
            let appName = url.deletingPathExtension().lastPathComponent
            for plugin in plugins {
                let pluginValues = try? plugin.resourceValues(
                    forKeys: [.contentModificationDateKey, .isSymbolicLinkKey]
                )
                guard pluginValues?.isSymbolicLink != true else { continue }
                let extensionName = plugin.deletingPathExtension().lastPathComponent
                candidates.append(Candidate(
                    url: plugin,
                    name: "\(appName) — \(extensionName)",
                    category: .appExtension,
                    modifiedAt: pluginValues?.contentModificationDate
                ))
            }
        }
        return candidates
    }

    private func scanBrowserExtensions(within root: URL) -> [Candidate] {
        guard CleanupPathPolicy.isSameOrDescendant(
            homeDirectory,
            of: root
        ) else {
            return []
        }
        let browserRoots = [
            (
                "Google Chrome",
                homeDirectory.lumaAppending(
                    path: "Library/Application Support/Google/Chrome",
                    directoryHint: .isDirectory
                )
            ),
            (
                "Microsoft Edge",
                homeDirectory.lumaAppending(
                    path: "Library/Application Support/Microsoft Edge",
                    directoryHint: .isDirectory
                )
            )
        ]
        var candidates: [Candidate] = []
        for (browserName, browserRoot) in browserRoots {
            guard let profiles = try? fileManager.contentsOfDirectory(
                at: browserRoot,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }
            for profile in profiles {
                let extensionsRoot = profile.lumaAppending(
                    path: "Extensions",
                    directoryHint: .isDirectory
                )
                guard let extensions = try? fileManager.contentsOfDirectory(
                    at: extensionsRoot,
                    includingPropertiesForKeys: [
                        .isDirectoryKey,
                        .contentModificationDateKey,
                        .isSymbolicLinkKey
                    ],
                    options: [.skipsHiddenFiles]
                ) else {
                    continue
                }
                for extensionRoot in extensions {
                    let values = try? extensionRoot.resourceValues(forKeys: [
                        .isDirectoryKey,
                        .contentModificationDateKey,
                        .isSymbolicLinkKey
                    ])
                    guard values?.isDirectory == true,
                          values?.isSymbolicLink != true else {
                        continue
                    }
                    let name = Self.browserExtensionName(
                        at: extensionRoot
                    )
                    candidates.append(Candidate(
                        url: extensionRoot,
                        name: "\(browserName) — \(name)",
                        category: .browserExtension,
                        modifiedAt: values?.contentModificationDate
                    ))
                }
            }
        }
        return candidates
    }

    private nonisolated static func browserExtensionName(
        at root: URL
    ) -> String {
        let versions = (try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        let versionRoot = versions.sorted {
            $0.lastPathComponent.localizedStandardCompare(
                $1.lastPathComponent
            ) == .orderedDescending
        }.first ?? root
        let manifestURL = versionRoot.lumaAppending(path: "manifest.json")
        guard let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONSerialization.jsonObject(
                with: data
              ) as? [String: Any],
              let rawName = manifest["name"] as? String else {
            return root.lastPathComponent
        }
        guard rawName.hasPrefix("__MSG_"),
              rawName.hasSuffix("__"),
              let locale = manifest["default_locale"] as? String else {
            return rawName
        }
        let key = String(rawName.dropFirst(6).dropLast(2))
        let messagesURL = versionRoot.lumaAppending(
            path: "_locales/\(locale)/messages.json"
        )
        guard let messagesData = try? Data(contentsOf: messagesURL),
              let messages = try? JSONSerialization.jsonObject(
                with: messagesData
              ) as? [String: [String: Any]],
              let message = messages[key]?["message"] as? String,
              !message.isEmpty else {
            return root.lastPathComponent
        }
        return message
    }

    private nonisolated static func makeItem(from candidate: Candidate) -> ExtensionItem {
        ExtensionItem(
            id: candidate.url.standardizedFileURL.path,
            url: candidate.url,
            name: candidate.name,
            category: candidate.category,
            size: allocatedSize(at: candidate.url),
            modifiedAt: candidate.modifiedAt
        )
    }

    private nonisolated static func allocatedSize(at root: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey
        ]
        if let values = try? root.resourceValues(forKeys: keys),
           values.isRegularFile == true {
            return Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
        }
        return FastDirectorySizer.allocatedSize(at: root)
    }
}
