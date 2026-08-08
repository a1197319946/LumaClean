import SwiftUI

@main
struct LumaCleanApp: App {
    @StateObject private var settings: SettingsStore
    @StateObject private var scanModel: ScanViewModel
    @StateObject private var spaceMap = SpaceMapViewModel()
    @StateObject private var purchases = PurchaseManager()
    @StateObject private var menuBarController: MenuBarCompanionController

    init() {
        let defaults = Self.runtimeDefaults
        let settings = SettingsStore(
            defaults: defaults,
            languageOverride: Self.testLanguageOverride
        )
        #if DEBUG
        if Self.isTestingEnvironment {
            settings.setMenuBarCompanionVisible(false)
        }
        #endif
        _settings = StateObject(wrappedValue: settings)
        _scanModel = StateObject(wrappedValue: ScanViewModel(
            history: HistoryStore(defaults: defaults),
            settings: settings
        ))
        _menuBarController = StateObject(
            wrappedValue: MenuBarCompanionController(settings: settings)
        )
    }

    private static var runtimeDefaults: UserDefaults {
        #if DEBUG
        guard isTestingEnvironment else { return .standard }
        let suiteName = "app.lumaclean.mac.ui-tests"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
        #else
        return .standard
        #endif
    }

    private static var testLanguageOverride: AppLanguage? {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "--ui-test-language"),
              arguments.indices.contains(index + 1) else {
            return nil
        }
        return AppLanguage(rawValue: arguments[index + 1])
        #else
        return nil
        #endif
    }

    private static var isTestingEnvironment: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
        #else
        return false
        #endif
    }

    @SceneBuilder
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(scanModel)
                .environmentObject(spaceMap)
                .environmentObject(purchases)
                .environmentObject(settings)
                .environment(\.locale, settings.language.locale)
                .preferredColorScheme(settings.preferredColorScheme)
                .frame(
                    minWidth: 900,
                    idealWidth: 1_280,
                    minHeight: 480,
                    idealHeight: 860
                )
                .onAppear {
                    menuBarController.activate()
                }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(after: .newItem) {
                Button(AppText.text(.scanAgain)) { scanModel.startScan() }
                    .keyboardShortcut("r", modifiers: [.command])
            }
            CommandMenu(AppText.text(.store)) {
                Button(AppText.text(.restorePurchases)) { Task { await purchases.restore() } }
            }
        }

    }
}
