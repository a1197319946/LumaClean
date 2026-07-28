import AppKit
import SwiftUI

@MainActor
final class SettingsStore: ObservableObject {
    @Published var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: languageKey)
            AppText.setLanguage(language)
        }
    }
    @Published var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: appearanceKey) }
    }
    @Published var protectedPaths: Set<String> {
        didSet { defaults.set(Array(protectedPaths), forKey: protectedPathsKey) }
    }
    @Published var showMenuBarCompanion: Bool {
        didSet { defaults.set(showMenuBarCompanion, forKey: menuBarCompanionKey) }
    }
    @Published var showCpuInMenuBar: Bool {
        didSet { defaults.set(showCpuInMenuBar, forKey: "showCpuInMenuBar") }
    }
    @Published var showRamInMenuBar: Bool {
        didSet { defaults.set(showRamInMenuBar, forKey: "showRamInMenuBar") }
    }
    @Published var showDiskInMenuBar: Bool {
        didSet { defaults.set(showDiskInMenuBar, forKey: "showDiskInMenuBar") }
    }
    @Published var showNetInMenuBar: Bool {
        didSet { defaults.set(showNetInMenuBar, forKey: "showNetInMenuBar") }
    }

    private let defaults: UserDefaults
    private let languageKey = "appLanguage"
    private let appearanceKey = "appearance"
    private let protectedPathsKey = "protectedPaths"
    private let menuBarCompanionKey = "showMenuBarCompanion"

    init(
        defaults: UserDefaults = .standard,
        languageOverride: AppLanguage? = nil
    ) {
        self.defaults = defaults
        self.language = languageOverride
            ?? AppLanguage(rawValue: defaults.string(forKey: languageKey) ?? "")
            ?? .system
        self.appearance = AppAppearance(rawValue: defaults.string(forKey: appearanceKey) ?? "") ?? .system
        self.protectedPaths = Set(defaults.stringArray(forKey: protectedPathsKey) ?? [])
        self.showMenuBarCompanion = defaults.object(forKey: menuBarCompanionKey) as? Bool ?? true
        self.showCpuInMenuBar = defaults.object(forKey: "showCpuInMenuBar") as? Bool ?? true
        self.showRamInMenuBar = defaults.object(forKey: "showRamInMenuBar") as? Bool ?? true
        self.showDiskInMenuBar = defaults.object(forKey: "showDiskInMenuBar") as? Bool ?? true
        self.showNetInMenuBar = defaults.object(forKey: "showNetInMenuBar") as? Bool ?? true
        AppText.setLanguage(language)
    }

    var preferredColorScheme: ColorScheme? {
        switch appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    func setMenuBarCompanionVisible(_ isVisible: Bool) {
        guard showMenuBarCompanion != isVisible else { return }
        showMenuBarCompanion = isVisible
    }

    func isProtected(_ url: URL) -> Bool {
        protectedPaths.contains(url.standardizedFileURL.path)
    }

    func toggleProtection(for url: URL) {
        let path = url.standardizedFileURL.path
        if protectedPaths.contains(path) { protectedPaths.remove(path) } else { protectedPaths.insert(path) }
    }

    func clearProtectedPaths() {
        protectedPaths.removeAll()
    }
}
