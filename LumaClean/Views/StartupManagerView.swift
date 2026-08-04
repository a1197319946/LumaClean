import AppKit
import SwiftUI

enum StartupTab: String, CaseIterable, Identifiable {
    case loginItems
    case backgroundItems

    var id: String { rawValue }

    var title: String {
        switch self {
        case .loginItems: return AppText.text(.loginItems)
        case .backgroundItems: return AppText.text(.backgroundItems)
        }
    }

    var icon: String {
        switch self {
        case .loginItems: return "person.badge.key.fill"
        case .backgroundItems: return "gearshape.2.fill"
        }
    }

    var category: ScanCategory {
        switch self {
        case .loginItems: return .loginItems
        case .backgroundItems: return .backgroundItems
        }
    }

    var description: String {
        switch self {
        case .loginItems: return AppText.text(.loginItemsDescription)
        case .backgroundItems: return AppText.text(.backgroundItemsDescription)
        }
    }
}

struct StartupManagerView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var activeTab: StartupTab = .loginItems
    @State private var showConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            if scanModel.isScanning(module: .startup) {
                UnifiedModuleScanningView(
                    module: .startup,
                    progressStatus: scanModel.scanProgressStatus,
                    fractionCompleted: scanModel.scanProgress,
                    onCancel: { scanModel.cancelScan() }
                )
            } else if scanModel.items(in: .startup).isEmpty && scanModel.moduleScanDurations[.startup] == nil {
                UnifiedNotScannedView(
                    title: AppText.text(.startupManager),
                    description: AppText.text(.loginItemsAndBackgroundAgents),
                    icon: "bolt",
                    accentColor: LumaStyle.amber,
                    onStartScan: { scanModel.startModuleScan(.startup) }
                )
            } else if !scanModel.hasSystemScanAccess {
                emptyPermissionState
            } else {
                mainContent
            }
            if !scanModel.items(in: activeTab.category).isEmpty {
                bottomActionBar
            }
        }
        .background(Color.lumaCanvas)
        .accessibilityIdentifier("startupManager")
    }

    private var headerBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(AppText.text(.startupManager))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(AppText.text(.loginItemsAndBackgroundAgents))
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(AppText.text(.openLoginItemSettings)) {
                SystemSettingsNavigator.openLoginItems()
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 28)
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            // Left Column: Tab Selector (Login Items vs Background Items)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(StartupTab.allCases) { tab in
                    let count = scanModel.items(in: tab.category).count
                    Button {
                        activeTab = tab
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(activeTab == tab ? Color.white : LumaStyle.cobalt)
                                .frame(width: 24)
                            Text(tab.title)
                                .font(.system(size: 14, weight: activeTab == tab ? .bold : .medium))
                                .foregroundStyle(activeTab == tab ? Color.white : Color.primary)
                            Spacer()
                            if count > 0 {
                                Text("\(count)")
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(activeTab == tab ? Color.white.opacity(0.25) : Color.lumaSecondarySurface)
                                    .foregroundStyle(activeTab == tab ? Color.white : Color.secondary)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(activeTab == tab ? LumaStyle.cobalt : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
                Spacer()
            }
            .padding(14)
            .frame(width: 220)
            .background(Color.lumaSecondarySurface.opacity(0.35))

            Divider()

            // Right Column: Items List for Active Tab
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(activeTab.title)
                            .font(.title2.weight(.bold))
                        Spacer()
                        let currentItems = scanModel.items(
                            in: activeTab.category
                        )
                        let allSelected = !currentItems.isEmpty
                            && currentItems.allSatisfy {
                                scanModel.selectedIDs.contains($0.id)
                            }
                        Button(allSelected
                            ? AppText.text(.deselectAll)
                            : AppText.text(.selectAll)
                        ) {
                            for item in currentItems {
                                if allSelected
                                    && scanModel.selectedIDs.contains(
                                        item.id
                                    ) {
                                    scanModel.toggleSelection(item)
                                } else if !allSelected
                                    && !scanModel.selectedIDs.contains(
                                        item.id
                                    ) {
                                    scanModel.toggleSelection(item)
                                }
                            }
                        }
                        .buttonStyle(.link)
                        .disabled(currentItems.isEmpty)
                    }
                    Text(activeTab.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                let tabItems = scanModel.items(in: activeTab.category)
                if tabItems.isEmpty {
                    ContentUnavailableView(
                        AppText.text(.noItemsFound),
                        systemImage: "checkmark.circle",
                        description: Text(AppText.text(.noActionNeeded))
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(tabItems) { item in
                        let isSelected = scanModel.selectedIDs.contains(item.id)
                        HStack(spacing: 14) {
                            Button {
                                scanModel.toggleSelection(item)
                            } label: {
                                Image(systemName: activeTab == .loginItems
                                    ? (isSelected ? "checkmark.circle.fill" : "circle")
                                    : (isSelected ? "checkmark.square.fill" : "square"))
                                    .font(.system(size: 17))
                                    .foregroundStyle(isSelected ? LumaStyle.cobalt : .secondary)
                            }
                            .buttonStyle(.plain)

                            // High quality App Icon Extraction
                            Image(nsImage: extractAppIcon(for: item.url))
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 36, height: 36)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.displayName)
                                    .font(.system(size: 15, weight: .bold))
                                Text(item.url.path)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            if item.size > 0 {
                                Text(item.size.formattedBytes)
                                    .font(.system(.caption, design: .monospaced).weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            if activeTab == .backgroundItems {
                                Button {
                                    scanModel.reveal(item)
                                } label: {
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            scanModel.toggleSelection(item)
                        }
                    }
                    .listStyle(.inset)
                    .scrollContentBackground(.hidden)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var bottomActionBar: some View {
        let startupSelected = scanModel.selectedItems.filter { $0.category == activeTab.category }
        let selectedCount = startupSelected.count

        return HStack(spacing: 12) {
            Spacer()

            Button {
                scanModel.startModuleScan(.startup)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(AppText.text(.scanAgain))
                }
            }
            .buttonStyle(SecondaryActionButtonStyle())
            .disabled(scanModel.phase == .scanning || scanModel.phase == .cleaning)

            Button {
                showConfirmation = true
            } label: {
                VStack(spacing: 2) {
                    Text(AppText.text(.remove))
                        .font(.system(size: 14, weight: .bold))
                    Text(AppText.format(.valueItemsSelected, selectedCount))
                        .font(.system(size: 11, weight: .medium))
                        .opacity(0.9)
                }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(selectedCount == 0 || scanModel.phase == .cleaning)
            .confirmationDialog(
                AppText.text(.remove),
                isPresented: $showConfirmation,
                titleVisibility: .visible
            ) {
                Button(AppText.text(.remove), role: .destructive) {
                    Task {
                        await scanModel.clean(startupSelected)
                    }
                }
                Button(AppText.text(.cancel), role: .cancel) {}
            } message: {
                Text(AppText.text(.removalIsReversible))
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.lumaSecondarySurface)
    }

    private var scanningState: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text(AppText.text(.loginItemsAndBackgroundAgents))
                .font(.headline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyPermissionState: some View {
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

    private func extractAppIcon(for url: URL) -> NSImage {
        // If path is inside an .app bundle, walk up to find parent .app URL
        var current = url
        while current.path != "/" {
            if current.pathExtension.lowercased() == "app" {
                return NSWorkspace.shared.icon(forFile: current.path)
            }
            current = current.deletingLastPathComponent()
        }

        // Check if plist or binary has an associated installed app by name
        let name = url.deletingPathExtension().lastPathComponent
        let possibleAppNames = [name, name.replacingOccurrences(of: "com.", with: "").components(separatedBy: ".").last ?? name]
        for appName in possibleAppNames {
            let appPath = "/Applications/\(appName).app"
            if FileManager.default.fileExists(atPath: appPath) {
                return NSWorkspace.shared.icon(forFile: appPath)
            }
        }

        return NSWorkspace.shared.icon(forFile: url.path)
    }
}
