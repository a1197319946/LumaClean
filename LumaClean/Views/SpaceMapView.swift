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
            if spaceMap.phase == .complete && !spaceMap.items.isEmpty {
                Divider()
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
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppText.text(.spaceMap))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text(AppText.text(.seeHiddenFilesAndLargeFoldersThenDrillDownBeforeDecidingWhatBelongsInTrash))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                HStack(spacing: 6) {
                    Image(systemName: "folder.fill")
                        .font(.caption)
                        .foregroundStyle(LumaStyle.cobalt)
                    Text(spaceMap.currentURL?.path(percentEncoded: false) ?? AppText.text(.macintoshHd))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.lumaSecondarySurface)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .padding(.top, 2)
            }
            Spacer()
            
            HStack(spacing: 10) {
                if spaceMap.history.count > 1 {
                    Button {
                        spaceMap.goBack()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text(AppText.text(.back))
                        }
                    }
                    .buttonStyle(SecondaryActionButtonStyle())
                }
                locationMenu
            }
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 20)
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
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(Color.lumaSecondarySurface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(spaceMap.phase == .scanning)
    }

    @ViewBuilder
    private var content: some View {
        switch spaceMap.phase {
        case .idle:
            UnifiedNotScannedView(
                title: AppText.text(.spaceMap),
                description: AppText.text(.drillIntoFolderStorageUsage),
                icon: "circle.hexagongrid",
                accentColor: LumaStyle.cobalt,
                onStartScan: { startDefaultScan() }
            )
        case .scanning:
            UnifiedModuleScanningView(
                module: nil,
                progressStatus: nil,
                fractionCompleted: spaceMap.progress,
                onCancel: { spaceMap.cancel() }
            )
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
        HStack(spacing: 0) {
            List(spaceMap.items) { item in
                HStack(spacing: 14) {
                    Button { spaceMap.toggle(item) } label: {
                        Image(systemName: spaceMap.selectedPaths.contains(item.id) ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 18))
                            .foregroundStyle(spaceMap.selectedPaths.contains(item.id) ? LumaStyle.cobalt : Color.secondary)
                    }
                    .buttonStyle(.plain)
                    
                    Image(systemName: item.symbol)
                        .font(.system(size: 18))
                        .foregroundStyle(item.isHidden ? LumaStyle.amber : LumaStyle.cobalt)
                        .frame(width: 24)
                        
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                        if item.isHidden {
                            Text(AppText.text(.hiddenItem))
                                .font(.system(size: 10, weight: .medium))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(LumaStyle.amber.opacity(0.12), in: Capsule())
                                .foregroundStyle(LumaStyle.amber)
                        }
                    }
                    Spacer()
                    Text(item.size.formattedBytes)
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.primary)
                        .frame(minWidth: 85, alignment: .trailing)
                        
                    if item.isDirectory {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.secondary.opacity(0.6))
                    } else {
                        Color.clear.frame(width: 12)
                    }
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
                .onTapGesture {
                    if item.isDirectory {
                        spaceMap.drillInto(item)
                    } else {
                        spaceMap.toggle(item)
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .frame(maxWidth: .infinity)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(AppText.text(.relativeSize))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.primary)
                    
                    ForEach(spaceMap.items.prefix(12)) { item in
                        relativeSizeRow(item)
                    }
                }
                .padding(20)
                .background(Color.lumaSecondarySurface.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
                .padding(20)
            }
            .frame(width: 320)
        }
    }

    private func relativeSizeRow(_ item: SpaceMapItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.name)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                Spacer()
                Text(item.size.formattedBytes)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.06))
                    .frame(height: 6)
                GeometryReader { proxy in
                    Capsule()
                        .fill(item.isHidden ? LumaStyle.amber : LumaStyle.cobalt)
                        .frame(width: max(6, proxy.size.width * relativeWidth(item)), height: 6)
                }
                .frame(height: 6)
            }
        }
    }

    private var bottomBar: some View {
        let selectedCount = spaceMap.selectedItems.count
        let selectedBytes = spaceMap.selectedBytes

        return HStack(spacing: 12) {
            Spacer()
            
            Button {
                startDefaultScan()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(AppText.text(.scanAgain))
                }
            }
            .buttonStyle(SecondaryActionButtonStyle())
            .disabled(spaceMap.phase == .scanning)

            Button {
                confirmCleanup = true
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

    private func startDefaultScan() {
        spaceMap.scan(root: spaceMap.scanTargetURL)
    }

    private func relativeWidth(_ item: SpaceMapItem) -> CGFloat {
        guard let maxBytes = spaceMap.items.map(\.size).max(), maxBytes > 0 else { return 0 }
        return CGFloat(item.size) / CGFloat(maxBytes)
    }
}
