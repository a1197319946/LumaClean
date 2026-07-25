import SwiftUI

struct OverviewView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    let openSmartScan: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                pageHeader
                if scanModel.hasResults {
                    healthSummary
                    StorageRibbonView()
                    moduleSnapshot
                    recentActivity
                } else {
                    welcomeState
                }
            }
            .padding(.horizontal, LumaStyle.pagePadding)
            .padding(.vertical, 30)
            .frame(maxWidth: 1_180, alignment: .leading)
        }
        .accessibilityIdentifier("overview")
    }

    private var pageHeader: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 7) {
                Text(AppText.text(.overview))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text(AppText.text(.aPassiveViewOfStorageHealthRecentScanResultsAndCleanupActivity))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(AppText.text(.openSmartScan)) { openSmartScan() }
                .buttonStyle(.borderedProminent)
        }
    }

    private var healthSummary: some View {
        HStack(alignment: .center, spacing: 28) {
            ZStack {
                Circle()
                    .stroke(Color.lumaSecondarySurface, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: storageHealthProgress)
                    .stroke(
                        storageHealthColor,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                Image(systemName: storageHealthSymbol)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(storageHealthColor)
            }
            .frame(width: 104, height: 104)

            VStack(alignment: .leading, spacing: 7) {
                Text(AppText.text(.macStorageHealth))
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text(storageHealthTitle)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                Text(AppText.format(.lastSmartScanCheckedValueFilesInValue,
                    scanModel.summary.filesScanned,
                    scanModel.summary.rootName
                ))
                .foregroundStyle(.secondary)
            }

            Spacer()
            metric(
                value: scanModel.summary.reclaimableBytes.formattedBytes,
                label: AppText.text(.foundForReview),
                color: LumaStyle.cobalt
            )
            metric(
                value: scanModel.summary.safeBytes.formattedBytes,
                label: AppText.text(.lowRisk),
                color: LumaStyle.jade
            )
            metric(
                value: "\(scanModel.history.records.count)",
                label: AppText.text(.completedCleanups),
                color: LumaStyle.violet
            )
        }
        .padding(.vertical, 24)
        .overlay(alignment: .top) { Divider() }
        .overlay(alignment: .bottom) { Divider() }
    }

    private var moduleSnapshot: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(AppText.text(.smartScanSnapshot))
                    .font(.title2.weight(.bold))
                Spacer()
                Text(scanModel.summary.finishedAt, format: .dateTime.year().month().day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 12)], spacing: 12) {
                ForEach(SmartScanModule.allCases) { module in
                    let status = scanModel.status(for: module)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: module.symbol)
                                .foregroundStyle(moduleColor(module))
                            Text(module.title).font(.headline)
                            Spacer()
                            Image(systemName: status.itemCount == 0
                                  ? "checkmark.circle.fill"
                                  : "chevron.right.circle")
                                .foregroundStyle(status.itemCount == 0 ? LumaStyle.jade : .secondary)
                        }
                        Text(status.itemCount == 0
                             ? AppText.text(.noActionNeeded)
                             : AppText.format(.valueItemsValue, status.itemCount, status.bytes.formattedBytes))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .background(Color.lumaSecondarySurface.opacity(0.65))
                    .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
                }
            }
        }
    }

    private var recentActivity: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppText.text(.recentActivity))
                .font(.title2.weight(.bold))
            if let record = scanModel.history.records.first {
                HStack(spacing: 14) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(LumaStyle.jade)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(AppText.format(
                            .valueReclaimed,
                            record.bytesReclaimed.formattedBytes
                        ))
                        .font(.headline)
                        Text(record.date, format: .dateTime.year().month().day().hour().minute())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(AppText.format(.valueItemsMovedToTrash, record.itemCount))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 10)
            } else {
                Text(AppText.text(.noCleanupHasBeenCompletedYetOverviewNeverStoresFilenames))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var welcomeState: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(AppText.text(.storageHealthAppearsAfterYourFirstSmartScan))
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .frame(maxWidth: 760, alignment: .leading)
            Text(AppText.text(.smartScanIsTheSinglePlaceThatRunsCleanupSecurityStartupApplicationAndFileClutterAnalysisOverview))
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 760, alignment: .leading)
            Button(AppText.text(.openSmartScan)) { openSmartScan() }
                .buttonStyle(PrimaryActionButtonStyle())
            Label(AppText.text(.onDeviceExplainedReversible), systemImage: "checkmark.shield")
                .foregroundStyle(LumaStyle.jade)
        }
        .padding(.vertical, 54)
    }

    private func metric(value: String, label: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 120, alignment: .leading)
    }

    private var storageHealthProgress: Double {
        guard scanModel.volumeTotalBytes > 0 else { return 0 }
        return min(1, max(0, Double(scanModel.volumeFreeBytes) / Double(scanModel.volumeTotalBytes)))
    }

    private var storageHealthTitle: String {
        switch storageHealthProgress {
        case 0.25...: return AppText.text(.good)
        case 0.12...: return AppText.text(.needsAttention)
        default: return AppText.text(.lowStorage)
        }
    }

    private var storageHealthSymbol: String {
        storageHealthProgress >= 0.25 ? "checkmark" : "exclamationmark"
    }

    private var storageHealthColor: Color {
        switch storageHealthProgress {
        case 0.25...: return LumaStyle.jade
        case 0.12...: return LumaStyle.amber
        default: return .red
        }
    }

    private func moduleColor(_ module: SmartScanModule) -> Color {
        switch module {
        case .cleanup: return LumaStyle.jade
        case .security: return LumaStyle.violet
        case .startup: return LumaStyle.amber
        case .applications: return LumaStyle.cobalt
        case .organizer: return .secondary
        }
    }
}

