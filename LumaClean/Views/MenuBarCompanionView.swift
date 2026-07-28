import SwiftUI

enum CompanionTab: String, CaseIterable, Identifiable {
    case cpu
    case ram
    case disk
    case battery
    case net

    var id: String { rawValue }

    var titleKey: AppTextKey {
        switch self {
        case .cpu: return .cpuUsage
        case .ram: return .ramUsage
        case .disk: return .macintoshHd
        case .battery: return .batteryStatus
        case .net: return .networkSpeed
        }
    }

    var icon: String {
        switch self {
        case .cpu: return "cpu"
        case .ram: return "memorychip"
        case .disk: return "internaldrive"
        case .battery: return "battery.75percent"
        case .net: return "network"
        }
    }

    var color: Color {
        switch self {
        case .cpu: return LumaStyle.violet
        case .ram: return LumaStyle.cobalt
        case .disk: return LumaStyle.amber
        case .battery: return LumaStyle.jade
        case .net: return LumaStyle.jade
        }
    }
}

@MainActor
struct MenuBarCompanionView: View {
    @ObservedObject private var monitor: SystemMonitorService
    @State private var selectedTab: CompanionTab = .cpu

    init() {
        self.init(monitor: .shared)
    }

    init(monitor: SystemMonitorService) {
        _monitor = ObservedObject(wrappedValue: monitor)
    }

    var body: some View {
        VStack(spacing: 12) {
            headerBar

            tabSelector

            Divider()

            detailPanel
        }
        .padding(14)
        .frame(width: 360)
        .background(Color.lumaSecondarySurface)
        .onAppear {
            monitor.setPopoverVisible(true)
        }
        .onDisappear {
            monitor.setPopoverVisible(false)
        }
    }

    private var headerBar: some View {
        HStack {
            Label(AppText.text(.menuBarCompanion), systemImage: "sparkles")
                .font(.headline.weight(.bold))
            Spacer()
        }
    }

    private var tabSelector: some View {
        HStack(spacing: 8) {
            tabButton(.cpu, value: AppText.format(.wholePercentValue, monitor.metrics.cpuUsagePercent))
            tabButton(.ram, value: AppText.format(.wholePercentValue, monitor.metrics.ramUsagePercent))
            tabButton(.disk, value: AppText.format(.wholePercentValue, diskPercent))
            tabButton(
                .battery,
                value: monitor.metrics.batteryPercent.map {
                    AppText.format(.wholePercentValue, Double($0))
                } ?? AppText.text(.notAvailable)
            )
            tabButton(.net, value: compactSpeed(monitor.metrics.downloadBytesPerSec))
        }
    }

