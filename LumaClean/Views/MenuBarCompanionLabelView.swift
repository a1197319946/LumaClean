import AppKit
import Combine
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
        HStack(spacing: 9) {
            if settings.showCpuInMenuBar {
                metricBlock(
                    title: .menuBarCpuLabel,
                    value: monitor.metrics.cpuUsagePercent
                )
            }
            if settings.showRamInMenuBar {
                metricBlock(
                    title: .menuBarRamLabel,
                    value: monitor.metrics.ramUsagePercent
                )
            }
            if settings.showDiskInMenuBar {
                metricBlock(
                    title: .menuBarDiskLabel,
                    value: diskPercent
                )
            }
            if settings.showNetInMenuBar {
                networkBlock
            }
            if !hasVisibleMetrics {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
            }
        }
        .frame(width: 199, height: 22, alignment: .leading)
        .layoutPriority(1)
        .onAppear {
            monitor.startMonitoring()
        }
        .onDisappear {
            monitor.stopMonitoring()
        }
    }

    private func metricBlock(
        title: AppTextKey,
        value: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: -2) {
            Text(AppText.text(title))
                .font(.system(size: 7.5, weight: .medium, design: .rounded))
            Text(AppText.format(.wholePercentValue, value))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
        }
        .monospacedDigit()
        .lineLimit(1)
        .frame(width: 36, alignment: .leading)
    }

    private var networkBlock: some View {
        HStack(spacing: 5) {
            VStack(spacing: 4) {
                Circle()
                    .fill(Color.red)
                    .frame(width: 6, height: 6)
                Circle()
                    .fill(Color.primary)
                    .frame(width: 6, height: 6)
            }
            VStack(alignment: .leading, spacing: -2) {
                Text(formatSpeed(monitor.metrics.downloadBytesPerSec))
                Text(formatSpeed(monitor.metrics.uploadBytesPerSec))
            }
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
        }
        .frame(width: 64, alignment: .leading)
    }

    private var hasVisibleMetrics: Bool {
        settings.showCpuInMenuBar
            || settings.showRamInMenuBar
            || settings.showDiskInMenuBar
            || settings.showNetInMenuBar
    }

    private var diskPercent: Double {
        guard monitor.metrics.diskTotalBytes > 0 else { return 0 }
        let used = Double(monitor.metrics.diskTotalBytes - monitor.metrics.diskFreeBytes)
        return (used / Double(monitor.metrics.diskTotalBytes)) * 100
    }

    private func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_000_000 {
            return AppText.format(.megabytesPerSecondValue, bytesPerSec / 1_000_000)
        } else {
            return AppText.format(.kilobytesPerSecondValue, bytesPerSec / 1_024)
        }
    }
}

@MainActor
final class MenuBarCompanionController: NSObject, ObservableObject {
    private let settings: SettingsStore
    private let monitor: SystemMonitorService
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?
    private var cancellables = Set<AnyCancellable>()

    convenience init(settings: SettingsStore) {
        self.init(settings: settings, monitor: .shared)
    }

    init(
        settings: SettingsStore,
        monitor: SystemMonitorService
    ) {
        self.settings = settings
        self.monitor = monitor
        super.init()
    }

    func activate() {
        guard statusItem == nil else {
            updateVisibility(settings.showMenuBarCompanion)
            return
        }

        let item = NSStatusBar.system.statusItem(withLength: 199)
        guard let button = item.button else { return }

        let labelView = MenuBarPassthroughHostingView(
            rootView: MenuBarCompanionLabelView(
                settings: settings,
                monitor: monitor
            )
        )
        labelView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(labelView)
        NSLayoutConstraint.activate([
            labelView.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            labelView.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            labelView.topAnchor.constraint(equalTo: button.topAnchor),
            labelView.bottomAnchor.constraint(equalTo: button.bottomAnchor)
        ])
        button.target = self
        button.action = #selector(togglePopover(_:))
        button.sendAction(on: [.leftMouseUp])
        button.toolTip = AppText.text(.menuBarCompanion)

        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: MenuBarCompanionView(monitor: monitor)
        )

        statusItem = item
        settings.$showMenuBarCompanion
            .removeDuplicates()
            .sink { [weak self] isVisible in
                self?.updateVisibility(isVisible)
            }
            .store(in: &cancellables)
        updateVisibility(settings.showMenuBarCompanion)
    }

    private func updateVisibility(_ isVisible: Bool) {
        statusItem?.isVisible = isVisible
        if isVisible {
            monitor.startMonitoring()
        } else {
            popover.performClose(nil)
            monitor.stopMonitoring()
        }
    }

    @objc
    private func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(
                relativeTo: sender.bounds,
                of: sender,
                preferredEdge: .minY
            )
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}

private final class MenuBarPassthroughHostingView<Content: View>:
    NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}
