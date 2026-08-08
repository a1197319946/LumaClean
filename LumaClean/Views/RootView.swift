import SwiftUI

struct RootView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var spaceMap: SpaceMapViewModel
    @State private var selection: AppSection? = .smartScan
    @State private var didBootstrap = false

    var body: some View {
        navigationContent
        .accessibilityIdentifier("rootWindow")
        .animation(.easeInOut(duration: 0.22), value: scanModel.cleanupProgress != nil)
        .onAppear {
            guard !didBootstrap else { return }
            didBootstrap = true
            DispatchQueue.main.async {
                scanModel.bootstrap()
            }
        }
        .sheet(isPresented: $scanModel.showUpgrade) {
            PaywallView()
                .frame(width: 780, height: 640)
        }
        .alert(AppText.text(.cleanupFinished), isPresented: Binding(
            get: { scanModel.cleanupOutcome != nil },
            set: { if !$0 { scanModel.cleanupOutcome = nil } }
        )) {
            Button(AppText.text(.done), role: .cancel) { scanModel.cleanupOutcome = nil }
        } message: {
            if let result = scanModel.cleanupOutcome {
                Text(AppText.format(.movedValueItemsToTrashAndReclaimedValueValueItemsCouldNotBeMoved,
                    result.removedURLs.count,
                    result.reclaimedBytes.formattedBytes,
                    result.failures.count
                ))
            }
        }
    }

    @ViewBuilder
    private var navigationContent: some View {
        if #available(macOS 13.0, *) {
            NavigationSplitView {
                SidebarView(selection: $selection)
                    .navigationSplitViewColumnWidth(
                        min: 215,
                        ideal: LumaStyle.sidebarWidth,
                        max: 260
                    )
            } detail: {
                detailContent
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            NavigationView {
                SidebarView(selection: $selection)
                    .frame(minWidth: 215, idealWidth: LumaStyle.sidebarWidth, maxWidth: 260)
                detailContent
            }
            .navigationViewStyle(.columns)
        }
    }

    private var detailContent: some View {
        VStack(spacing: 0) {
            if let progress = scanModel.cleanupProgress {
                CleanupProgressView(progress: progress)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            destination
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.lumaCanvas)
    }

    @ViewBuilder
    private var destination: some View {
        switch selection ?? .smartScan {
        case .smartScan:
            SmartScanView { selection = $0 }
        case .cleanupCenter:
            CleanupCenterView()
        case .security:
            ItemListView(
                title: AppText.text(.securityReview),
                categories: ScanCategory.allCases.filter { $0.section == .security },
                descriptionOverride: AppText.text(.downloadsExtensionsAndLocalPrivacyData)
            )
        case .startup:
            StartupManagerView()
        case .applications:
            ApplicationManagementView()
        case .organizer:
            FileOrganizerView()
        case .spaceMap:
            SpaceMapView()
        case .upgrade:
            PaywallView()
        case .settings:
            SettingsView()
        }
    }
}
