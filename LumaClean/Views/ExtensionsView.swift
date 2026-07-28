import SwiftUI

struct ExtensionsView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var items: [ExtensionItem] = []
    @State private var selectedCategory: ExtensionCategory = .quickLook
    @State private var isScanning = false
    @State private var scanDuration: TimeInterval?
    @State private var pendingRemoval: ExtensionItem?
    @State private var showRemovalConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            if !scanModel.hasSystemScanAccess {
                permissionState
            } else if isScanning {
                scanningState
            } else {
                categoryPicker
                itemList
            }
        }
        .accessibilityIdentifier("extensions")
        .task {
            if scanModel.hasSystemScanAccess {
                await loadExtensions()
            }
        }
        .confirmationDialog(
            AppText.text(.moveThisExtensionToTrash),
            isPresented: $showRemovalConfirmation,
            titleVisibility: .visible,
            presenting: pendingRemoval
        ) { item in
            Button(AppText.text(.moveToTrash), role: .destructive) {
                Task { await moveToTrash(item) }
            }
            Button(AppText.text(.cancel), role: .cancel) {
                pendingRemoval = nil
            }
        } message: { _ in
            Text(AppText.text(.filesStayRecoverableInTrash))
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(AppText.text(.extensions))
                    .font(.largeTitle.bold())
                Text(AppText.text(.manageSystemExtensionsAndPlugins))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let scanDuration, !isScanning {
                Text(AppText.format(.scanCompletedInValueSeconds, scanDuration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Button(AppText.text(.reScan)) {
                Task { await loadExtensions() }
            }
            .buttonStyle(.bordered)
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
            Text(AppText.text(.manageSystemExtensionsAndPlugins))
                .font(.headline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var categoryPicker: some View {
        Picker("", selection: $selectedCategory) {
            ForEach(ExtensionCategory.allCases) { category in
                Text(AppText.text(category.titleKey)).tag(category)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private var filteredItems: [ExtensionItem] {
        items.filter { $0.category == selectedCategory }
    }

    private var itemList: some View {
        Group {
            if filteredItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "puzzlepiece.extension")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text(AppText.text(.noItemsFound))
                        .foregroundStyle(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                List(filteredItems) { item in
                    HStack(spacing: 16) {
                        Image(systemName: "puzzlepiece.extension.fill")
                            .font(.title2)
                            .foregroundStyle(LumaStyle.cobalt)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(.headline)
                            Text(item.url.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button(AppText.text(.reveal)) {
                            NSWorkspace.shared.activateFileViewerSelecting([item.url])
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        if item.allowsTrashRemoval {
                            Button(role: .destructive) {
                                pendingRemoval = item
                                showRemovalConfirmation = true
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.sidebar)
            }
        }
    }

    private func loadExtensions() async {
        let roots = scanModel.authorizedRoots
        guard scanModel.hasSystemScanAccess, !roots.isEmpty else {
            scanModel.grantSystemAccessWithoutScanning()
            return
        }
        isScanning = true
        let startedAt = Date()
        let scopedRoots = roots.filter { $0.startAccessingSecurityScopedResource() }
        let results = await ExtensionManagerService.shared.scanExtensions(within: roots)
        for root in scopedRoots {
            root.stopAccessingSecurityScopedResource()
        }
        await MainActor.run {
            self.items = results
            self.scanDuration = Date().timeIntervalSince(startedAt)
            self.isScanning = false
        }
    }

    private func moveToTrash(_ item: ExtensionItem) async {
        let roots = scanModel.authorizedRoots
        guard scanModel.hasSystemScanAccess,
              roots.contains(where: {
                  CleanupPathPolicy.isSameOrDescendant(item.url, of: $0)
              }) else { return }
        let scopedRoots = roots.filter { $0.startAccessingSecurityScopedResource() }
        let scanItem = ScanItem(
            url: item.url,
            size: item.size,
            modifiedAt: item.modifiedAt,
            category: .browserExtensions,
            safety: .review,
            reasonKey: .installedBrowserExtensionFoldersForManualReview
        )
        let outcome = await CleanupService().moveToTrash(
            items: [scanItem],
            authorizedRoots: roots
        )
        for root in scopedRoots {
            root.stopAccessingSecurityScopedResource()
        }
        await MainActor.run {
            if outcome.removedURLs.contains(item.url) {
                items.removeAll { $0.id == item.id }
            }
            pendingRemoval = nil
        }
    }
}
