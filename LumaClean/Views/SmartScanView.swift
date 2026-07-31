import SwiftUI

struct SmartScanView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let openSection: (AppSection) -> Void
    @State private var showCleanupConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if scanModel.phase != .scanning || !scanModel.isSmartScanning {
                        pageHeader
                    }
                    if let activeModule {
                        ZStack(alignment: .topLeading) {
                            activeModuleCard(activeModule)
                                .id(activeModule)
                                .transition(.opacity)
                        }
                        .animation(
                            reduceMotion ? nil : .easeOut(duration: 0.14),
                            value: activeModule
                        )
                        compactModuleGrid(excluding: activeModule)
                    } else {
                        resultGrid
                    }
                }
                .padding(.horizontal, LumaStyle.pagePadding)
                .padding(.vertical, 30)
                .frame(maxWidth: 1_180, alignment: .leading)
            }
            actionBar
        }
        .confirmationDialog(AppText.text(.moveSelectedSmartScanItemsToTrash),
            isPresented: $showCleanupConfirmation,
            titleVisibility: .visible
        ) {
            Button(
                AppText.format(.moveValueItemsToTrash, scanModel.selectedItems.count),
                role: .destructive
            ) {
                Task { await scanModel.cleanSelected() }
            }
            .accessibilityIdentifier("smartScanConfirmCleanup")
            Button(AppText.text(.cancel), role: .cancel) { }
        } message: {
            Text(AppText.text(.onlyItemsYouSelectedWillMoveTheyRemainRecoverableInTrash))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("smartScan")
    }

    private var pageHeader: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(headerTitle)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .accessibilityIdentifier(
                        scanModel.phase == .complete
                            ? "smartScan.resultsReady"
                            : "smartScan.headerTitle"
                    )
                Text(headerSubtitle)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 760, alignment: .leading)
                if scanModel.phase == .idle,
                   let daysSinceLastScan {
                    Text(daysSinceLastScan == 0
                        ? AppText.text(.lastSmartScanWasToday)
                        : AppText.format(
                            .lastSmartScanWasValueDaysAgo,
                            daysSinceLastScan
                        ))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LumaStyle.amber)
                }
            }
            Spacer()
        }
    }

    private func activeModuleCard(_ module: SmartScanModule) -> some View {
        let status = scanModel.status(for: module)
        let location = activeScanLocation(fallback: status)
        return VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 18) {
                moduleIcon(module, isActive: true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(statusTitle(status))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text(moduleDescription(module))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(AppText.format(.valueFilesIndexed, scanModel.scanProgressStatus?.filesDiscovered ?? 0))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LumaStyle.violet)
                    .monospacedDigit()
            }

            ProgressView(value: scanModel.scanProgress)
                .tint(LumaStyle.violet)

            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(LumaStyle.violet)
                VStack(alignment: .leading, spacing: 3) {
                    Text(location.name.isEmpty
                         ? AppText.text(.preparingModule)
                         : location.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text(location.path)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                Label(AppText.text(.onDevice), systemImage: "lock.shield")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .background(Color.lumaSecondarySurface.opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous)
                .stroke(LumaStyle.violet.opacity(0.22), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("smartScan.active.\(module.rawValue)")
    }

    private func activeScanLocation(
        fallback status: SmartScanModuleStatus
    ) -> (name: String, path: String) {
        guard let liveStatus = scanModel.scanProgressStatus else {
            return (
                status.currentFileName,
                status.currentContainerPath
            )
        }
        let path = liveStatus.currentContainerPath
        let folderName = URL(
            fileURLWithPath: path,
            isDirectory: true
        ).lastPathComponent
        let currentName = liveStatus.currentFileName
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (
            currentName.isEmpty ? folderName : currentName,
            path
        )
    }

    private func compactModuleGrid(excluding active: SmartScanModule) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
            ForEach(SmartScanModule.allCases.filter { $0 != active }) { module in
                moduleCard(module, compact: true)
            }
        }
    }

    private var resultGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
            ForEach(SmartScanModule.allCases) { module in
                moduleCard(module, compact: false)
            }
        }
    }

    private func moduleCard(_ module: SmartScanModule, compact: Bool) -> some View {
        let status = scanModel.status(for: module)
        let isSelectable = module.supportsAutomaticSelection
            && status.itemCount > 0
            && scanModel.items(in: module).contains(where: { $0.safety == .safe })

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                moduleIcon(module, isActive: status.phase == .scanning)
                Text(module.title)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)
                Spacer()
                if isSelectable, status.phase != .scanning {
                    Button { scanModel.toggleModuleSelection(module) } label: {
                        Image(systemName: scanModel.isModuleSelected(module)
                              ? "checkmark.square.fill"
                              : "square")
                            .font(.title3)
                            .foregroundStyle(LumaStyle.cobalt)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        AppText.format(.toggleValueRecommendations, module.title)
                    )
                } else {
                    phaseSymbol(status.phase)
                }
            }

            Text(statusSummary(status))
                .font(.subheadline.weight(.bold))
                .foregroundStyle(summaryColor(status.phase))
                .lineLimit(1)

            Spacer(minLength: 0)

            if status.phase == .scanning {
                ProgressView()
                    .controlSize(.small)
            } else if scanModel.hasResults || status.phase == .needsReview || status.phase == .complete {
                HStack(alignment: .center) {
                    Text(reviewHint(status))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    Button(AppText.text(.review)) { openSection(module.section) }
                        .disabled(status.itemCount == 0)
                        .controlSize(.small)
                }
            }
        }
        .padding(14)
        .frame(height: 135)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color.lumaSecondarySurface.opacity(status.phase == .scanning ? 0.9 : 0.65))
        .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous)
                .stroke(borderColor(status.phase), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("smartScan.module.\(module.rawValue)")
    }

    private var actionBar: some View {
        let selectedCount = scanModel.selectedItems.count
        let selectedBytes = scanModel.selectedItems.reduce(0) { $0 + $1.size }

        return HStack(spacing: 14) {
            Spacer()

            if scanModel.hasResults && scanModel.phase != .scanning {
                Button {
                    scanModel.startScan()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text(AppText.text(.reScan))
                    }
                }
                .buttonStyle(SecondaryActionButtonStyle())
                .disabled(scanModel.phase == .cleaning)
            }

            Button {
                performPrimaryAction()
            } label: {
                VStack(spacing: 2) {
                    Text(actionTitle)
                        .font(.system(size: 14, weight: .bold))
                    if scanModel.hasResults && selectedCount > 0 {
                        Text(AppText.format(.valueSelectedValue, selectedCount, selectedBytes.formattedBytes))
                            .font(.system(size: 11, weight: .medium))
                            .opacity(0.9)
                    }
                }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(isPrimaryActionDisabled)
            .accessibilityIdentifier("smartScan.primaryAction")
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 14)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    private var activeModule: SmartScanModule? {
        guard scanModel.phase == .scanning, scanModel.isSmartScanning else { return nil }
        return scanModel.moduleStatuses.first(where: {
            $0.phase == .scanning
        })?.module ?? scanModel.moduleStatuses.last?.module
    }

    private var headerTitle: String {
        switch scanModel.phase {
        case .scanning: return AppText.text(.smartScanIsCheckingEveryCoreModule)
        case .complete: return AppText.text(.yourRecommendationsAreReady)
        case .cleaning: return AppText.text(.applyingSelectedRecommendations)
        case .failed: return AppText.text(.smartScanNeedsAttention)
        case .idle: return AppText.text(.oneScanFiveFocusedReviews)
        }
    }

    private var headerSubtitle: String {
        switch scanModel.phase {
        case .scanning:
            return AppText.text(.eachModuleReportsItsResultAsSoonAsItFinishesYouCanStopSafelyAtAnyTime)
        case .complete:
            return AppText.text(.reviewEachModuleAdjustTheSafeRecommendationsThenProcessOnlyWhatYouSelected)
        case .cleaning:
            return AppText.text(.selectedFilesAreMovingToTrashAndRemainRecoverable)
        case .failed(let message):
            return message
        case .idle:
            return scanModel.hasSystemScanAccess
                ? AppText.text(.cleanupSecurityStartupApplicationsAndFileClutterRunTogetherWithoutRemovingAnythingAutomatically)
                : AppText.text(.systemScanAccessRequired)
        }
    }

    private var scanDuration: TimeInterval {
        max(0, scanModel.summary.finishedAt.timeIntervalSince(scanModel.summary.startedAt))
    }

    private var daysSinceLastScan: Int? {
        guard let date = scanModel.history.scans.first?.date else {
            return nil
        }
        let calendar = Calendar.current
        return max(
            0,
            calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: date),
                to: calendar.startOfDay(for: .now)
            ).day ?? 0
        )
    }

    private var actionTitle: String {
        switch scanModel.phase {
        case .scanning: return AppText.text(.stopScan)
        case .complete: return AppText.text(.processSelected)
        case .cleaning: return AppText.text(.processing)
        case .failed: return AppText.text(.tryAgain)
        case .idle: return AppText.text(.startSmartScan)
        }
    }

    private var isPrimaryActionDisabled: Bool {
        switch scanModel.phase {
        case .scanning:
            return false
        case .complete:
            return scanModel.selectedItems.isEmpty
        case .cleaning:
            return true
        case .failed:
            return false
        case .idle:
            return !scanModel.hasSystemScanAccess
        }
    }

    private var actionSummary: String {
        if scanModel.phase == .scanning {
            return AppText.format(.percentComplete, Int(scanModel.scanProgress * 100))
        }
        if scanModel.hasResults {
            return AppText.format(.valueSelectedValue,
                scanModel.selectedItems.count,
                scanModel.selectedBytes.formattedBytes
            )
        }
        return AppText.text(.onDeviceAnalysis)
    }

    private var actionDetail: String {
        if scanModel.hasResults {
            return AppText.text(.personalFilesAppsStartupItemsAndSimilarImagesAreNeverSelectedAutomatically)
        }
        return scanModel.hasSystemScanAccess
            ? AppText.text(.noFilenamesOrFileContentsLeaveThisMac)
            : AppText.text(.systemScanAccessDescription)
    }

    private func performPrimaryAction() {
        switch scanModel.phase {
        case .scanning:
            scanModel.cancelScan()
        case .complete:
            if !scanModel.selectedItems.isEmpty {
                showCleanupConfirmation = true
            }
        case .cleaning:
            break
        case .failed, .idle:
            scanModel.startScan()
        }
    }

    private func moduleIcon(_ module: SmartScanModule, isActive: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(moduleColor(module).opacity(isActive ? 0.18 : 0.11))
            Image(systemName: module.symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(moduleColor(module))
        }
        .frame(width: 42, height: 42)
    }

    @ViewBuilder
    private func phaseSymbol(_ phase: SmartScanModulePhase) -> some View {
        switch phase {
        case .waiting:
            Image(systemName: "circle.dotted").foregroundStyle(.secondary)
        case .scanning:
            ProgressView().controlSize(.small)
        case .complete:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(LumaStyle.jade)
        case .needsReview:
            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(LumaStyle.amber)
        case .failed:
            Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
        }
    }

    private func statusTitle(_ status: SmartScanModuleStatus) -> String {
        switch status.module {
        case .cleanup: return AppText.text(.findingCleanupOpportunities2)
        case .security: return AppText.text(.reviewingLocalSecuritySignals2)
        case .startup: return AppText.text(.checkingStartupAndBackgroundItems)
        case .applications: return AppText.text(.readingApplicationsAndUpdateSources)
        case .updater: return AppText.text(.scanForOutdatedApplications)
        case .organizer: return AppText.text(.comparingLargeOldDuplicateAndSimilarFiles)
        }
    }

    private func statusSummary(_ status: SmartScanModuleStatus) -> String {
        switch status.phase {
        case .waiting:
            return AppText.text(.waiting)
        case .scanning:
            return AppText.text(.scanning)
        case .complete:
            if status.itemCount == 0 {
                return status.module == .security
                    ? AppText.text(.noLocalRisksFound)
                    : AppText.text(.nothingToReview)
            }
            return AppText.format(.valueItemsValue, status.itemCount, status.bytes.formattedBytes)
        case .needsReview:
            return AppText.format(.valueItemsValue, status.itemCount, status.bytes.formattedBytes)
        case .failed:
            return AppText.text(.couldNotComplete)
        }
    }

    private func reviewHint(_ status: SmartScanModuleStatus) -> String {
        if status.itemCount == 0 { return AppText.text(.noActionNeeded) }
        if status.module.supportsAutomaticSelection {
            return AppText.text(.lowRiskItemsCanBeSelectedTogether)
        }
        return AppText.text(.individualReviewRequired)
    }

    private func moduleDescription(_ module: SmartScanModule) -> String {
        switch module {
        case .cleanup:
            return AppText.text(.cachesLogsDownloadsMailAttachmentsAndDeveloperData)
        case .security:
            return AppText.text(.quarantinedDownloadsBrowserExtensionsAndLocalPrivacyDataNotAFullAntivirusEngine)
        case .startup:
            return AppText.text(.loginItemsAndBackgroundComponentsThatCanAffectStartup)
        case .applications:
            return AppText.text(.installedApplicationsVersionSourcesAndAssociatedLeftovers)
        case .updater:
            return AppText.text(.appUpdaterDescription)
        case .organizer:
            return AppText.text(.largeOldByteIdenticalAndVisuallySimilarPersonalFiles)
        }
    }

    private func moduleColor(_ module: SmartScanModule) -> Color {
        switch module {
        case .cleanup: return LumaStyle.jade
        case .security: return LumaStyle.violet
        case .startup: return LumaStyle.amber
        case .applications: return LumaStyle.cobalt
        case .updater: return LumaStyle.cobalt
        case .organizer: return .secondary
        }
    }

    private func summaryColor(_ phase: SmartScanModulePhase) -> Color {
        switch phase {
        case .needsReview: return LumaStyle.amber
        case .failed: return .red
        case .scanning: return LumaStyle.violet
        default: return .primary
        }
    }

    private func borderColor(_ phase: SmartScanModulePhase) -> Color {
        switch phase {
        case .scanning: return LumaStyle.violet.opacity(0.35)
        case .needsReview: return LumaStyle.amber.opacity(0.25)
        case .failed: return Color.red.opacity(0.3)
        default: return Color.primary.opacity(0.07)
        }
    }
}
