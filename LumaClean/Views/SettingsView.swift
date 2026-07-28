import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var purchases: PurchaseManager
    @EnvironmentObject private var settings: SettingsStore
    @State private var legalDocument: LegalDocument?

    var body: some View {
        Form {
            Section {
                proBanner
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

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

            Section(AppText.text(.menuBarCompanion)) {
                Toggle(AppText.text(.showMenuBarCompanionInTopMenuBar), isOn: $settings.showMenuBarCompanion)
                    .accessibilityIdentifier("menuBarCompanionToggle")
                if settings.showMenuBarCompanion {
                    Toggle(AppText.text(.showCpuInMenuBar), isOn: $settings.showCpuInMenuBar)
                    Toggle(AppText.text(.showRamInMenuBar), isOn: $settings.showRamInMenuBar)
                    Toggle(AppText.text(.showDiskInMenuBar), isOn: $settings.showDiskInMenuBar)
                    Toggle(AppText.text(.showNetInMenuBar), isOn: $settings.showNetInMenuBar)
                }
                Text(AppText.text(.realTimeMonitoringOfCpuMemoryDiskBatteryAndNetworkSpeed))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(AppText.text(.systemScanAccess)) {
                permissionRow(
                    title: AppText.text(.homeFolder),
                    isGranted: scanModel.systemAuthorization.homeURL != nil
                )
                permissionRow(
                    title: AppText.text(.applicationsFolder),
                    isGranted: scanModel.systemAuthorization.applicationsURL != nil
                )
                Text(AppText.text(.systemScanAccessDescription))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    if !scanModel.hasSystemScanAccess {
                        Button(AppText.text(.grantAccess)) {
                            scanModel.grantSystemAccessWithoutScanning()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    Spacer()
                    if !scanModel.authorizedRoots.isEmpty {
                        Button(AppText.text(.forgetSystemAccess), role: .destructive) {
                            scanModel.forgetSystemAccess()
                        }
                    }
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

    private var proBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: purchases.isPro ? "checkmark.seal.fill" : "crown.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(purchases.isPro ? LumaStyle.jade : LumaStyle.cobalt)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(AppText.text(.lumacleanPro))
                            .font(.headline.weight(.bold))
                        Spacer()
                        Text(purchases.isPro ? AppText.text(.active) : AppText.text(.free))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(purchases.isPro ? LumaStyle.jade.opacity(0.15) : Color.secondary.opacity(0.15), in: Capsule())
                            .foregroundStyle(purchases.isPro ? LumaStyle.jade : .secondary)
                    }
                    Text(purchases.isPro
                         ? AppText.text(.lumacleanProIsActive)
                         : AppText.text(.unlimitedCleanupSmartDuplicateSelectionAppReviewProtectedItemsAndFutureCategoryUpdates))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            HStack {
                if !purchases.isPro {
                    Button {
                        scanModel.showUpgrade = true
                    } label: {
                        Label(AppText.text(.upgradeToPro), systemImage: "sparkles")
                            .font(.headline)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(LumaStyle.cobalt)
                }
                Spacer()
                Button(AppText.text(.restorePurchases)) { Task { await purchases.restore() } }
                    .buttonStyle(.link)
                Link(AppText.text(.manageSubscription), destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    .font(.caption)
            }
            if let error = purchases.lastError {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(18)
        .background(LumaStyle.cobalt.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous)
                .stroke(LumaStyle.cobalt.opacity(0.3), lineWidth: 1)
        )
    }

    private func legalButton(_ document: LegalDocument) -> some View {
        Button(document.title) { legalDocument = document }
            .buttonStyle(.link)
    }

    private func permissionRow(title: String, isGranted: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: isGranted ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(isGranted ? LumaStyle.jade : Color.secondary)
            Text(title)
            Spacer()
            Text(AppText.text(isGranted ? .accessGranted : .accessRequired))
                .font(.caption.weight(.semibold))
                .foregroundStyle(isGranted ? LumaStyle.jade : Color.secondary)
        }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}
