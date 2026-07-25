import SwiftUI

struct ItemListView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var purchases: PurchaseManager
    let title: String
    let categories: [ScanCategory]
    @State private var searchText = ""
    @State private var showConfirmation = false

    private var visibleItems: [ScanItem] {
        let categorySet = Set(categories)
        return scanModel.items.filter {
            categorySet.contains($0.category)
                && (searchText.isEmpty || $0.displayName.localizedCaseInsensitiveContains(searchText) || $0.url.path.localizedCaseInsensitiveContains(searchText))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if scanModel.phase == .scanning {
                scanningState
            } else if scanModel.rootURL == nil {
                emptyPermissionState
            } else if visibleItems.isEmpty {
                emptyResultsState
            } else {
                itemList
            }
            if !visibleItems.isEmpty { actionBar }
        }
        .background(Color.lumaCanvas)
        .searchable(text: $searchText, prompt: AppText.text(.searchResults))
        .accessibilityIdentifier("itemList.\(categories.first?.rawValue ?? "all")")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.system(size: 34, weight: .bold, design: .rounded))
                Spacer()
                Button(AppText.text(.scanAgain)) { scanModel.startScan() }
                    .disabled(scanModel.rootURL == nil || scanModel.phase == .scanning || scanModel.phase == .cleaning)
            }
            Text(categoryDescription)
                .font(.body)
                .foregroundStyle(.secondary)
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
            Menu(AppText.text(.select)) {
                ForEach(categories) { category in
                    Button(AppText.format(.allValue, category.title)) {
                        scanModel.selectAll(in: category)
                    }
                    Button(AppText.format(.noneInValue, category.title)) {
                        scanModel.deselectAll(in: category)
                    }
                }
            }
            Text(AppText.format(.valueSelectedValue,
                scanModel.selectedItems.count,
                scanModel.selectedBytes.formattedBytes
            ))
                .foregroundStyle(.secondary)
            Spacer()
            if !purchases.isPro {
                Text(AppText.format(.freeAllowanceValue, scanModel.freeBytesRemaining.formattedBytes))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(AppText.text(.moveToTrash)) { showConfirmation = true }
                .buttonStyle(.borderedProminent)
                .disabled(scanModel.selectedItems.isEmpty || scanModel.phase == .cleaning)
                .accessibilityIdentifier("moveToTrash")
                .confirmationDialog(AppText.text(.moveSelectedItemsToTrash), isPresented: $showConfirmation, titleVisibility: .visible) {
                    Button(AppText.format(.moveValueItemsToTrash, scanModel.selectedItems.count), role: .destructive) {
                        Task { await scanModel.cleanSelected(isPro: purchases.isPro) }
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
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 44))
                .foregroundStyle(LumaStyle.jade)
            Text(AppText.text(.nothingToReviewHere))
                .font(.title3.weight(.semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 60)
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
        categories.map(\.explanation).joined(separator: " ")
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
            .accessibilityLabel(isProtected ? "Protected \(item.displayName)" : "Toggle \(item.displayName)")
            Image(systemName: item.category.symbol)
                .font(.title3)
                .foregroundStyle(safetyColor)
                .frame(width: 28)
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