private struct StorageRibbonView: View {
    @EnvironmentObject private var scanModel: ScanViewModel

    private var used: Int64 {
        max(0, scanModel.volumeTotalBytes - scanModel.volumeFreeBytes)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(scanModel.rootURL?.lastPathComponent ?? AppText.text(.macintoshHd))
                        .font(.headline)
                    Text(AppText.format(.valueUsedOfValue,
                        used.formattedBytes,
                        scanModel.volumeTotalBytes.formattedBytes
                    ))
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Text(AppText.format(.valueAvailable, scanModel.volumeFreeBytes.formattedBytes))
                    .foregroundStyle(.secondary)
            }

            GeometryReader { proxy in
                let total = Double(max(1, scanModel.volumeTotalBytes))
                HStack(spacing: 1) {
                    segment(
                        width: proxy.size.width
                            * Double(max(0, used - scanModel.summary.reclaimableBytes))
                            / total,
                        color: LumaStyle.cobalt
                    )
                    segment(
                        width: proxy.size.width * Double(scanModel.summary.safeBytes) / total,
                        color: LumaStyle.jade
                    )
                    segment(
                        width: proxy.size.width * Double(scanModel.summary.reviewBytes) / total,
                        color: LumaStyle.amber
                    )
                    segment(
                        width: proxy.size.width * Double(scanModel.volumeFreeBytes) / total,
                        color: Color.lumaSecondarySurface
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .frame(height: 42)

            HStack(spacing: 24) {
                legend(
                    AppText.text(.used),
                    color: LumaStyle.cobalt,
                    value: max(0, used - scanModel.summary.reclaimableBytes)
                )
                legend(
                    AppText.text(.lowRisk),
                    color: LumaStyle.jade,
                    value: scanModel.summary.safeBytes
                )
                legend(
                    AppText.text(.review),
                    color: LumaStyle.amber,
                    value: scanModel.summary.reviewBytes
                )
                legend(
                    AppText.text(.available),
                    color: .secondary,
                    value: scanModel.volumeFreeBytes
                )
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func segment(width: CGFloat, color: Color) -> some View {
        Rectangle().fill(color).frame(width: max(0, width))
    }

    private func legend(_ title: String, color: Color, value: Int64) -> some View {
        HStack(spacing: 7) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title)
            Text(value.formattedBytes).fontWeight(.semibold)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}
