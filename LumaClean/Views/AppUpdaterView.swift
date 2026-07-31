import SwiftUI

struct AppUpdaterView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var apps: [AppUpdateInfo] = []
    @State private var isScanning = false
    @State private var scanDuration: TimeInterval?

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            if isScanning || scanModel.isScanning(module: .updater) {
                UnifiedModuleScanningView(
                    module: .updater,
                    progressStatus: scanModel.scanProgressStatus,
                    fractionCompleted: scanModel.scanProgress,
                    onCancel: { scanModel.cancelScan() }
                )
            } else if !scanModel.hasSystemScanAccess {
                permissionState
            } else if apps.isEmpty {
                UnifiedNotScannedView(
                    title: AppText.text(.softwareUpdate),
                    description: AppText.text(.scanForOutdatedApplications),
                    icon: "arrow.triangle.2.circlepath",
                    accentColor: LumaStyle.cobalt,
                    onStartScan: { Task { await scanApps() } }
                )
            } else {
                appList
            }
        }
        .accessibilityIdentifier("appUpdater")
        .task {
            apps = await AppUpdaterService.shared.cachedResults()
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(AppText.text(.softwareUpdate))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(AppText.text(.scanForOutdatedApplications))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 28)
    }

    private var permissionState: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.badge.clock")
                .font(.system(size: 48))
                .foregroundStyle(LumaStyle.cobalt)
            Text(AppText.text(.systemScanAccess))
                .font(.title2.weight(.bold))
            Text(AppText.text(.systemScanAccessRequired))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 500)
            Button {
                scanModel.grantSystemAccessWithoutScanning()
            } label: {
                Text(AppText.text(.grantAccess))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.borderedProminent)
            .tint(LumaStyle.cobalt)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }

    private var scanningState: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
            Text(AppText.text(.scanForOutdatedApplications))
                .font(.headline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "app.badge")
                .font(.system(size: 48))
                .foregroundStyle(LumaStyle.cobalt)
            Text(AppText.text(.noSoftwareUpdateCacheRunACheckWhenYouAreReady))
                .font(.headline)
                .multilineTextAlignment(.center)
        }
        .frame(maxHeight: .infinity)
        .padding(32)
    }

    private var sortedApps: [AppUpdateInfo] {
        apps.sorted { app1, app2 in
            let available1 = app1.updateStatus == .updateAvailable ? 0 : 1
            let available2 = app2.updateStatus == .updateAvailable ? 0 : 1
            if available1 != available2 {
                return available1 < available2
            }
            return app1.appName < app2.appName
        }
    }

    private var appList: some View {
        List(sortedApps) { app in
            HStack(spacing: 16) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.appURL.path))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 36, height: 36)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(app.appName)
                        .font(.headline)
                    Text(AppText.format(
                        .versionValueValue,
                        app.currentVersion ?? AppText.text(.unknown),
                        app.size.formattedBytes
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 12) {
                    switch app.updateStatus {
                    case .updateAvailable:
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(AppText.format(
                                .versionValue,
                                app.latestVersion ?? AppText.text(.unknown)
                            ))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(LumaStyle.cobalt)
                            Text(AppText.text(.newVersionAvailable))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Button {
                            performAppUpdate(for: app)
                        } label: {
                            Text(AppText.text(.update))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(LumaStyle.cobalt)
                        .controlSize(.small)

                    case .upToDate:
                        Text(AppText.text(.upToDate))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(LumaStyle.jade)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(LumaStyle.jade.opacity(0.12), in: Capsule())

                    case .unavailable:
                        Text(AppText.text(.updateInformationUnavailable))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .help(AppText.text(.macAppStoreUpdateInformationIsUnavailableForThisApplication))
                    }
                }
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .listStyle(.inset)
    }

    private func scanApps() async {
        let roots = scanModel.applicationScanRoots
        guard scanModel.hasSystemScanAccess, !roots.isEmpty else {
            scanModel.grantSystemAccessWithoutScanning()
            return
        }
        isScanning = true
        let startedAt = Date()
        let scopedRoots = scanModel.authorizedRoots.filter {
            $0.startAccessingSecurityScopedResource()
        }
        let results = await AppUpdaterService.shared.scanInstalledApps(within: roots)
        for root in scopedRoots {
            root.stopAccessingSecurityScopedResource()
        }
        await MainActor.run {
            self.apps = results
            self.scanDuration = Date().timeIntervalSince(startedAt)
            self.isScanning = false
        }
    }

    private func performAppUpdate(for app: AppUpdateInfo) {
        if let storeURL = app.appStoreURL {
            NSWorkspace.shared.open(storeURL)
        } else if let macAppStoreUpdates = URL(string: "macappstore://showUpdatesPage") {
            NSWorkspace.shared.open(macAppStoreUpdates)
        } else {
            NSWorkspace.shared.open(app.appURL)
        }
    }
}
