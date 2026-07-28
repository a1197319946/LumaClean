import AppKit
import SwiftUI

struct FileOrganizerView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var purchases: PurchaseManager

    @State private var targetURL: URL = SystemPathResolver.currentUserHomeDirectory
    @State private var selectedTab: OrganizerTab? = nil
    @State private var items: [ScanItem] = []
    @State private var isScanning = false
    @State private var scanDuration: TimeInterval?
    @State private var scanProgressStatus: ScanProgressStatus?
    @State private var scanTask: Task<Void, Never>?
    @State private var selectedIDs = Set<UUID>()
    @State private var sizeFilter: SizeFilter = .all
    @State private var timeFilter: TimeFilter = .all
    @State private var showCleanupConfirmation = false
    @State private var importedSharedOrganizerIDs = Set<UUID>()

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
            case .old: return AppText.text(.filesNotChangedForAtLeastSixMonths)
            }
        }
    }

    enum SizeFilter: String, CaseIterable, Identifiable {
        case all
        case mb50
        case mb100
        case mb500

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return AppText.text(.allSizes)
            case .mb50: return AppText.text(.over50Mb)
            case .mb100: return AppText.text(.over100Mb)
            case .mb500: return AppText.text(.over500Mb)
            }
        }

        func matches(size: Int64) -> Bool {
            switch self {
            case .all: return true
            case .mb50: return size >= 50 * 1024 * 1024
            case .mb100: return size >= 100 * 1024 * 1024
            case .mb500: return size >= 500 * 1024 * 1024
            }
        }
    }

    enum TimeFilter: String, CaseIterable, Identifiable {
        case all
        case month1
        case year1

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return AppText.text(.allTimeRanges)
            case .month1: return AppText.text(.olderThanOneMonth)
            case .year1: return AppText.text(.olderThanOneYear)
            }
        }

        func matches(date: Date?) -> Bool {
            guard let date else { return false }
            let now = Date()
            let calendar = Calendar.current
            switch self {
            case .all:
                return true
            case .month1:
                let oneMonthAgo = calendar.date(byAdding: .month, value: -1, to: now) ?? now
                return date < oneMonthAgo
            case .year1:
                let oneYearAgo = calendar.date(byAdding: .year, value: -1, to: now) ?? now
                return date < oneYearAgo
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if isScanning {
                scanningContent
            } else if !scanModel.hasSystemScanAccess {
                permissionContent
            } else if let selectedTab {
                detailContent(for: selectedTab)
            } else {
                overviewCards
            }
        }
        .accessibilityIdentifier("fileOrganizer")
        .onAppear {
            importSharedOrganizerResultsIfNeeded()
        }
        .onChange(of: scanModel.items.map(\.id)) {
            importSharedOrganizerResultsIfNeeded()
        }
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
                Spacer()

                HStack(spacing: 10) {
                    if let scanDuration, !isScanning {
                        Text(AppText.format(.scanCompletedInValueSeconds, scanDuration))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    let buttonTitleKey: AppTextKey = items.isEmpty ? .startScan : .scanAgain
                    Button(AppText.text(buttonTitleKey)) {
                        startScan()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(LumaStyle.cobalt)
                    .disabled(!scanModel.hasSystemScanAccess || isScanning)
                }
            }

            Text(targetURL.path(percentEncoded: false))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 24)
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
                                    Spacer()
                                    Text(AppText.format(.valueFiles, groupItems.count))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(groupSize.formattedBytes)
                                        .font(.system(.caption, design: .monospaced).weight(.semibold))
                                }
                            }
                        }
                    }
                }
                .listStyle(.inset)
                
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
                                    Spacer()
                                    Text(AppText.format(.valueFiles, groupItems.count))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .listStyle(.inset)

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

    private var largeFilesDetailView: some View {
        let tabItems = items(for: .large).filter { sizeFilter.matches(size: $0.size) }

        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(AppText.text(.largeFilesCategory)).font(.subheadline.weight(.semibold))
                Spacer()
                Picker(AppText.text(.allSizes), selection: $sizeFilter) {
                    ForEach(SizeFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 320)
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 12)
            .background(Color.lumaSecondarySurface.opacity(0.4))

            Divider()

            if tabItems.isEmpty {
                emptyStateView(message: AppText.text(.nothingToReviewHere))
            } else {
                List(tabItems) { item in
                    standardFileRow(item: item)
                }
                .listStyle(.inset)

                actionBar(for: tabItems)
            }
        }
    }

    private var oldFilesDetailView: some View {
        let tabItems = items(for: .old).filter { timeFilter.matches(date: $0.modifiedAt) }

        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(AppText.text(.oldFilesCategory)).font(.subheadline.weight(.semibold))
                Spacer()
                Picker(AppText.text(.allTimeRanges), selection: $timeFilter) {
                    ForEach(TimeFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 300)
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 12)
            .background(Color.lumaSecondarySurface.opacity(0.4))

            Divider()

            if tabItems.isEmpty {
                emptyStateView(message: AppText.text(.nothingToReviewHere))
            } else {
                List(tabItems) { item in
                    standardFileRow(item: item)
                }
                .listStyle(.inset)

                actionBar(for: tabItems)
            }
        }
    }

    private func standardFileRow(item: ScanItem) -> some View {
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

    private func actionBar(for currentItems: [ScanItem]) -> some View {
        let selectedInTab = currentItems.filter { selectedIDs.contains($0.id) }
        let selectedBytes = selectedInTab.reduce(0) { $0 + $1.size }

        return HStack(spacing: 14) {
            Button(AppText.format(.allValue, "\(currentItems.count)")) {
                for item in currentItems where item.safety != .protected && !scanModel.settings.isProtected(item.url) {
                    selectedIDs.insert(item.id)
                }
            }
            Button(AppText.text(.cancel)) {
                selectedIDs.subtract(currentItems.map(\.id))
            }
            Text(AppText.format(.valueSelectedValue, selectedInTab.count, selectedBytes.formattedBytes))
                .foregroundStyle(.secondary)
            Spacer()
            Button(AppText.text(.moveToTrash)) {
                showCleanupConfirmation = true
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedInTab.isEmpty)
            .confirmationDialog(AppText.text(.moveSelectedItemsToTrash), isPresented: $showCleanupConfirmation, titleVisibility: .visible) {
                Button(AppText.format(.moveValueItemsToTrash, selectedInTab.count), role: .destructive) {
                    Task {
                        await cleanSelected(selectedItems: selectedInTab)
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
                scanTask?.cancel()
                scanTask = nil
                scanProgressStatus = nil
                isScanning = false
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
                if let homeURL = scanModel.homeURL {
                    targetURL = homeURL
                }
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
        scanTask?.cancel()
        scanTask = Task {
            await runScan()
        }
    }

    private func importSharedOrganizerResultsIfNeeded() {
        guard !isScanning else { return }
        let sharedItems = scanModel.items.filter {
            $0.category.section == .organizer
        }
        let sharedIDs = Set(sharedItems.map(\.id))
        guard !sharedItems.isEmpty,
              sharedIDs != importedSharedOrganizerIDs else {
            return
        }
        items = sharedItems
        importedSharedOrganizerIDs = sharedIDs
        if let homeURL = scanModel.homeURL {
            targetURL = homeURL
        }
    }

    private func runScan() async {
        guard scanModel.hasSystemScanAccess,
              let homeURL = scanModel.homeURL else {
            scanModel.grantSystemAccessWithoutScanning()
            return
        }
        targetURL = homeURL
        isScanning = true
        scanDuration = nil
        scanProgressStatus = nil
        selectedIDs.removeAll()
        let startedAt = Date()
        let scanner = FileScanService()
        let roots = scanModel.authorizedRoots
        let scopedRoots = roots.filter { $0.startAccessingSecurityScopedResource() }
        defer {
            for root in scopedRoots {
                root.stopAccessingSecurityScopedResource()
            }
        }
        do {
            items = try await scanner.scanSingleModule(
                .organizer,
                roots: roots,
                progress: { status in
                    await MainActor.run {
                        scanProgressStatus = status
                    }
                },
                moduleProgress: { _ in }
            )
        } catch is CancellationError {
            scanProgressStatus = nil
            isScanning = false
            return
        } catch {
            items = []
        }
        guard !Task.isCancelled else {
            scanProgressStatus = nil
            isScanning = false
            return
        }
        scanDuration = Date().timeIntervalSince(startedAt)
        scanProgressStatus = nil
        scanTask = nil
        isScanning = false
    }

    private func cleanSelected(selectedItems: [ScanItem]) async {
        let roots = scanModel.authorizedRoots
        let scopedRoots = roots.filter { $0.startAccessingSecurityScopedResource() }
        defer {
            for root in scopedRoots {
                root.stopAccessingSecurityScopedResource()
            }
        }
        let cleaner = CleanupService()
        let outcome = await cleaner.moveToTrash(
            items: selectedItems,
            authorizedRoots: roots,
            protectedRuntimeRoots: [Bundle.main.bundleURL]
        )
        let removedPaths = Set(outcome.removedURLs.map { $0.standardizedFileURL.path })
        items.removeAll { removedPaths.contains($0.url.standardizedFileURL.path) }
        selectedIDs.subtract(selectedItems.map(\.id))
    }
}
