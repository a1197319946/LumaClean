import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @State private var confirmClear = false

    private var cleanupTotal: Int64 {
        scanModel.history.records.reduce(0) { $0 + $1.bytesReclaimed }
    }

    private var activity: [ActivityEntry] {
        let scans = scanModel.history.scans.map(ActivityEntry.scan)
        let cleanups = scanModel.history.records.map(ActivityEntry.cleanup)
        return (scans + cleanups).sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(AppText.text(.activity))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .accessibilityIdentifier("activity")
                        Text(AppText.text(.aPrivateTotalsOnlyHistoryOfSmartScansAndCompletedCleanups))
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !activity.isEmpty {
                        Button(AppText.text(.clearActivity), role: .destructive) { confirmClear = true }
                    }
                }

                HStack(spacing: 12) {
                    metric(
                        title: AppText.text(.smartScans),
                        value: "\(scanModel.history.scans.count)",
                        symbol: "sparkles"
                    )
                    metric(
                        title: AppText.text(.cleanups),
                        value: "\(scanModel.history.records.count)",
                        symbol: "trash"
                    )
                    metric(
                        title: AppText.text(.reclaimed),
                        value: cleanupTotal.formattedBytes,
                        symbol: "externaldrive.badge.checkmark"
                    )
                }
                maintenanceCard
            }
            .padding(.horizontal, 36)
            .padding(.top, 28)
            .padding(.bottom, 24)

            Divider()

            if activity.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 44))
                        .foregroundStyle(.secondary)
                    Text(AppText.text(.noActivityYet))
                        .font(.title3.weight(.semibold))
                    Text(AppText.text(.completedSmartScansAndCleanupsWillAppearHereWithoutStoringFilenamesOrPaths))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 60)
            } else {
                List(activity) { entry in
                    activityRow(entry)
                        .padding(.vertical, 8)
                }
                .listStyle(.inset)
            }
        }
        .confirmationDialog(AppText.text(.clearLocalActivityHistory), isPresented: $confirmClear) {
            Button(AppText.text(.clearActivity), role: .destructive) { scanModel.history.clear() }
            Button(AppText.text(.cancel), role: .cancel) { }
        } message: {
            Text(AppText.text(.thisRemovesScanAndCleanupSummariesFromThisMac))
        }
        .accessibilityIdentifier("activity")
    }

    private func metric(title: String, value: String, symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(LumaStyle.violet)
                .frame(width: 32, height: 32)
                .background(LumaStyle.violet.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
            }
            Spacer(minLength: 8)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color.lumaSecondarySurface.opacity(0.62))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var maintenanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppText.text(.runSelectedMaintenance))
                .font(.headline)
            HStack(spacing: 12) {
                ForEach(MaintenanceTaskType.allCases) { task in
                    Button {} label: {
                        HStack(spacing: 6) {
                            Image(systemName: "wrench.and.screwdriver")
                            Text(AppText.text(task.titleKey))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.bordered)
                    .disabled(true)
                }
            }
            Text(AppText.text(.maintenanceRequiresAPrivilegedHelperAndIsUnavailableInThisAppStoreBuild))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color.lumaSecondarySurface)
        .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
    }

    @ViewBuilder
    private func activityRow(_ entry: ActivityEntry) -> some View {
        switch entry {
        case .scan(let record):
            HStack(spacing: 16) {
                activityIcon("sparkles", color: LumaStyle.violet)
                VStack(alignment: .leading, spacing: 4) {
                    Text(AppText.text(.smartScanCompleted))
                        .font(.headline)
                    Text(AppText.format(.valueFilesCheckedValueRecommendationsValueSec,
                        record.filesScanned,
                        record.recommendationCount,
                        record.duration
                    ))
                    .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(record.recommendationBytes.formattedBytes)
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                    Text(record.date, format: .dateTime.year().month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

        case .cleanup(let record):
            HStack(spacing: 16) {
                activityIcon("checkmark.circle.fill", color: LumaStyle.jade)
                VStack(alignment: .leading, spacing: 4) {
                    Text(AppText.text(.cleanupCompleted))
                        .font(.headline)
                    Text(AppText.format(.valueItemsMovedToTrash, record.itemCount))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(record.bytesReclaimed.formattedBytes)
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                    Text(record.date, format: .dateTime.year().month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func activityIcon(_ symbol: String, color: Color) -> some View {
        Image(systemName: symbol)
            .font(.title3)
            .foregroundStyle(color)
            .frame(width: 38, height: 38)
            .background(color.opacity(0.1), in: Circle())
    }
}

private enum ActivityEntry: Identifiable {
    case scan(ScanActivityRecord)
    case cleanup(CleanupRecord)

    var id: String {
        switch self {
        case .scan(let record): return "scan-\(record.id)"
        case .cleanup(let record): return "cleanup-\(record.id)"
        }
    }

    var date: Date {
        switch self {
        case .scan(let record): return record.date
        case .cleanup(let record): return record.date
        }
    }
}
