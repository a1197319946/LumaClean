import SwiftUI

@main
struct LumaCleanApp: App {
    @StateObject private var settings: SettingsStore
    @StateObject private var scanModel: ScanViewModel
    @StateObject private var spaceMap = SpaceMapViewModel()
    @StateObject private var purchases = PurchaseManager()

    init() {
        let settings = SettingsStore(languageOverride: Self.testLanguageOverride)
        _settings = StateObject(wrappedValue: settings)
        _scanModel = StateObject(wrappedValue: ScanViewModel(settings: settings))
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

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(scanModel)
                .environmentObject(spaceMap)
                .environmentObject(purchases)
                .environmentObject(settings)
                .environment(\.locale, settings.language.locale)
                .preferredColorScheme(settings.preferredColorScheme)
                .frame(minWidth: 900, minHeight: 480)
        }
        .defaultSize(width: 1_280, height: 860)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(after: .newItem) {
                Button(AppText.text(.selectFolder)) { scanModel.chooseFolder() }
                    .keyboardShortcut("o", modifiers: [.command])
                Button(AppText.text(.scanAgain)) { scanModel.startScan() }
                    .keyboardShortcut("r", modifiers: [.command])
                    .disabled(scanModel.rootURL == nil)
            }
            CommandMenu(AppText.text(.store)) {
                Button(AppText.text(.restorePurchases)) { Task { await purchases.restore() } }
            }
        }
    }
}
