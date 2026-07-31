import AppKit
import ImageIO
import SwiftUI

struct FileOrganizerView: View {
    @EnvironmentObject private var scanModel: ScanViewModel

    @State private var selectedTab: OrganizerTab? = nil
    @State private var selectedIDs = Set<UUID>()
    @State private var showCleanupConfirmation = false
    @State private var selectedPreviewID: UUID?

    private var items: [ScanItem] {
        scanModel.items(in: .organizer)
    }

    private var targetURL: URL {
        scanModel.organizerTargetURL
    }

    private var isScanning: Bool {
        scanModel.phase == .scanning
            && scanModel.status(for: .organizer).phase == .scanning
    }

    private var scanDuration: TimeInterval? {
        scanModel.moduleScanDurations[.organizer]
    }

    private var scanProgressStatus: ScanProgressStatus? {
        isScanning ? scanModel.scanProgressStatus : nil
    }

    enum OrganizerTab: String, Identifiable, CaseIterable {
        case duplicates
        case similar
        case large
        case old

        var id: String { rawValue }

        var title: String {
            switch self {
            case .duplicates: return AppText.text(.duplicateFilesCategory)
            case .similar: return AppText.text(.similarImages)
            case .large: return AppText.text(.largeFilesCategory)
            case .old: return AppText.text(.oldFilesCategory)
            }
        }

        var symbol: String {
            switch self {
            case .duplicates: return "square.on.square"
            case .similar: return "photo.stack"
            case .large: return "externaldrive.fill"
            case .old: return "clock.arrow.circlepath"
            }
        }

        var subtitle: String {
            switch self {
            case .duplicates: return AppText.text(.byteForByteIdenticalFilesWithOneCopyProtected)
            case .similar: return AppText.text(.visuallySimilarImagesFoundUsingOnDeviceAnalysis)
            case .large: return AppText.text(.personalFilesLargeEnoughToReviewIndividually)
            case .old: return AppText.text(.filesNotOpenedForAtLeastSixMonths)
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if isScanning {
                UnifiedModuleScanningView(
                    module: .organizer,
                    progressStatus: scanModel.scanProgressStatus,
                    fractionCompleted: scanModel.scanProgress,
                    onCancel: { scanModel.cancelModuleScanPreservingResults() }
                )
            } else if !scanModel.hasSystemScanAccess {
                permissionContent
            } else if items.isEmpty && scanModel.moduleScanDurations[.organizer] == nil {
                UnifiedNotScannedView(
                    title: AppText.text(.fileOrganizer),
                    description: AppText.text(.largeOldByteIdenticalAndVisuallySimilarPersonalFiles),
                    icon: "square.grid.2x2",
                    accentColor: LumaStyle.cobalt,
                    onStartScan: { startScan() }
                )
            } else if let selectedTab {
                detailContent(for: selectedTab)
            } else {
                overviewCards
            }
        }
        .accessibilityIdentifier("fileOrganizer")
    }

    private var userFolderName: String {
        scanModel.homeURL?.lastPathComponent ?? targetURL.lastPathComponent
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 12) {
                        if selectedTab != nil {
                            Button {
                                selectedTab = nil
                            } label: {
                                Image(systemName: "chevron.left.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(LumaStyle.cobalt)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(selectedTab?.title ?? AppText.text(.fileOrganizer))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                    }
                    Text(selectedTab?.subtitle ?? AppText.text(.fileOrganizerDescription))
                        .foregroundStyle(.secondary)
                }
                .layoutPriority(1)
                Spacer(minLength: 16)

                organizerLocationMenu
            }
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 24)
    }

    private var organizerLocationMenu: some View {
        Menu {
            if let homeURL = scanModel.homeURL {
                Button {
                    scanModel.setOrganizerTarget(homeURL)
                } label: {
                    Label(userFolderName, systemImage: "house.fill")
                }
            }
            Divider()
            Button {
                chooseOrganizerFolder()
            } label: {
                Label(AppText.text(.chooseAFolderToScan), systemImage: "folder.fill")
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: targetURL == scanModel.homeURL
                    ? "house.fill"
                    : "folder.fill")
                Text(targetURL == scanModel.homeURL
                    ? userFolderName
                    : targetURL.lastPathComponent)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 150, alignment: .leading)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(isScanning)
    }

