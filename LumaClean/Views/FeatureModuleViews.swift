import AppKit
import SwiftUI

struct ApplicationManagementView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var mode = 0
    @State private var inventory: [InstalledApplication] = []
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(AppText.text(.applications))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Text(AppText.text(.installedAppsAndAssociatedLeftovers))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 12) {
                        if let duration = scanModel.moduleScanDurations[
                            .applications
                        ], scanModel.phase != .scanning {
                            Text(AppText.format(
                                .scanCompletedInValueSeconds,
                                duration
                            ))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        }
                        Button {
                            scanModel.startModuleScan(.applications)
                        } label: {
                            Text(AppText.text(
                                applicationItems.isEmpty ? .startScan : .scanAgain
                            ))
                            .foregroundStyle(.white)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(LumaStyle.cobalt)
                        .disabled(
                            !scanModel.hasSystemScanAccess
                                || scanModel.phase == .scanning
                                || scanModel.phase == .cleaning
                        )
                    }
                }

                Picker("", selection: $mode) {
                    Text(AppText.text(.inventory)).tag(0)
                    Text(AppText.text(.unusedApplications)).tag(1)
                    Text(AppText.text(.appLeftovers)).tag(3)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 380, alignment: .leading)
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 22)
            Divider()

            if mode == 0 {
                ItemListView(
                    title: AppText.text(.inventory),
                    categories: [.applicationBundles],
                    descriptionOverride: AppText.text(
                        .installedAppBundlesAndTheirStorageFootprint
                    ),
                    hideHeader: true
                )
            } else if mode == 1 {
                ItemListView(
                    title: AppText.text(.unusedApplications),
                    categories: [.applicationBundles],
                    itemFilter: { item in
                        unusedApplicationPaths.contains(
                            item.url.standardizedFileURL.path
                        )
                    },
                    descriptionOverride: AppText.text(
                        .applicationsNotOpenedForAtLeastSixMonths
                    ),
                    hideHeader: true
                )
            } else {
                ItemListView(
                    title: AppText.text(.appLeftovers),
                    categories: [.appLeftovers],
                    hideHeader: true
                )
            }
        }
        .task(id: applicationItems.map(\.id)) {
            isLoading = true
            inventory = await ApplicationInventoryService.scan(
                items: applicationItems
            )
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
        } else if scanModel.phase == .scanning {
            VStack(spacing: 14) {
                ProgressView(value: scanModel.scanProgress)
                    .frame(width: 320)
                Text(AppText.text(.readingApplicationsAndUpdateSources))
                    .foregroundStyle(.secondary)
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
                        if let lastUsedAt = application.lastUsedAt {
                            HStack(spacing: 4) {
                                Text(AppText.text(.lastUsed))
                                Text(
                                    lastUsedAt,
                                    format: .dateTime.year().month().day()
                                )
                            }
                            .font(.caption2)
                            .foregroundStyle(
                                application.isUnused
                                    ? LumaStyle.amber
                                    : Color.secondary
                            )
                        }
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

    private var applicationItems: [ScanItem] {
        scanModel.items
            .filter { $0.category == .applicationBundles }
    }

    private var unusedApplicationPaths: Set<String> {
        Set(
            inventory
                .filter(\.isUnused)
                .map { $0.url.standardizedFileURL.path }
        )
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
