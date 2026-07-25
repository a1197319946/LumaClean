import AppKit
import SwiftUI

struct StartupManagerView: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: "info.circle")
                    .foregroundStyle(LumaStyle.cobalt)
                Text(AppText.text(.userLaunchagentsCanBeReviewedHereModernLoginItemsAndProtectedBackgroundServicesRemainManagedByMa))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(AppText.text(.openLoginItemSettings)) {
                    SystemSettingsNavigator.openLoginItems()
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 14)
            .background(Color.lumaSecondarySurface.opacity(0.6))
            Divider()
            ItemListView(
                title: AppText.text(.startupManager),
                categories: [.loginItems, .backgroundItems]
            )
        }
        .accessibilityIdentifier("startupManager")
    }
}

struct ApplicationManagementView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var mode = 0
    @State private var inventory: [InstalledApplication] = []
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(AppText.text(.applications))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Text(AppText.text(.reviewInstalledAppsUpdateSourcesAndAssociatedFilesBeforeRemovingAnything))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker(AppText.text(.applicationView), selection: $mode) {
                        Text(AppText.text(.inventory)).tag(0)
                        Text(AppText.text(.removalReview)).tag(1)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 260)
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 28)
            Divider()

            if mode == 0 {
                inventoryContent
            } else {
                ItemListView(
                    title: AppText.text(.applicationRemoval),
                    categories: [.applicationBundles, .appLeftovers]
                )
            }
        }
        .task(id: applicationURLs) {
            isLoading = true
            inventory = await ApplicationInventoryService.scan(urls: applicationURLs)
            isLoading = false
        }
        .accessibilityIdentifier("applications")
    }

    @ViewBuilder
    private var inventoryContent: some View {
        if isLoading {
            VStack(spacing: 14) {
                ProgressView()
                Text(AppText.text(.readingApplicationDetails)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if inventory.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "app.dashed")
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
                Text(AppText.text(.noApplicationsInThisScan))
                    .font(.title3.weight(.semibold))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 60)
        } else {
            List(inventory) { application in
                HStack(spacing: 14) {
                    AppIcon(url: application.url)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(application.name).font(.headline)
                        Text(versionText(application))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Label(application.source.title, systemImage: application.source.symbol)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(application.size.formattedBytes)
                        .font(.system(.body, design: .monospaced).weight(.semibold))
                        .frame(width: 90, alignment: .trailing)
                    Button(AppText.text(.reveal)) {
                        NSWorkspace.shared.activateFileViewerSelecting([application.url])
                    }
                }
                .padding(.vertical, 7)
            }
            .listStyle(.inset)
        }
    }

    private var applicationURLs: [URL] {
        scanModel.items
            .filter { $0.category == .applicationBundles }
            .map(\.url)
    }

    private func versionText(_ application: InstalledApplication) -> String {
        if let build = application.build, build != application.version, !build.isEmpty {
            return AppText.format(.versionValueValue, application.version, build)
        }
        return AppText.format(.versionValue, application.version)
    }
}

private struct AppIcon: View {
    let url: URL

    var body: some View {
        Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: 38, height: 38)
    }
}

enum SystemSettingsNavigator {
    static func openLoginItems() {
        open("x-apple.systempreferences:com.apple.LoginItems-Settings.extension")
    }

    static func openPrivacy() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")
    }

    private static func open(_ value: String) {
        guard let url = URL(string: value) else { return }
        NSWorkspace.shared.open(url)
    }
}
