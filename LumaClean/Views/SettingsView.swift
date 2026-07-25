import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var purchases: PurchaseManager
    @EnvironmentObject private var settings: SettingsStore
    @State private var legalDocument: LegalDocument?

    var body: some View {
        Form {
            Section(AppText.text(.language)) {
                Picker(AppText.text(.appLanguage), selection: $settings.language) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.title).tag(language)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("languagePicker")
                Text(AppText.text(.chooseTheDisplayLanguageSystemFollowsThePrimaryMacOsLanguage))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(AppText.text(.smartScanFeatureModulesAndSystemMessagesUpdateTogether))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(AppText.text(.appearance)) {
                Picker(AppText.text(.theme), selection: $settings.appearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.title).tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("appearancePicker")
                Text(AppText.text(.followTheSystemOrKeepLumacleanInLightOrDarkMode))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(AppText.text(.folderAccess)) {
                LabeledContent(AppText.text(.selectedFolder), value: scanModel.rootURL?.path(percentEncoded: false) ?? AppText.text(.none))
                Button(AppText.text(.openFullDiskAccessSettings)) {
                    SystemSettingsNavigator.openPrivacy()
                }
                Text(AppText.text(.accessIsGrantedByMacOsAndStoredAsASecurityScopedBookmarkOnThisMac))
                    .font(.caption).foregroundStyle(.secondary)
                if !settings.protectedPaths.isEmpty {
                    HStack {
                        Text(AppText.format(.valueManuallyProtectedItems, settings.protectedPaths.count))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(AppText.text(.clearProtectedList), role: .destructive) { scanModel.clearProtectedItems() }
                    }
                }
            }

            Section(AppText.text(.lumacleanPro)) {
                LabeledContent(AppText.text(.status), value: purchases.isPro ? AppText.text(.active) : AppText.text(.free))
                HStack {
                    Button(AppText.text(.restorePurchases)) { Task { await purchases.restore() } }
                    Link(AppText.text(.manageSubscription), destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                }
                if let error = purchases.lastError {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }

            Section(AppText.text(.privacySupport)) {
                legalButton(.privacy)
                legalButton(.terms)
                legalButton(.support)
                Text(AppText.format(.versionValueNoAnalyticsNoTracking, appVersion))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle(AppText.text(.settings))
        .sheet(item: $legalDocument) { document in
            LegalDocumentView(document: document)
                .frame(width: 720, height: 640)
        }
        .accessibilityIdentifier("settings")
    }

    private func legalButton(_ document: LegalDocument) -> some View {
        Button(document.title) { legalDocument = document }
            .buttonStyle(.link)
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}
