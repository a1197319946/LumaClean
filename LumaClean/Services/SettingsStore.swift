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

    private let defaults: UserDefaults
    private let languageKey = "appLanguage"
    private let appearanceKey = "appearance"
    private let protectedPathsKey = "protectedPaths"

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
        AppText.setLanguage(language)
    }

    var preferredColorScheme: ColorScheme? {
        switch appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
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
