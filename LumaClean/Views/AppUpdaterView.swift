import SwiftUI

struct AppUpdaterView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var apps: [AppUpdateInfo] = []
    @State private var isScanning = false
    @State private var scanDuration: TimeInterval?

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            if !scanModel.hasSystemScanAccess {
                permissionState
            } else if isScanning {
                scanningState
            } else if apps.isEmpty {
                emptyState
            } else {
                appList
            }
        }
        .accessibilityIdentifier("appUpdater")
        .task {
            if scanModel.hasSystemScanAccess {
                await scanApps()
            }
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(AppText.text(.softwareUpdater))
                    .font(.largeTitle.bold())
                Text(AppText.text(.scanForOutdatedApplications))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let scanDuration, !isScanning {
                Text(AppText.format(.scanCompletedInValueSeconds, scanDuration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Button(AppText.text(.checkForUpdates)) {
                Task { await scanApps() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!scanModel.hasSystemScanAccess || isScanning)
        }
        .padding(24)
    }

    private var permissionState: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.badge.clock")
                .font(.system(size: 44))
                .foregroundStyle(LumaStyle.cobalt)
            Text(AppText.text(.systemScanAccessRequired))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(AppText.text(.grantAccess)) {
                scanModel.grantSystemAccessWithoutScanning()
            }
            .buttonStyle(.borderedProminent)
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
            Text(AppText.text(.chooseAFolderContainingApplicationsOrGrantAccessToYourApplicationsFolder))
                .font(.headline)
                .multilineTextAlignment(.center)
        }
        .frame(maxHeight: .infinity)
        .padding(32)
    }

    private var appList: some View {
        List(apps) { app in
            HStack(spacing: 16) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.appURL.path))
                    .resizable()
                    .frame(width: 32, height: 32)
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
                    Button(AppText.text(.update)) {
                        NSWorkspace.shared.open(app.appURL)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                case .upToDate:
                    Text(AppText.text(.upToDate))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(LumaStyle.jade)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(LumaStyle.jade.opacity(0.12))
                        .clipShape(Capsule())
                case .unavailable:
                    Text(AppText.text(.updateInformationUnavailable))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .help(AppText.text(.macAppStoreUpdateInformationIsUnavailableForThisApplication))
                }
            }
            .padding(.vertical, 4)
        }
        .listStyle(.sidebar)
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
}
