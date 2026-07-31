import SwiftUI
import UniformTypeIdentifiers

enum MainJunkGroup: String, CaseIterable, Identifiable {
    case systemJunk
    case mailAttachments
    case trash

    var id: String { rawValue }

    var title: String {
        switch self {
        case .systemJunk: return AppText.text(.systemJunk)
        case .mailAttachments: return AppText.text(.mailAttachments)
        case .trash: return AppText.text(.trash)
        }
    }

    var icon: String {
        switch self {
        case .systemJunk: return "sparkles"
        case .mailAttachments: return "envelope.fill"
        case .trash: return "trash.fill"
        }
    }

    var color: Color {
        switch self {
        case .systemJunk: return LumaStyle.cobalt
        case .mailAttachments: return LumaStyle.violet
        case .trash: return LumaStyle.amber
        }
    }

    var categories: [ScanCategory] {
        switch self {
        case .systemJunk:
            return [
                .systemCache,
                .appUpdaterCache,
                .browserCache,
                .xcodeJunk,
                .packageCache,
                .systemLogs,
                .projectBuildCache,
                .downloadsInstallers,
                .iosBackups,
                .chatCaches,
                .dockerData
            ]
        case .mailAttachments:
            return [.mailAttachments]
        case .trash:
            return [.trash]
        }
    }
}