    private func tabButton(_ tab: CompanionTab, value: String) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selectedTab == tab ? .white : tab.color)
                Text(value)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(selectedTab == tab ? .white : .primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(selectedTab == tab ? tab.color : Color.lumaSecondarySurface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var detailPanel: some View {
        switch selectedTab {
        case .cpu: cpuDetail
        case .ram: ramDetail
        case .disk: diskDetail
        case .battery: batteryDetail
        case .net: netDetail
        }
    }

    private var cpuDetail: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(AppText.text(.cpuLoad)).font(.subheadline.weight(.bold))
                Spacer()
                Text(AppText.format(.decimalPercentValue, monitor.metrics.cpuUsagePercent))
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundStyle(LumaStyle.violet)
            }

            ProgressView(value: min(1.0, monitor.metrics.cpuUsagePercent / 100.0))
                .tint(LumaStyle.violet)

            HStack {
                statColumn(
                    title: AppText.text(.userUsage),
                    value: AppText.format(.decimalPercentValue, monitor.metrics.userCpuPercent)
                )
                Spacer()
                statColumn(
                    title: AppText.text(.systemUsage),
                    value: AppText.format(.decimalPercentValue, monitor.metrics.systemCpuPercent)
                )
                Spacer()
                statColumn(
                    title: AppText.text(.idleUsage),
                    value: AppText.format(.decimalPercentValue, monitor.metrics.idleCpuPercent)
                )
            }

            processListHeader
            ForEach(monitor.metrics.topCpuProcesses) { process in
                processRow(
                    name: process.name,
                    detail: AppText.format(.processCpuValue, process.cpuPercent),
                    icon: "cpu.fill"
                )
            }
        }
    }

    private var ramDetail: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(AppText.text(.memoryDetails)).font(.subheadline.weight(.bold))
                Spacer()
                Text(AppText.format(.decimalPercentValue, monitor.metrics.ramUsagePercent))
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundStyle(LumaStyle.cobalt)
            }

            ProgressView(value: min(1.0, monitor.metrics.ramUsagePercent / 100.0))
                .tint(LumaStyle.cobalt)

            VStack(spacing: 4) {
                HStack {
                    Text(AppText.text(.appMemory)).font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                    Text(monitor.metrics.appMemoryBytes.formattedBytes).font(.caption2.weight(.medium))
                }
                HStack {
                    Text(AppText.text(.wiredMemory)).font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                    Text(monitor.metrics.wiredMemoryBytes.formattedBytes).font(.caption2.weight(.medium))
                }
                HStack {
                    Text(AppText.text(.compressedMemory)).font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                    Text(monitor.metrics.compressedMemoryBytes.formattedBytes).font(.caption2.weight(.medium))
                }
            }

            processListHeader
            ForEach(monitor.metrics.topRamProcesses) { process in
                processRow(
                    name: process.name,
                    detail: process.memoryBytes.formattedBytes,
                    icon: "memorychip.fill"
                )
            }
        }
    }

    private var diskDetail: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(AppText.text(.macintoshHd)).font(.subheadline.weight(.bold))
                Spacer()
                Text(AppText.format(.valueOfValueUsed,
                    (monitor.metrics.diskTotalBytes - monitor.metrics.diskFreeBytes).formattedBytes,
                    monitor.metrics.diskTotalBytes.formattedBytes
                ))
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            }

            let used = Double(max(0, monitor.metrics.diskTotalBytes - monitor.metrics.diskFreeBytes))
            let total = Double(max(1, monitor.metrics.diskTotalBytes))
            ProgressView(value: min(1.0, used / total))
                .tint(LumaStyle.amber)

            statColumn(
                title: AppText.text(.diskReadWrite),
                value: AppText.format(
                    .diskReadWriteValue,
                    Int64(monitor.metrics.diskReadBytesPerSec).formattedBytes,
                    Int64(monitor.metrics.diskWriteBytesPerSec).formattedBytes
                )
            )
        }
    }

    private var batteryDetail: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(AppText.text(.batteryStatus))
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text(batteryPercentText)
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundStyle(LumaStyle.jade)
            }

            ProgressView(value: Double(monitor.metrics.batteryPercent ?? 0) / 100)
                .tint(LumaStyle.jade)

            HStack {
                statColumn(
                    title: AppText.text(.powerSource),
                    value: batteryPowerSourceText
                )
                Spacer()
                statColumn(
                    title: AppText.text(.batteryLevel),
                    value: batteryPercentText
                )
            }
        }
    }

    private var netDetail: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(AppText.text(.networkTraffic)).font(.subheadline.weight(.bold))
                Spacer()
                Text(monitor.metrics.networkInterfaceName ?? AppText.text(.notAvailable))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(AppText.text(.downloadSpeed))
                        .font(.caption2)
                        .foregroundStyle(LumaStyle.jade)
                    Text(AppText.format(
                        .speedPerSecondValue,
                        Int64(monitor.metrics.downloadBytesPerSec).formattedBytes
                    ))
                        .font(.system(.body, design: .monospaced).weight(.bold))
                }
                Spacer()
                VStack(alignment: .leading, spacing: 2) {
                    Text(AppText.text(.uploadSpeed))
                        .font(.caption2)
                        .foregroundStyle(LumaStyle.cobalt)
                    Text(AppText.format(
                        .speedPerSecondValue,
                        Int64(monitor.metrics.uploadBytesPerSec).formattedBytes
                    ))
                        .font(.system(.body, design: .monospaced).weight(.bold))
                }
            }

            VStack(spacing: 4) {
                HStack {
                    Text(AppText.text(.networkInterface))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(monitor.metrics.networkInterfaceName ?? AppText.text(.notAvailable))
                        .font(.caption2.weight(.medium))
                }
                HStack {
                    Text(AppText.text(.localAddress))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(monitor.metrics.localIPAddress ?? AppText.text(.notAvailable))
                        .font(.caption2.weight(.medium))
                }
            }
        }
    }

    private var processListHeader: some View {
        HStack {
            Text(AppText.text(.topProcesses))
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.top, 4)
    }

    private func processRow(name: String, detail: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Text(name)
                .font(.caption)
                .lineLimit(1)
            Spacer()
            Text(detail)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.lumaSecondarySurface)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private func statColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.caption.weight(.bold))
        }
    }

    private var diskPercent: Double {
        let total = monitor.metrics.diskTotalBytes
        guard total > 0 else { return 0 }
        return Double(total - monitor.metrics.diskFreeBytes) / Double(total) * 100
    }

    private var batteryPercentText: String {
        guard let percentage = monitor.metrics.batteryPercent else {
            return AppText.text(.notAvailable)
        }
        return AppText.format(.wholePercentValue, Double(percentage))
    }

    private var batteryPowerSourceText: String {
        guard let isCharging = monitor.metrics.isCharging else {
            return AppText.text(.notAvailable)
        }
        return AppText.text(isCharging ? .charging : .batteryPower)
    }

    private func compactSpeed(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond >= 1_000_000 {
            return AppText.format(.megabytesPerSecondValue, bytesPerSecond / 1_000_000)
        }
        return AppText.format(.kilobytesPerSecondValue, bytesPerSecond / 1_024)
    }
}
