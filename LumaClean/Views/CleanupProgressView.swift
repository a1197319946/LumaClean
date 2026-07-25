import SwiftUI

struct CleanupProgressView: View {
    let progress: CleanupProgress

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(LumaStyle.cobalt.opacity(0.13))
                ProgressView()
                    .controlSize(.small)
                    .tint(LumaStyle.cobalt)
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(AppText.text(.cleaningInProgress)).font(.headline)
                    Text(AppText.text(.filesStayRecoverableInTrash))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: progress.fractionCompleted)
                    .tint(LumaStyle.cobalt)
                    .frame(maxWidth: 330)
            }

            if let active = progress.activeItems.first {
                VStack(alignment: .leading, spacing: 2) {
                    Text(active.displayName)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Text(active.containerPath)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .frame(maxWidth: 330, alignment: .leading)
            }

            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(AppText.format(.valueOfValue, progress.completedItems, progress.totalItems))
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                Text(AppText.format(.valueReclaimed, progress.reclaimedBytes.formattedBytes))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if progress.failedItems > 0 {
                Label(
                    AppText.format(.valueFailed, progress.failedItems),
                    systemImage: "exclamationmark.circle.fill"
                )
                .font(.caption)
                .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 11)
        .background(Color.lumaSecondarySurface.opacity(0.72))
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("cleanupProgress")
    }
}