    private var overviewCards: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16)], spacing: 16) {
                    ForEach(OrganizerTab.allCases) { tab in
                        let tabItems = items(for: tab)
                        let summaryItems = tab == .duplicates
                            ? tabItems.filter { $0.safety != .protected }
                            : tabItems
                        let totalBytes = summaryItems.reduce(0) { $0 + $1.size }
                        
                        Button {
                            selectedTab = tab
                        } label: {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Image(systemName: tab.symbol)
                                        .font(.title2)
                                        .foregroundStyle(LumaStyle.cobalt)
                                    Text(tab.title)
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right.circle.fill")
                                        .foregroundStyle(.secondary)
                                }

                                Text(tab.subtitle)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)

                                HStack {
                                    Text(AppText.format(.valueItemsValue, summaryItems.count, totalBytes.formattedBytes))
                                        .font(.headline)
                                        .foregroundStyle(LumaStyle.cobalt)
                                    Spacer()
                                }
                            }
                            .padding(22)
                            .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
                            .background(Color.lumaSecondarySurface.opacity(0.75))
                            .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 24)
        }
    }

    @ViewBuilder
    private func detailContent(for tab: OrganizerTab) -> some View {
        switch tab {
        case .duplicates:
            duplicateDetailView
        case .similar:
            similarImagesDetailView
        case .large:
            largeFilesDetailView
        case .old:
            oldFilesDetailView
        }
    }

    private var duplicateDetailView: some View {
        let tabItems = items(for: .duplicates)
        let grouped = Dictionary(grouping: tabItems, by: { $0.duplicateGroup ?? $0.displayName })
        let sortedGroupKeys = grouped.keys.sorted { key1, key2 in
            let bytes1 = grouped[key1]?.reduce(0) { $0 + $1.size } ?? 0
            let bytes2 = grouped[key2]?.reduce(0) { $0 + $1.size } ?? 0
            return bytes1 > bytes2
        }

        return VStack(spacing: 0) {
            HStack {
                Label(AppText.text(.keepOneCopyProtected), systemImage: "checkmark.shield.fill")
                    .font(.subheadline)
                    .foregroundStyle(LumaStyle.jade)
                Spacer()
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 12)
            .background(Color.lumaSecondarySurface.opacity(0.4))

            Divider()

            if tabItems.isEmpty {
                emptyStateView(message: AppText.text(.nothingToReviewHere))
            } else {
                GeometryReader { geometry in
                    let selectedPreview = previewItem(in: tabItems)
                    let showsPreview = selectedPreview != nil
                        && geometry.size.width >= 800
                    let previewWidth = min(
                        360,
                        max(280, geometry.size.width * 0.34)
                    )

                    HStack(spacing: 0) {
                        List {
                            ForEach(sortedGroupKeys, id: \.self) { groupKey in
                                if let groupItems = grouped[groupKey] {
                                    let groupSize = groupItems.first?.size ?? 0
                                    Section {
                                        ForEach(groupItems) { item in
                                            duplicateItemRow(item: item)
                                        }
                                    } header: {
                                        HStack {
                                            Text(groupItems.first?.displayName ?? groupKey)
                                                .font(.headline)
                                                .lineLimit(1)
                                            Spacer()
                                            Text(AppText.format(.valueFiles, groupItems.count))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .fixedSize()
                                            Text(groupSize.formattedBytes)
                                                .font(.system(.caption, design: .monospaced).weight(.semibold))
                                                .fixedSize()
                                        }
                                    }
                                }
                            }
                        }
                        .listStyle(.inset)
                        .frame(minWidth: 0, maxWidth: .infinity)

                        if showsPreview, let selectedPreview {
                            Divider()
                            imagePreviewPane(selectedPreview)
                                .frame(width: previewWidth)
                        }
                    }
                    .frame(
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                    .clipped()
                }
                
                actionBar(for: tabItems)
            }
        }
    }

    private var similarImagesDetailView: some View {
        let tabItems = items(for: .similar)
        let grouped = Dictionary(grouping: tabItems, by: { $0.duplicateGroup ?? $0.displayName })
        let sortedGroupKeys = grouped.keys.sorted { key1, key2 in
            let bytes1 = grouped[key1]?.reduce(0) { $0 + $1.size } ?? 0
            let bytes2 = grouped[key2]?.reduce(0) { $0 + $1.size } ?? 0
            return bytes1 > bytes2
        }

        return VStack(spacing: 0) {
            HStack {
                Label(AppText.text(.bestReferenceKeptAutomatically), systemImage: "photo.badge.checkmark")
                    .font(.subheadline)
                    .foregroundStyle(LumaStyle.jade)
                Spacer()
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 12)
            .background(Color.lumaSecondarySurface.opacity(0.4))

            Divider()

            if tabItems.isEmpty {
                emptyStateView(message: AppText.text(.nothingToReviewHere))
            } else {
                GeometryReader { geometry in
                    let selectedPreview = previewItem(in: tabItems)
                    let showsPreview = selectedPreview != nil
                        && geometry.size.width >= 800
                    let previewWidth = min(
                        360,
                        max(280, geometry.size.width * 0.34)
                    )

                    HStack(spacing: 0) {
                        List {
                            ForEach(sortedGroupKeys, id: \.self) { groupKey in
                                if let groupItems = grouped[groupKey] {
                                    Section {
                                        ForEach(groupItems) { item in
                                            duplicateItemRow(item: item)
                                        }
                                    } header: {
                                        HStack {
                                            Text(groupItems.first?.displayName ?? groupKey)
                                                .font(.headline)
                                                .lineLimit(1)
                                            Spacer()
                                            Text(AppText.format(.valueFiles, groupItems.count))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .fixedSize()
                                        }
                                    }
                                }
                            }
                        }
                        .listStyle(.inset)
                        .frame(minWidth: 0, maxWidth: .infinity)

                        if showsPreview, let selectedPreview {
                            Divider()
                            imagePreviewPane(selectedPreview)
                                .frame(width: previewWidth)
                        }
                    }
                    .frame(
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                    .clipped()
                }

                actionBar(for: tabItems)
            }
        }
    }

    private func duplicateItemRow(item: ScanItem) -> some View {
        let isProtected = item.safety == .protected || scanModel.settings.isProtected(item.url)
        let isSelected = selectedIDs.contains(item.id)

        return HStack(spacing: 14) {
            Button {
                toggleSelection(item)
            } label: {
                Image(systemName: isProtected ? "lock.circle.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                    .font(.title3)
                    .foregroundStyle(isProtected ? Color.secondary : LumaStyle.cobalt)
            }
            .buttonStyle(.plain)
            .disabled(isProtected)

            if isPreviewableImage(item.url) {
                Button {
                    selectedPreviewID = item.id
                } label: {
                    LocalImageThumbnailView(
                        url: item.url,
                        securityScopeRoot: scanModel.securityScopeRoot(
                            for: item.url
                        ),
                        maxPixelSize: 128
                    )
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(
                                    selectedPreviewID == item.id
                                        ? LumaStyle.cobalt
                                        : Color.primary.opacity(0.08),
                                    lineWidth: selectedPreviewID == item.id ? 2 : 1
                                )
                        }
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(item.displayName).font(.headline).lineLimit(1)
                    if isProtected {
                        Text(AppText.text(.protected))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.lumaSecondarySurface)
                            .clipShape(Capsule())
                    }
                }
                Text(item.url.deletingLastPathComponent().path(percentEncoded: false))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            Spacer()

            if let date = item.modifiedAt {
                Text(date, format: .dateTime.year().month().day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(item.size.formattedBytes)
                .font(.system(.body, design: .monospaced).weight(.semibold))
                .frame(width: 90, alignment: .trailing)

            Button(AppText.text(.reveal)) {
                NSWorkspace.shared.activateFileViewerSelecting([item.url])
            }
        }
        .padding(.vertical, 6)
    }

    private func previewItem(in candidates: [ScanItem]) -> ScanItem? {
        if let selectedPreviewID,
           let selected = candidates.first(where: {
               $0.id == selectedPreviewID && isPreviewableImage($0.url)
           }) {
            return selected
        }
        return candidates.first(where: { isPreviewableImage($0.url) })
    }

    private func imagePreviewPane(_ item: ScanItem) -> some View {
        VStack(spacing: 18) {
            LocalImageThumbnailView(
                url: item.url,
                securityScopeRoot: scanModel.securityScopeRoot(for: item.url),
                maxPixelSize: 1_200
            )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(24)
            VStack(alignment: .leading, spacing: 6) {
                Text(item.displayName)
                    .font(.headline)
                    .lineLimit(2)
                Text(item.url.deletingLastPathComponent().path(percentEncoded: false))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .truncationMode(.middle)
                Text(item.size.formattedBytes)
                    .font(.system(.body, design: .monospaced).weight(.semibold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .background(Color.lumaSecondarySurface.opacity(0.35))
    }

    private func isPreviewableImage(_ url: URL) -> Bool {
        Self.previewableImageExtensions.contains(url.pathExtension.lowercased())
    }

    private static let previewableImageExtensions = Set([
        "avif", "bmp", "gif", "heic", "heif", "jpeg", "jpg", "png", "tif", "tiff", "webp"
    ])

    private var largeFilesDetailView: some View {
        let tabItems = items(for: .large)

        return VStack(spacing: 0) {
            if tabItems.isEmpty {
                emptyStateView(message: AppText.text(.nothingToReviewHere))
            } else {
                List(tabItems) { item in
                    standardFileRow(item: item, showsLastOpenedDate: false)
                }
                .listStyle(.inset)

                actionBar(for: tabItems)
            }
        }
    }

    private var oldFilesDetailView: some View {
        let tabItems = items(for: .old)

        return VStack(spacing: 0) {
            if tabItems.isEmpty {
                emptyStateView(message: AppText.text(.nothingToReviewHere))
            } else {
                List(tabItems) { item in
                    standardFileRow(item: item, showsLastOpenedDate: true)
                }
                .listStyle(.inset)

                actionBar(for: tabItems)
            }
        }
    }

    private func standardFileRow(
        item: ScanItem,
        showsLastOpenedDate: Bool
    ) -> some View {
        let isProtected = item.safety == .protected || scanModel.settings.isProtected(item.url)
        let isSelected = selectedIDs.contains(item.id)

        return HStack(spacing: 14) {
            Button {
                toggleSelection(item)
            } label: {
                Image(systemName: isProtected ? "lock.circle.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                    .font(.title3)
                    .foregroundStyle(isProtected ? Color.secondary : LumaStyle.cobalt)
            }
            .buttonStyle(.plain)
            .disabled(isProtected)

            Image(systemName: item.category.symbol)
                .font(.title3)
                .foregroundStyle(LumaStyle.cobalt)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.displayName).font(.headline).lineLimit(1)
                Text(item.url.deletingLastPathComponent().path(percentEncoded: false))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            Spacer()

            if let date = showsLastOpenedDate
                ? (item.lastAccessedAt ?? item.modifiedAt)
                : item.modifiedAt {
                Text(showsLastOpenedDate
                    ? AppText.format(
                        .lastOpenedValue,
                        date.formatted(date: .abbreviated, time: .omitted)
                    )
                    : date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(item.size.formattedBytes)
                .font(.system(.body, design: .monospaced).weight(.semibold))
                .frame(width: 90, alignment: .trailing)

            Button(AppText.text(.reveal)) {
                NSWorkspace.shared.activateFileViewerSelecting([item.url])
            }
        }
        .padding(.vertical, 6)
    }

    private func actionBar(for currentItems: [ScanItem]) -> some View {
        let selectedInTab = currentItems.filter { selectedIDs.contains($0.id) }
        let selectedCount = selectedInTab.count
        let selectedBytes = selectedInTab.reduce(0) { $0 + $1.size }

        return HStack(spacing: 12) {
            Button(AppText.format(.allValue, "\(currentItems.count)")) {
                for item in currentItems where item.safety != .protected && !scanModel.settings.isProtected(item.url) {
                    selectedIDs.insert(item.id)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(LumaStyle.cobalt)

            Button(AppText.text(.cancel)) {
                selectedIDs.subtract(currentItems.map(\.id))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            Spacer()

            Button {
                startScan()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(AppText.text(.scanAgain))
                }
            }
            .buttonStyle(SecondaryActionButtonStyle())
            .disabled(isScanning || scanModel.phase == .cleaning)

            Button {
                showCleanupConfirmation = true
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
            .disabled(selectedInTab.isEmpty || scanModel.phase == .cleaning)
            .confirmationDialog(AppText.text(.moveSelectedItemsToTrash), isPresented: $showCleanupConfirmation, titleVisibility: .visible) {
                Button(AppText.format(.moveValueItemsToTrash, selectedInTab.count), role: .destructive) {
                    Task {
                        await cleanSelected(selectedItems: selectedInTab)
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

    private var scanningContent: some View {
        VStack(spacing: 18) {
            ProgressView(
                value: scanProgressStatus?.fractionCompleted ?? 0
            )
            .frame(width: 360)
            .tint(LumaStyle.cobalt)
            Text(AppText.text(.scanning))
                .font(.title3.weight(.semibold))
            Text(scanProgressStatus?.currentContainerPath
                ?? targetURL.path(percentEncoded: false)
            )
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Text(AppText.format(
                .percentComplete,
                Int((scanProgressStatus?.fractionCompleted ?? 0) * 100)
            ))
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
            Button(AppText.text(.cancel)) {
                scanModel.cancelModuleScanPreservingResults()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 60)
    }

    private var permissionContent: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.badge.clock")
                .font(.system(size: 44))
                .foregroundStyle(LumaStyle.cobalt)
            Text(AppText.text(.systemScanAccess))
                .font(.title3.weight(.semibold))
            Text(AppText.text(.systemScanAccessRequired))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 520)
            Button(AppText.text(.grantAccess)) {
                scanModel.grantSystemAccessWithoutScanning()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }

    private func emptyStateView(message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 44))
                .foregroundStyle(LumaStyle.jade)
            Text(message)
                .font(.title3.weight(.semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 60)
    }

    private func items(for tab: OrganizerTab) -> [ScanItem] {
        switch tab {
        case .duplicates:
            return items.filter { $0.category == .duplicateFiles }
        case .similar:
            return items.filter { $0.category == .similarImages }
        case .large:
            return items.filter { $0.category == .largeFiles }
        case .old:
            return items.filter { $0.category == .oldFiles }
        }
    }

    private func toggleSelection(_ item: ScanItem) {
        guard item.safety != .protected, !scanModel.settings.isProtected(item.url) else { return }
        if selectedIDs.contains(item.id) {
            selectedIDs.remove(item.id)
        } else {
            selectedIDs.insert(item.id)
        }
    }

    private func startScan() {
        scanModel.startOrganizerScan(root: targetURL)
    }

    private func chooseOrganizerFolder() {
        let panel = NSOpenPanel()
        panel.title = AppText.text(.chooseAFolderToScan)
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        selectedIDs.removeAll()
        selectedPreviewID = nil
        scanModel.startOrganizerScan(root: url, securityScopeRoot: url)
    }

    private func cleanSelected(selectedItems: [ScanItem]) async {
        scanModel.select(selectedItems)
        await scanModel.clean(selectedItems)
        selectedIDs.subtract(selectedItems.map(\.id))
    }
}

private struct LocalImageThumbnailView: View {
    let url: URL
    let securityScopeRoot: URL?
    let maxPixelSize: CGFloat
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                ZStack {
                    Color.lumaSecondarySurface
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .task(id: url) {
            let startedScope =
                securityScopeRoot?.startAccessingSecurityScopedResource()
                    == true
            defer {
                if startedScope {
                    securityScopeRoot?.stopAccessingSecurityScopedResource()
                }
            }
            image = await Task.detached(priority: .utility) {
                Self.downsampledImage(
                    at: url,
                    maxPixelSize: maxPixelSize
                )
            }.value
        }
    }

    private nonisolated static func downsampledImage(
        at url: URL,
        maxPixelSize: CGFloat
    ) -> NSImage? {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options) else {
            return nil
        }
        let thumbnailOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(64, Int(maxPixelSize)),
            kCGImageSourceShouldCacheImmediately: true
        ] as CFDictionary
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            thumbnailOptions
        ) else {
            return nil
        }
        return NSImage(
            cgImage: cgImage,
            size: NSSize(width: cgImage.width, height: cgImage.height)
        )
    }
}
