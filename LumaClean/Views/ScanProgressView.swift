import SwiftUI

struct ScanProgressView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    let progress: ScanProgressStatus

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(LumaStyle.violet.opacity(0.14))
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LumaStyle.violet)
                    .symbolEffect(.pulse)
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(progress.stage.title).font(.headline)
                    Text(AppText.text(.separator))
                    Text(AppText.text(.onDevice))
                    Text(AppText.text(.separator))
                    Text(AppText.format(.valueFiles, progress.filesDiscovered))
                        .monospacedDigit()
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                ProgressView(value: progress.fractionCompleted)
                    .tint(LumaStyle.violet)
                    .frame(maxWidth: 330)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(progress.currentFileName)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Text(progress.currentContainerPath)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: 360, alignment: .leading)

            Spacer()
            if let total = progress.totalStageItems, total > 0 {
                Text(AppText.format(.valueOfValue, progress.completedStageItems, total))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Button(AppText.text(.cancel)) { scanModel.cancelScan() }
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 11)
        .background(Color.lumaSecondarySurface.opacity(0.72))
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scanProgress")
    }
}
