import SwiftUI

struct RootView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var spaceMap: SpaceMapViewModel
    @State private var selection: AppSection? = .overview
    @State private var didBootstrap = false

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .navigationSplitViewColumnWidth(min: 215, ideal: LumaStyle.sidebarWidth, max: 260)
        } detail: {
            VStack(spacing: 0) {
                if let progress = scanModel.cleanupProgress {
                    CleanupProgressView(progress: progress)
                        .transition(.move(edge: .top).combined(with: .opacity))
                } else if let progress = scanModel.scanProgressStatus,
                          scanModel.phase == .scanning,
                          selection != .smartScan {
                    ScanProgressView(progress: progress)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                destination
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.lumaCanvas)
        }
        .navigationSplitViewStyle(.balanced)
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
    private var destination: some View {
        switch selection ?? .overview {
        case .overview:
            OverviewView { selection = .smartScan }
        case .smartScan:
            SmartScanView { selection = $0 }
        case .cleanupCenter:
            CleanupCenterView()
        case .security:
            ItemListView(
                title: AppText.text(.securityReview),
                categories: ScanCategory.allCases.filter { $0.section == .security }
            )
        case .startup:
            StartupManagerView()
        case .applications:
            ApplicationManagementView()
        case .updater:
            AppUpdaterView()
        case .extensions:
            ExtensionsView()
        case .organizer:
            FileOrganizerView()
        case .spaceMap:
            SpaceMapView()
        case .activity:
            HistoryView()
        case .upgrade:
            PaywallView()
        case .settings:
            SettingsView()
        }
    }
}
