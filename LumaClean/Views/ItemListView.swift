import SwiftUI

struct ItemListView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    let title: String
    let categories: [ScanCategory]
    var secondaryHeaderAction: AnyView? = nil
    var itemFilter: (ScanItem) -> Bool = { _ in true }
    var descriptionOverride: String? = nil
    var hideHeader: Bool = false
    @State private var searchText = ""
    @State private var showConfirmation = false

    private var visibleItems: [ScanItem] {
        let categorySet = Set(categories)
        return scanModel.items.filter {
            categorySet.contains($0.category)
                && itemFilter($0)
                && (searchText.isEmpty || $0.displayName.localizedCaseInsensitiveContains(searchText) || $0.url.path.localizedCaseInsensitiveContains(searchText))
        }
    }

    private var selectedVisibleItems: [ScanItem] {
        visibleItems.filter { scanModel.selectedIDs.contains($0.id) }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !hideHeader {
                header
                Divider()
            }
            if scanModel.phase == .scanning {
                scanningState
            } else if !scanModel.hasSystemScanAccess {
                emptyPermissionState
            } else if visibleItems.isEmpty {
                emptyResultsState
            } else {
                itemList
            }
            if !visibleItems.isEmpty { actionBar }
        }
        .background(Color.lumaCanvas)
        .accessibilityIdentifier("itemList.\(categories.first?.rawValue ?? "all")")
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.system(size: 34, weight: .bold, design: .rounded))
                Text(categoryDescription)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                if let module = categories.first?.section.module,
                   let duration = scanModel.moduleScanDurations[module],
                   scanModel.phase != .scanning {
                    Text(AppText.format(
                        .scanCompletedInValueSeconds,
                        duration
                    ))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
                let buttonTitleKey: AppTextKey = visibleItems.isEmpty ? .startScan : .scanAgain
                Button {
                    if let module = categories.first?.section.module {
                        scanModel.startModuleScan(module)
                    } else {
                        scanModel.startScan()
                    }
                } label: {
                    Text(AppText.text(buttonTitleKey))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.borderedProminent)
                .tint(LumaStyle.cobalt)
                .disabled(!scanModel.hasSystemScanAccess || scanModel.phase == .scanning || scanModel.phase == .cleaning)
                if let secondaryHeaderAction {
                    secondaryHeaderAction
                }
            }
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 28)
    }

    private var itemList: some View {
        List {
            ForEach(visibleItems) { item in
                FileItemRow(item: item)
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
    }

    private var actionBar: some View {
        HStack(spacing: 14) {
            selectionMenu
            Text(AppText.format(.valueSelectedValue,
                selectedVisibleItems.count,
                selectedVisibleItems.reduce(Int64(0)) {
                    $0 + $1.size
                }.formattedBytes
            ))
                .foregroundStyle(.secondary)
            Spacer()
            Button(AppText.text(.moveToTrash)) { showConfirmation = true }
                .buttonStyle(PrimaryActionButtonStyle())
                .disabled(selectedVisibleItems.isEmpty || scanModel.phase == .cleaning)
                .accessibilityIdentifier("moveToTrash")
                .confirmationDialog(AppText.text(.moveSelectedItemsToTrash), isPresented: $showConfirmation, titleVisibility: .visible) {
                    Button(AppText.format(.moveValueItemsToTrash, selectedVisibleItems.count), role: .destructive) {
                        Task {
                            await scanModel.clean(selectedVisibleItems)
                        }
                    }
                    Button(AppText.text(.cancel), role: .cancel) { }
                } message: {
                    Text(AppText.text(.nothingIsPermanentlyDeletedYouCanRestoreItemsFromTrash))
                }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
    }

    private var selectionMenu: some View {
        let hasSelection = !selectedVisibleItems.isEmpty

        return Menu {
            ForEach(categories) { category in
                Section {
                    Button {
                        scanModel.select(
                            visibleItems.filter { $0.category == category }
                        )
                    } label: {
                        Label(
                            AppText.text(.selectAll),
                            systemImage: "checkmark.circle"
                        )
                    }
                    Button {
                        scanModel.deselect(
                            visibleItems.filter { $0.category == category }
                        )
                    } label: {
                        Label(
                            AppText.text(.deselectAll),
                            systemImage: "circle"
                        )
                    }
                } header: {
                    Text(category.title)
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: hasSelection
                    ? "checkmark.circle.fill"
                    : "checkmark.circle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(
                        hasSelection ? LumaStyle.cobalt : Color.secondary
                    )
                Text(AppText.text(.select))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 13)
            .frame(minWidth: 108, minHeight: 44)
            .background(
                hasSelection
                    ? LumaStyle.cobalt.opacity(0.08)
                    : Color.lumaSecondarySurface
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(
                        hasSelection
                            ? LumaStyle.cobalt.opacity(0.32)
                            : Color.lumaDivider.opacity(0.8),
                        lineWidth: 1
                    )
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(AppText.text(.select))
        .accessibilityIdentifier("selectionMenu")
    }

    private var scanningState: some View {
        VStack(spacing: 18) {
            ProgressView(value: scanModel.scanProgress)
                .frame(width: 320)
            Text(AppText.format(.scanningValue, scanModel.rootURL?.lastPathComponent ?? AppText.text(.folder)))
                .font(.title3.weight(.semibold))
            Text(AppText.text(.analysisHappensOnThisMacNoFilenamesOrFileContentsAreUploaded))
                .foregroundStyle(.secondary)
            Button(AppText.text(.cancel)) { scanModel.cancelScan() }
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

    private var emptyResultsState: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 44))
                .foregroundStyle(LumaStyle.jade)
            Text(AppText.text(.nothingToReviewHere))
                .font(.title3.weight(.semibold))
            Text(AppText.text(.theSelectedFolderHasNoMatchingItemsInThisCategory))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 60)
    }

    private var categoryDescription: String {
        if let descriptionOverride {
            return descriptionOverride
        }
        if categories.first?.section == .cleanupCenter {
            return AppText.text(.cachesLogsDownloadsAndBuildData)
        }
        return categories.map(\.explanation).joined(separator: " ")
    }
}

private struct FileItemRow: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    let item: ScanItem

    private var isProtected: Bool {
        item.safety == .protected || scanModel.settings.isProtected(item.url)
    }

    var body: some View {
        HStack(spacing: 14) {
            Button { scanModel.toggleSelection(item) } label: {
                Image(systemName: selectionSymbol)
                    .font(.title3)
                    .foregroundStyle(isProtected ? Color.secondary : safetyColor)
            }
            .buttonStyle(.plain)
            .disabled(isProtected)
            .accessibilityLabel(
                AppText.format(
                    isProtected ? .protectedValue : .toggleValue,
                    item.displayName
                )
            )
            if item.category == .applicationBundles || item.url.pathExtension.lowercased() == "app" {
                Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            } else {
                Image(systemName: item.category.symbol)
                    .font(.title3)
                    .foregroundStyle(safetyColor)
                    .frame(width: 28)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(item.displayName).font(.headline).lineLimit(1)
                Text(item.reason).font(.caption).foregroundStyle(.secondary).lineLimit(1)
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
            Menu {
                Button(AppText.text(.revealInFinder)) { scanModel.reveal(item) }
                Button(
                    isProtected
                        ? AppText.text(.removeFromProtectedList)
                        : AppText.text(.addToProtectedList)
                ) {
                    scanModel.toggleProtection(item)
                }
                .disabled(item.safety == .protected)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 32)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            if !isProtected {
                scanModel.toggleSelection(item)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("fileRow.\(item.displayName)")
    }

    private var selectionSymbol: String {
        if isProtected { return "lock.circle.fill" }
        return scanModel.selectedIDs.contains(item.id) ? "checkmark.circle.fill" : "circle"
    }

    private var safetyColor: Color {
        switch item.safety {
        case .safe: return LumaStyle.jade
        case .review: return LumaStyle.amber
        case .protected: return .secondary
        }
    }
}
