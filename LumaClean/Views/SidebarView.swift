import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    @EnvironmentObject private var purchases: PurchaseManager
    @Binding var selection: AppSection?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(AppText.text(.lumaclean))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 20)

            List(selection: $selection) {
                Section(AppText.text(.overview)) {
                    sidebarRow(.overview)
                    sidebarRow(.smartScan)
                }
                Section(AppText.text(.cleanupReview)) {
                    sidebarRow(.cleanupCenter)
                    sidebarRow(.security)
                    sidebarRow(.startup)
                    sidebarRow(.applications)
                    sidebarRow(.organizer)
                    sidebarRow(.updater)
                    sidebarRow(.extensions)
                }
                Section(AppText.text(.storage)) {
                    sidebarRow(.spaceMap)
                }
                Section(AppText.text(.library)) {
                    sidebarRow(.activity)
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)

            Divider()
                .padding(.horizontal, 12)
            VStack(spacing: 2) {
                pinnedSidebarButton(.settings)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 7) {
                Label(AppText.text(.macintoshHd), systemImage: "externaldrive.fill")
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                if scanModel.rootURL != nil {
                    Text(AppText.format(.valueOfValueUsed,
                        max(0, scanModel.volumeTotalBytes - scanModel.volumeFreeBytes).formattedBytes,
                        scanModel.volumeTotalBytes.formattedBytes
                    ))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView(
                        value: Double(max(0, scanModel.volumeTotalBytes - scanModel.volumeFreeBytes)),
                        total: Double(max(1, scanModel.volumeTotalBytes))
                    )
                    .tint(LumaStyle.cobalt)
                }
                if purchases.isPro {
                    Label(AppText.text(.proActive), systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LumaStyle.jade)
                }
            }
            .padding(20)
        }
        .background(Color.lumaSidebar)
    }

    private func sidebarRow(_ section: AppSection) -> some View {
        Label(section.title, systemImage: section.symbol)
            .font(.system(size: 14, weight: selection == section ? .semibold : .regular))
            .padding(.vertical, 5)
            .tag(section)
            .accessibilityIdentifier("sidebar.\(section.rawValue)")
    }

    private func pinnedSidebarButton(_ section: AppSection) -> some View {
        Button {
            selection = section
        } label: {
            Label(section.title, systemImage: section.symbol)
                .font(.system(size: 14, weight: selection == section ? .semibold : .regular))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
                .background(
                    selection == section
                        ? Color.primary.opacity(0.08)
                        : Color.clear,
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("sidebar.\(section.rawValue)")
    }
}