struct CleanupCenterView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var activeGroup: MainJunkGroup = .systemJunk
    @State private var activeCategory: ScanCategory = .systemCache
    @State private var showConfirmation = false
    @State private var appGroups: [AppJunkGroup] = []

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            if scanModel.isScanning(module: .cleanup) {
                UnifiedModuleScanningView(
                    module: .cleanup,
                    progressStatus: scanModel.scanProgressStatus,
                    fractionCompleted: scanModel.scanProgress,
                    onCancel: { scanModel.cancelScan() }
                )
            } else if scanModel.items(in: .cleanup).isEmpty && scanModel.moduleScanDurations[.cleanup] == nil {
                UnifiedNotScannedView(
                    title: AppText.text(.cleanupCenter),
                    description: AppText.text(.cachesLogsDownloadsAndBuildData),
                    icon: "circle.grid.cross",
                    accentColor: LumaStyle.cobalt,
                    onStartScan: { scanModel.startModuleScan(.cleanup) }
                )
            } else if !scanModel.hasSystemScanAccess {
                emptyPermissionState
            } else {
                mainContent
            }
            if !scanModel.items(in: .cleanup).isEmpty {
                bottomActionBar
            }
        }
        .background(Color.lumaCanvas)
        .accessibilityIdentifier("cleanupCenter")
        .onAppear {
            if !activeGroup.categories.contains(activeCategory) {
                activeCategory = activeGroup.categories.first ?? .systemCache
            }
        }
        .task(id: scanModel.items(in: activeCategory)) {
            let currentItems = scanModel.items(in: activeCategory)
            appGroups = Self.groupItemsByApp(currentItems)
        }
    }

    private var headerBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppText.text(.cleanupCenter))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                Text(AppText.text(.cachesLogsDownloadsAndBuildData))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 22)
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            // Column 1: Left Main Group Navigation
            VStack(alignment: .leading, spacing: 6) {
                ForEach(MainJunkGroup.allCases) { group in
                    let groupItems = scanModel.items.filter { group.categories.contains($0.category) }
                    let totalSize = groupItems.reduce(0) { $0 + $1.size }
                    Button {
                        activeGroup = group
                        if let first = availableCategories(for: group).first {
                            activeCategory = first
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: group.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(activeGroup == group ? Color.white : group.color)
                                .frame(width: 24)
                            Text(group.title)
                                .font(.system(size: 14, weight: activeGroup == group ? .bold : .medium))
                                .foregroundStyle(activeGroup == group ? Color.white : Color.primary)
                                .lineLimit(1)
                                .layoutPriority(1)
                            Spacer()
                            if totalSize > 0 {
                                Text(totalSize.formattedBytes)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(activeGroup == group ? Color.white.opacity(0.85) : Color.secondary)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(activeGroup == group ? LumaStyle.cobalt : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
                Spacer()
            }
            .padding(14)
            .frame(width: 255)
            .background(Color.lumaSecondarySurface.opacity(0.35))

            Divider()

            // Column 2: Middle Sub-category List
            VStack(alignment: .leading, spacing: 10) {
                Text(activeGroup.title)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .padding(.top, 14)

                let currentCategories = availableCategories(for: activeGroup)
                if currentCategories.isEmpty {
                    ContentUnavailableView(
                        AppText.text(.noItemsFound),
                        systemImage: "checkmark.circle",
                        description: Text(AppText.text(.noActionNeeded))
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(currentCategories, id: \.self) { cat in
                                let catItems = scanModel.items(in: cat)
                                let totalBytes = catItems.reduce(0) { $0 + $1.size }
                                let selectedBytes = catItems.filter { scanModel.selectedIDs.contains($0.id) }.reduce(0) { $0 + $1.size }

                                Button {
                                    activeCategory = cat
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: cat.symbol)
                                            .font(.system(size: 20))
                                            .foregroundStyle(catColor(cat))
                                            .frame(width: 32, height: 32)
                                            .background(catColor(cat).opacity(0.12), in: Circle())

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(cat.title)
                                                .font(.subheadline.weight(activeCategory == cat ? .bold : .semibold))
                                                .foregroundStyle(Color.primary)
                                                .lineLimit(1)
                                                .layoutPriority(1)
                                            Text(totalBytes.formattedBytes)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }

                                        Spacer()

                                        if selectedBytes > 0 {
                                            Text(selectedBytes.formattedBytes)
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(LumaStyle.cobalt.opacity(0.18), in: Capsule())
                                                .foregroundStyle(LumaStyle.cobalt)
                                        } else {
                                            Text(totalBytes.formattedBytes)
                                                .font(.caption.monospacedDigit())
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(activeCategory == cat ? Color.lumaSecondarySurface : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(activeCategory == cat ? LumaStyle.cobalt.opacity(0.4) : Color.clear, lineWidth: 1)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 10)
                    }
                }
            }
            .frame(width: 250)
            .background(Color.lumaCanvas)

            Divider()

            // Column 3: Rightmost Items Breakdown & Selection List
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(activeCategory.title)
                            .font(.title3.weight(.bold))
                        Text(activeCategory.explanation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                    Button(scanModel.isModuleSelected(.cleanup) ? AppText.text(.deselectAll) : AppText.text(.selectAll)) {
                        scanModel.toggleModuleSelection(.cleanup)
                    }
                    .buttonStyle(.link)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                let currentItems = scanModel.items(in: activeCategory)

                if currentItems.isEmpty {
                    ContentUnavailableView(
                        AppText.text(.noItemsFound),
                        systemImage: "checkmark.circle",
                        description: Text(AppText.text(.noActionNeeded))
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(appGroups) { group in
                        let isGroupSelected = !group.items.isEmpty && group.items.allSatisfy { scanModel.selectedIDs.contains($0.id) }
                        DisclosureGroup {
                            ForEach(group.items) { item in
                                HStack(spacing: 12) {
                                    Button {
                                        scanModel.toggleSelection(item)
                                    } label: {
                                        Image(systemName: scanModel.selectedIDs.contains(item.id) ? "checkmark.square.fill" : "square")
                                            .font(.system(size: 15))
                                            .foregroundStyle(scanModel.selectedIDs.contains(item.id) ? LumaStyle.cobalt : .secondary)
                                    }
                                    .buttonStyle(.plain)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.displayName)
                                            .font(.subheadline.weight(.semibold))
                                            .lineLimit(1)
                                        Text(item.url.path)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    }

                                    Spacer()

                                    Text(item.size.formattedBytes)
                                        .font(.system(.subheadline, design: .monospaced))
                                        .foregroundStyle(.secondary)

                                    Button {
                                        scanModel.reveal(item)
                                    } label: {
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.leading, 24)
                                .padding(.vertical, 3)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    scanModel.toggleSelection(item)
                                }
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Button {
                                    for item in group.items {
                                        if isGroupSelected && scanModel.selectedIDs.contains(item.id) {
                                            scanModel.toggleSelection(item)
                                        } else if !isGroupSelected && !scanModel.selectedIDs.contains(item.id) {
                                            scanModel.toggleSelection(item)
                                        }
                                    }
                                } label: {
                                    Image(systemName: isGroupSelected ? "checkmark.square.fill" : "square")
                                        .font(.system(size: 17))
                                        .foregroundStyle(isGroupSelected ? LumaStyle.cobalt : .secondary)
                                }
                                .buttonStyle(.plain)

                                Image(nsImage: group.icon)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 32, height: 32)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(group.name)
                                        .font(.system(size: 15, weight: .bold))
                                    Text(AppText.format(.valueItems, group.items.count))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Text(group.totalSize.formattedBytes)
                                    .font(.system(.body, design: .monospaced).weight(.bold))
                            }
                            .padding(.vertical, 4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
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
        let cleanupSelected = scanModel.selectedItems.filter { $0.category.section == .cleanupCenter }
        let selectedCount = cleanupSelected.count
        let selectedBytes = cleanupSelected.reduce(0) { $0 + $1.size }

        return HStack(spacing: 12) {
            Spacer()

            Button {
                scanModel.startModuleScan(.cleanup)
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
                    Text(AppText.text(.moveToTrash))
                        .font(.system(size: 14, weight: .bold))
                    Text(AppText.format(.valueSelectedValue, selectedCount, selectedBytes.formattedBytes))
                        .font(.system(size: 11, weight: .medium))
                        .opacity(0.9)
                }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(selectedCount == 0 || scanModel.phase == .cleaning)
            .confirmationDialog(
                AppText.text(.moveSelectedSmartScanItemsToTrash),
                isPresented: $showConfirmation,
                titleVisibility: .visible
            ) {
                Button(AppText.text(.moveToTrash), role: .destructive) {
                    Task {
                        await scanModel.clean(cleanupSelected)
                    }
                }
                Button(AppText.text(.cancel), role: .cancel) {}
            } message: {
                Text(AppText.text(.filesStayRecoverableInTrash))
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
            Text(AppText.text(.findingCleanupOpportunities))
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

    private func availableCategories(for group: MainJunkGroup) -> [ScanCategory] {
        let categoriesWithSizes = group.categories.map { cat -> (category: ScanCategory, bytes: Int64) in
            let bytes = scanModel.items(in: cat).reduce(Int64(0)) { $0 + $1.size }
            return (cat, bytes)
        }
        let withItems = categoriesWithSizes.filter { $0.bytes > 0 }.sorted { $0.bytes > $1.bytes }.map { $0.category }
        let emptyCats = categoriesWithSizes.filter { $0.bytes == 0 }.map { $0.category }
        return withItems + emptyCats
    }

    private func catColor(_ category: ScanCategory) -> Color {
        switch category {
        case .systemCache, .browserCache: return LumaStyle.cobalt
        case .xcodeJunk, .projectBuildCache: return LumaStyle.violet
        case .systemLogs, .appUpdaterCache: return LumaStyle.jade
        default: return LumaStyle.amber
        }
    }

    struct AppJunkGroup: Identifiable {
        let id: String
        let name: String
        let icon: NSImage
        let items: [ScanItem]
        var totalSize: Int64 { items.reduce(0) { $0 + $1.size } }
    }

    private static func groupItemsByApp(_ items: [ScanItem]) -> [AppJunkGroup] {
        let dictionary = Dictionary(grouping: items) { appGroupName(for: $0) }
        return dictionary.map { (name, groupItems) in
            let icon = appGroupIcon(for: name, items: groupItems)
            return AppJunkGroup(id: name, name: name, icon: icon, items: groupItems.sorted { $0.size > $1.size })
        }.sorted { $0.totalSize > $1.totalSize }
    }

    private static func appGroupName(for item: ScanItem) -> String {
        let path = item.url.path.lowercased()
        if path.contains("xinwechat") || path.contains("wechat") { return AppText.text(.weChat) }
        if path.contains("google") || path.contains("chrome") { return AppText.text(.google) }
        if path.contains("dingtalk") { return AppText.text(.dingTalk) }
        if path.contains("wechatdevtools") || path.contains("微信开发者工具") {
            return AppText.text(.weChatDeveloperTools)
        }
        if path.contains("360chrome") { return AppText.text(.chrome360) }
        if path.contains("edge") || path.contains("microsoft") { return AppText.text(.microsoftEdge) }
        if path.contains("xcode") || path.contains("deriveddata") { return AppText.text(.xcodeData) }
        if path.contains("safari") { return AppText.text(.safari) }
        if path.contains("doubao") || path.contains("豆包") { return AppText.text(.doubao) }
        if path.contains("figma") { return AppText.text(.figma) }
        if path.contains("docker") { return AppText.text(.dockerData) }

        let components = item.url.pathComponents
        if let cachesIndex = components.firstIndex(where: { $0.lowercased() == "caches" }),
           components.indices.contains(cachesIndex + 1) {
            let bundleFolder = components[cachesIndex + 1]
            return bundleFolder.replacingOccurrences(of: "com.", with: "").capitalized
        }
        return item.url.deletingLastPathComponent().lastPathComponent
    }

    private static func appGroupIcon(for groupName: String, items: [ScanItem]) -> NSImage {
        let cleanName = groupName.replacingOccurrences(of: ".app", with: "")
        let candidatePaths = [
            "/Applications/\(groupName)",
            "/Applications/\(cleanName).app",
            "/System/Applications/\(cleanName).app"
        ]
        for path in candidatePaths {
            if FileManager.default.fileExists(atPath: path) {
                return NSWorkspace.shared.icon(forFile: path)
            }
        }
        if let first = items.first {
            return NSWorkspace.shared.icon(forFile: first.url.path)
        }
        return NSWorkspace.shared.icon(for: .folder)
    }
}
