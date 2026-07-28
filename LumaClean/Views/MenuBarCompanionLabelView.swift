import SwiftUI

@MainActor
struct MenuBarCompanionLabelView: View {
    @ObservedObject private var monitor: SystemMonitorService
    @ObservedObject private var settings: SettingsStore

    init(settings: SettingsStore) {
        self.init(settings: settings, monitor: .shared)
    }

    init(settings: SettingsStore, monitor: SystemMonitorService) {
        _settings = ObservedObject(wrappedValue: settings)
        _monitor = ObservedObject(wrappedValue: monitor)
    }

    var body: some View {
        HStack(spacing: 7) {
            if settings.showCpuInMenuBar {
                HStack(spacing: 3) {
                    Image(systemName: "cpu")
                    Text(AppText.format(.menuBarCpuValue, monitor.metrics.cpuUsagePercent))
                }
            }
            if settings.showRamInMenuBar {
                HStack(spacing: 3) {
                    Image(systemName: "memorychip")
                    Text(AppText.format(.menuBarRamValue, monitor.metrics.ramUsagePercent))
                }
            }
            if settings.showDiskInMenuBar {
                HStack(spacing: 3) {
                    Image(systemName: "internaldrive")
                    Text(AppText.format(.menuBarDiskValue, diskPercent))
                }
            }
            if settings.showNetInMenuBar {
                HStack(spacing: 3) {
                    Text(AppText.format(
                        .menuBarNetworkValue,
                        formatCompact(monitor.metrics.downloadBytesPerSec),
                        formatCompact(monitor.metrics.uploadBytesPerSec)
                    ))
                }
            }
            if !settings.showCpuInMenuBar
                && !settings.showRamInMenuBar
                && !settings.showDiskInMenuBar
                && !settings.showNetInMenuBar {
                Image(systemName: "sparkles")
            }
        }
        .font(.system(size: 11, weight: .bold, design: .rounded))
        .onAppear {
            monitor.startMonitoring()
        }
        .onDisappear {
            monitor.stopMonitoring()
        }
    }

    private var diskPercent: Double {
        guard monitor.metrics.diskTotalBytes > 0 else { return 0 }
        let used = Double(monitor.metrics.diskTotalBytes - monitor.metrics.diskFreeBytes)
        return (used / Double(monitor.metrics.diskTotalBytes)) * 100
    }

    private func formatCompact(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_000_000 {
            return AppText.format(.compactMegabytesValue, bytesPerSec / 1_000_000)
        } else {
            return AppText.format(.compactKilobytesValue, bytesPerSec / 1_024)
        }
    }
}
