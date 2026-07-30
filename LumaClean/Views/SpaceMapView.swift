import SwiftUI

struct SpaceMapView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var spaceMap: SpaceMapViewModel
    @State private var confirmCleanup = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
            if !spaceMap.selectedItems.isEmpty {
                bottomBar
            }
        }
        .alert(AppText.text(.spaceMap), isPresented: Binding(
            get: { spaceMap.cleanupMessage != nil },
            set: { if !$0 { spaceMap.cleanupMessage = nil } }
        )) {
            Button(AppText.text(.done), role: .cancel) { spaceMap.cleanupMessage = nil }
        } message: {
            Text(spaceMap.cleanupMessage ?? "")
        }
        .accessibilityIdentifier("spaceMap")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 7) {
                    Text(AppText.text(.spaceMap))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text(AppText.text(.seeHiddenFilesAndLargeFoldersThenDrillDownBeforeDecidingWhatBelongsInTrash))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if spaceMap.history.count > 1 {
                    Button(AppText.text(.back)) { spaceMap.goBack() }
                }
                if let scanDuration = spaceMap.scanDuration,
                   spaceMap.phase != .scanning {
                    Text(AppText.format(.scanCompletedInValueSeconds, scanDuration))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                locationMenu
                Button(AppText.text(.startSpaceMapScan)) {
                    startDefaultScan()
                }
                .buttonStyle(.borderedProminent)
                .tint(LumaStyle.cobalt)
                .disabled(spaceMap.phase == .scanning)
            }
            Text(spaceMap.currentURL?.path(percentEncoded: false) ?? AppText.text(.macintoshHd))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 28)
    }

    private var locationMenu: some View {
        Menu {
            Button {
                spaceMap.selectStartupDisk()
            } label: {
                Label(AppText.text(.macintoshHd), systemImage: "internaldrive.fill")
            }
            Divider()
            Button {
                spaceMap.chooseFolder()
            } label: {
                Label(AppText.text(.chooseAFolderToScan), systemImage: "folder.fill")
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: spaceMap.scanTargetURL.path == "/"
                    ? "internaldrive.fill"
                    : "folder.fill")
                Text(spaceMap.scanTargetURL.path == "/"
                    ? AppText.text(.macintoshHd)
                    : spaceMap.scanTargetURL.lastPathComponent)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(minWidth: 150, alignment: .leading)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(spaceMap.phase == .scanning)
    }

    @ViewBuilder
    private var content: some View {
        switch spaceMap.phase {
        case .idle:
            ContentUnavailableView {
                Label(AppText.text(.spaceMap), systemImage: "folder.badge.plus")
            } description: {
                Text(AppText.text(.spaceMapNotScannedYet))
            } actions: {
                Button(AppText.text(.startSpaceMapScan)) {
                    startDefaultScan()
                }
                .buttonStyle(.borderedProminent)
                .tint(LumaStyle.cobalt)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 48)
        case .scanning:
            VStack(spacing: 16) {
                ProgressView(value: spaceMap.progress)
                    .frame(width: 360)
                    .tint(LumaStyle.violet)
                Text(AppText.text(.measuringFolders)).font(.title3.weight(.semibold))
                Text(AppText.text(.thisCanTakeLongerForFoldersWithManyNestedFiles))
                    .foregroundStyle(.secondary)
                Button(AppText.text(.cancel)) { spaceMap.cancel() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 60)
        case .failed(let message):
            ContentUnavailableView(AppText.text(.spaceMapCouldNotReadThisFolder),
                systemImage: "exclamationmark.triangle",
                description: Text(message)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 48)
        case .complete:
            if spaceMap.items.isEmpty {
                ContentUnavailableView(AppText.text(.thisFolderIsEmpty),
                    systemImage: "folder",
                    description: Text(AppText.text(.thereAreNoVisibleOrHiddenItemsToMap))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 48)
            } else {
                results
            }
        }
    }

    private var results: some View {
        HSplitView {
            List(spaceMap.items) { item in
                HStack(spacing: 12) {
                    Button { spaceMap.toggle(item) } label: {
                        Image(systemName: spaceMap.selectedPaths.contains(item.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(spaceMap.selectedPaths.contains(item.id) ? LumaStyle.cobalt : .secondary)
                    }
                    .buttonStyle(.plain)
                    Image(systemName: item.symbol)
                        .foregroundStyle(item.isHidden ? LumaStyle.amber : LumaStyle.cobalt)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name).font(.headline).lineLimit(1)
                        if item.isHidden {
                            Text(AppText.text(.hiddenItem)).font(.caption2).foregroundStyle(LumaStyle.amber)
                        }
                    }
                    Spacer()
                    Text(item.size.formattedBytes)
                        .font(.system(.body, design: .monospaced).weight(.semibold))
                    if item.isDirectory {
                        Button { spaceMap.drillInto(item) } label: {
                            Image(systemName: "chevron.right")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(AppText.format(.openValue, item.name))
                    }
                }
                .padding(.vertical, 7)
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .frame(minWidth: 460, idealWidth: 520)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(AppText.text(.relativeSize))
                        .font(.title2.weight(.bold))
                    ForEach(spaceMap.items.prefix(12)) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.name).lineLimit(1)
                                Spacer()
                                Text(item.size.formattedBytes)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            GeometryReader { proxy in
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(item.isHidden ? LumaStyle.amber : LumaStyle.cobalt)
                                    .frame(width: proxy.size.width * relativeWidth(item))
                            }
                            .frame(height: 8)
                        }
                    }
                }
                .padding(28)
            }
            .frame(minWidth: 280, idealWidth: 320, maxWidth: 360)
        }
    }

    private var bottomBar: some View {
        HStack {
            Text(AppText.format(.valueSelectedValue,
                spaceMap.selectedItems.count,
                spaceMap.selectedBytes.formattedBytes
            ))
            .foregroundStyle(.secondary)
            Spacer()
            Button(AppText.text(.moveToTrash)) { confirmCleanup = true }
                .buttonStyle(PrimaryActionButtonStyle())
                .disabled(spaceMap.selectedItems.isEmpty)
                .confirmationDialog(AppText.text(.moveSelectedSpaceMapItemsToTrash),
                    isPresented: $confirmCleanup,
                    titleVisibility: .visible
                ) {
                    Button(AppText.text(.moveToTrash), role: .destructive) {
                        Task { await spaceMap.moveSelectedToTrash() }
                    }
                    Button(AppText.text(.cancel), role: .cancel) { }
                } message: {
                    Text(AppText.text(.nothingIsPermanentlyDeletedProtectedPathsRemainBlocked))
                }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
    }

    private func relativeWidth(_ item: SpaceMapItem) -> CGFloat {
        let largest = Double(max(1, spaceMap.items.first?.size ?? 1))
        return max(0.025, min(1, Double(item.size) / largest))
    }

    private func startDefaultScan() {
        let target = spaceMap.scanTargetURL
        if target.path == "/" {
            if !scanModel.hasSystemScanAccess {
                scanModel.grantSystemAccessWithoutScanning()
            }
            if let startupDiskURL = scanModel.startupDiskURL {
                spaceMap.selectTarget(
                    startupDiskURL,
                    securityScopeRoot: startupDiskURL
                )
                spaceMap.scan(
                    root: startupDiskURL,
                    securityScopeRoot: startupDiskURL,
                    knownRestrictedItems: scanModel.items.filter {
                        FastDirectorySizer.isPrivacyRestrictedContainerData($0.url)
                    }
                )
            }
        } else {
            spaceMap.scan(
                root: target,
                knownRestrictedItems: scanModel.items.filter {
                    CleanupPathPolicy.isSameOrDescendant($0.url, of: target)
                        && FastDirectorySizer.isPrivacyRestrictedContainerData($0.url)
                }
            )
        }
    }
}
