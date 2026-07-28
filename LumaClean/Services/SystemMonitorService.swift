import Combine
import Foundation
import IOKit.ps
import IOKit.storage

struct ProcessItem: Identifiable, Equatable, Sendable {
    let id: pid_t
    let name: String
    let cpuPercent: Double
    let memoryBytes: Int64
}

struct SystemMetrics: Equatable, Sendable {
    var cpuUsagePercent: Double = 0
    var systemCpuPercent: Double = 0
    var userCpuPercent: Double = 0
    var idleCpuPercent: Double = 100

    var ramUsedBytes: Int64 = 0
    var ramTotalBytes: Int64 = 0
    var ramUsagePercent: Double = 0
    var appMemoryBytes: Int64 = 0
    var wiredMemoryBytes: Int64 = 0
    var compressedMemoryBytes: Int64 = 0
    var swapUsedBytes: Int64 = 0

    var diskFreeBytes: Int64 = 0
    var diskTotalBytes: Int64 = 0
    var diskReadBytesPerSec: Double = 0
    var diskWriteBytesPerSec: Double = 0

    var batteryPercent: Int?
    var isCharging: Bool?

    var downloadBytesPerSec: Double = 0
    var uploadBytesPerSec: Double = 0
    var localIPAddress: String?
    var networkInterfaceName: String?

    var topCpuProcesses: [ProcessItem] = []
    var topRamProcesses: [ProcessItem] = []
}

struct SystemCPUTicks: Equatable, Sendable {
    let user: UInt64
    let system: UInt64
    let idle: UInt64
}

struct SystemCPUUsage: Equatable, Sendable {
    let total: Double
    let user: Double
    let system: Double
    let idle: Double

    static let idle = SystemCPUUsage(total: 0, user: 0, system: 0, idle: 100)
}

enum SystemMetricMath {
    static func cpuUsage(previous: SystemCPUTicks?, current: SystemCPUTicks) -> SystemCPUUsage {
        guard let previous,
              current.user >= previous.user,
              current.system >= previous.system,
              current.idle >= previous.idle else {
            return .idle
        }

        let userDelta = current.user - previous.user
        let systemDelta = current.system - previous.system
        let idleDelta = current.idle - previous.idle
        let totalDelta = userDelta + systemDelta + idleDelta
        guard totalDelta > 0 else { return .idle }

        let total = Double(totalDelta)
        let user = Double(userDelta) / total * 100
        let system = Double(systemDelta) / total * 100
        let idle = Double(idleDelta) / total * 100
        return SystemCPUUsage(
            total: user + system,
            user: user,
            system: system,
            idle: idle
        )
    }

    static func rate(previous: UInt64?, current: UInt64, interval: TimeInterval) -> Double {
        guard let previous,
              current >= previous,
              interval > 0 else {
            return 0
        }
        return Double(current - previous) / interval
    }
}

private protocol SystemMetricsSampling: Sendable {
    func reset() async
    func sample(includeProcesses: Bool) async -> SystemMetrics
}

private actor SystemMetricsSampler: SystemMetricsSampling {
    private struct NetworkCounters {
        let receivedBytes: UInt64
        let sentBytes: UInt64
        let localIPAddress: String?
        let interfaceName: String?
    }

    private struct DiskCounters {
        let readBytes: UInt64
        let writtenBytes: UInt64
    }

    private var previousCPUTicks: SystemCPUTicks?
    private var previousNetworkCounters: NetworkCounters?
    private var previousDiskCounters: DiskCounters?
    private var previousRateSampleUptime: TimeInterval?
    private var previousProcessCPUTime: [pid_t: UInt64] = [:]
    private var previousProcessSampleUptime: TimeInterval?

    func reset() {
        previousCPUTicks = nil
        previousNetworkCounters = nil
        previousDiskCounters = nil
        previousRateSampleUptime = nil
        previousProcessCPUTime.removeAll(keepingCapacity: true)
        previousProcessSampleUptime = nil
    }

    func sample(includeProcesses: Bool) -> SystemMetrics {
        let sampleUptime = ProcessInfo.processInfo.systemUptime
        var metrics = SystemMetrics()

        if let currentTicks = getCPUTicks() {
            let usage = SystemMetricMath.cpuUsage(previous: previousCPUTicks, current: currentTicks)
            previousCPUTicks = currentTicks
            metrics.cpuUsagePercent = rounded(usage.total)
            metrics.systemCpuPercent = rounded(usage.system)
            metrics.userCpuPercent = rounded(usage.user)
            metrics.idleCpuPercent = rounded(usage.idle)
        }

        let memory = getMemoryUsage()
        metrics.ramUsedBytes = memory.used
        metrics.ramTotalBytes = memory.total
        metrics.ramUsagePercent = memory.total > 0
            ? rounded(Double(memory.used) / Double(memory.total) * 100)
            : 0
        metrics.appMemoryBytes = memory.app
        metrics.wiredMemoryBytes = memory.wired
        metrics.compressedMemoryBytes = memory.compressed
        metrics.swapUsedBytes = memory.swap

        let diskSpace = getDiskSpace()
        metrics.diskFreeBytes = diskSpace.free
        metrics.diskTotalBytes = diskSpace.total

        let battery = getBatteryStatus()
        metrics.batteryPercent = battery.percent
        metrics.isCharging = battery.isCharging

        let network = getNetworkCounters()
        let disk = getDiskCounters()
        let interval = previousRateSampleUptime.map { sampleUptime - $0 } ?? 0
        metrics.downloadBytesPerSec = SystemMetricMath.rate(
            previous: previousNetworkCounters?.receivedBytes,
            current: network.receivedBytes,
            interval: interval
        )
        metrics.uploadBytesPerSec = SystemMetricMath.rate(
            previous: previousNetworkCounters?.sentBytes,
            current: network.sentBytes,
            interval: interval
        )
        metrics.diskReadBytesPerSec = SystemMetricMath.rate(
            previous: previousDiskCounters?.readBytes,
            current: disk.readBytes,
            interval: interval
        )
        metrics.diskWriteBytesPerSec = SystemMetricMath.rate(
            previous: previousDiskCounters?.writtenBytes,
            current: disk.writtenBytes,
            interval: interval
        )
        metrics.localIPAddress = network.localIPAddress
        metrics.networkInterfaceName = network.interfaceName

        previousNetworkCounters = network
        previousDiskCounters = disk
        previousRateSampleUptime = sampleUptime

        if includeProcesses {
            let processes = getTopProcesses(sampleUptime: sampleUptime)
            metrics.topCpuProcesses = processes.cpu
            metrics.topRamProcesses = processes.ram
        } else {
            previousProcessCPUTime.removeAll(keepingCapacity: true)
            previousProcessSampleUptime = nil
        }

        return metrics
    }

    private func rounded(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }

    private func getCPUTicks() -> SystemCPUTicks? {
        var cpuData = host_cpu_load_info()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size
        )
        let result = withUnsafeMutablePointer(to: &cpuData) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }

        return SystemCPUTicks(
            user: UInt64(cpuData.cpu_ticks.0) + UInt64(cpuData.cpu_ticks.3),
            system: UInt64(cpuData.cpu_ticks.1),
            idle: UInt64(cpuData.cpu_ticks.2)
        )
    }

    private func getMemoryUsage() -> (
        used: Int64,
        total: Int64,
        app: Int64,
        wired: Int64,
        compressed: Int64,
        swap: Int64
    ) {
        let total = Int64(ProcessInfo.processInfo.physicalMemory)
        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size
        )

        let result = withUnsafeMutablePointer(to: &vmStats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else {
            return (0, total, 0, 0, 0, 0)
        }

        let pageSize = Int64(vm_kernel_page_size)
        let app = Int64(vmStats.internal_page_count) * pageSize
        let wired = Int64(vmStats.wire_count) * pageSize
        let compressed = Int64(vmStats.compressor_page_count) * pageSize
        let used = min(total, app + wired + compressed)

        var swapUsage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        let swapResult = sysctlbyname("vm.swapusage", &swapUsage, &size, nil, 0)
        let swap = swapResult == 0 ? Int64(swapUsage.xsu_used) : 0

        return (used, total, app, wired, compressed, swap)
    }

    private func getDiskSpace() -> (free: Int64, total: Int64) {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: "/") else {
            return (0, 0)
        }
        let total = (attributes[.systemSize] as? NSNumber)?.int64Value ?? 0
        let free = (attributes[.systemFreeSize] as? NSNumber)?.int64Value ?? 0
        return (free, total)
    }

    private func getBatteryStatus() -> (percent: Int?, isCharging: Bool?) {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef]
        else {
            return (nil, nil)
        }

        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(snapshot, source)?
                .takeUnretainedValue() as? [String: Any]
            else {
                continue
            }
            let capacity = description[kIOPSCurrentCapacityKey] as? Int
            let charging = description[kIOPSIsChargingKey] as? Bool
            return (capacity, charging)
        }
        return (nil, nil)
    }

    private func getNetworkCounters() -> NetworkCounters {
        var interfaceAddresses: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaceAddresses) == 0,
              let firstAddress = interfaceAddresses
        else {
            return NetworkCounters(
                receivedBytes: 0,
                sentBytes: 0,
                localIPAddress: nil,
                interfaceName: nil
            )
        }
        defer { freeifaddrs(interfaceAddresses) }

        var receivedBytes: UInt64 = 0
        var sentBytes: UInt64 = 0
        var selectedAddress: String?
        var selectedInterface: String?

        for pointer in sequence(first: firstAddress, next: { $0.pointee.ifa_next }) {
            let interface = pointer.pointee
            guard let address = interface.ifa_addr else { continue }

            let flags = Int32(interface.ifa_flags)
            guard (flags & IFF_UP) != 0, (flags & IFF_LOOPBACK) == 0 else { continue }

            let interfaceName = String(cString: interface.ifa_name)
            if address.pointee.sa_family == UInt8(AF_LINK),
               let data = interface.ifa_data {
                let networkData = data.assumingMemoryBound(to: if_data.self)
                receivedBytes += UInt64(networkData.pointee.ifi_ibytes)
                sentBytes += UInt64(networkData.pointee.ifi_obytes)
            }

            guard address.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let result = getnameinfo(
                address,
                socklen_t(address.pointee.sa_len),
                &host,
                socklen_t(host.count),
                nil,
                0,
                NI_NUMERICHOST
            )
            guard result == 0 else { continue }

            if selectedAddress == nil || interfaceName == "en0" {
                selectedAddress = String(cString: host)
                selectedInterface = interfaceName
            }
        }

        return NetworkCounters(
            receivedBytes: receivedBytes,
            sentBytes: sentBytes,
            localIPAddress: selectedAddress,
            interfaceName: selectedInterface
        )
    }

    private func getDiskCounters() -> DiskCounters {
        guard let matching = IOServiceMatching("IOBlockStorageDriver") else {
            return DiskCounters(readBytes: 0, writtenBytes: 0)
        }

        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS
        else {
            return DiskCounters(readBytes: 0, writtenBytes: 0)
        }
        defer { IOObjectRelease(iterator) }

        var totalRead: UInt64 = 0
        var totalWritten: UInt64 = 0
        var service = IOIteratorNext(iterator)
        while service != 0 {
            if let value = IORegistryEntryCreateCFProperty(
                service,
                kIOBlockStorageDriverStatisticsKey as CFString,
                kCFAllocatorDefault,
                0
            )?.takeRetainedValue(),
               let statistics = value as? [String: Any] {
                totalRead += (statistics[kIOBlockStorageDriverStatisticsBytesReadKey] as? NSNumber)?
                    .uint64Value ?? 0
                totalWritten +=
                    (statistics[kIOBlockStorageDriverStatisticsBytesWrittenKey] as? NSNumber)?
                    .uint64Value ?? 0
            }
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }

        return DiskCounters(readBytes: totalRead, writtenBytes: totalWritten)
    }

    private func getTopProcesses(
        sampleUptime: TimeInterval
    ) -> (cpu: [ProcessItem], ram: [ProcessItem]) {
        var pids = [pid_t](repeating: 0, count: 4_096)
        let byteCount = proc_listpids(
            UInt32(PROC_ALL_PIDS),
            0,
            &pids,
            Int32(MemoryLayout<pid_t>.size * pids.count)
        )
        guard byteCount > 0 else { return ([], []) }

        let processCount = Int(byteCount) / MemoryLayout<pid_t>.size
        let interval = previousProcessSampleUptime.map { sampleUptime - $0 } ?? 0
        let maximumCPU = Double(ProcessInfo.processInfo.activeProcessorCount) * 100
        var currentCPUTime: [pid_t: UInt64] = [:]
        var processes: [ProcessItem] = []
        processes.reserveCapacity(processCount)

        for pid in pids.prefix(processCount) where pid > 0 {
            var taskInfo = proc_taskinfo()
            let size = proc_pidinfo(
                pid,
                PROC_PIDTASKINFO,
                0,
                &taskInfo,
                Int32(MemoryLayout<proc_taskinfo>.size)
            )
            guard size == MemoryLayout<proc_taskinfo>.size else { continue }

            var nameBuffer = [CChar](repeating: 0, count: 256)
            proc_name(pid, &nameBuffer, UInt32(nameBuffer.count))
            let name = String(cString: nameBuffer)
            guard !name.isEmpty, name != "kernel_task" else { continue }

            let totalCPUTime = taskInfo.pti_total_user + taskInfo.pti_total_system
            currentCPUTime[pid] = totalCPUTime
            let cpuPercent: Double
            if let previous = previousProcessCPUTime[pid],
               totalCPUTime >= previous,
               interval > 0 {
                let elapsedCPUSeconds = Double(totalCPUTime - previous) / Double(NSEC_PER_SEC)
                cpuPercent = min(maximumCPU, elapsedCPUSeconds / interval * 100)
            } else {
                cpuPercent = 0
            }

            processes.append(ProcessItem(
                id: pid,
                name: name,
                cpuPercent: rounded(cpuPercent),
                memoryBytes: Int64(taskInfo.pti_resident_size)
            ))
        }

        previousProcessCPUTime = currentCPUTime
        previousProcessSampleUptime = sampleUptime

        return (
            Array(processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5)),
            Array(processes.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(5))
        )
    }
}

@MainActor
final class SystemMonitorService: ObservableObject {
    static let shared = SystemMonitorService()

    @Published private(set) var metrics = SystemMetrics()
    @Published private(set) var isPopoverVisible = false

    var isMonitoring: Bool { monitorTask != nil }

    private let sampler: any SystemMetricsSampling
    private let sampleIntervalNanoseconds: UInt64
    private let monitoringEnabled: Bool
    private var monitorTask: Task<Void, Never>?
    private var refreshTask: Task<Void, Never>?

    private static var isTestingEnvironment: Bool {
        #if DEBUG
        return NSClassFromString("XCTestCase") != nil
            || ProcessInfo.processInfo.arguments.contains("--ui-test-fixture")
            || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        #else
        return false
        #endif
    }

    private init(
        sampler: any SystemMetricsSampling = SystemMetricsSampler(),
        sampleIntervalNanoseconds: UInt64 = 2_000_000_000,
        monitoringEnabled: Bool = true
    ) {
        self.sampler = sampler
        self.sampleIntervalNanoseconds = sampleIntervalNanoseconds
        self.monitoringEnabled = monitoringEnabled && !Self.isTestingEnvironment
    }

    func startMonitoring() {
        guard monitoringEnabled, monitorTask == nil else { return }

        monitorTask = Task { [weak self] in
            guard let self else { return }
            await sampler.reset()

            while !Task.isCancelled {
                let includeProcesses = isPopoverVisible
                let newMetrics = await sampler.sample(includeProcesses: includeProcesses)
                guard !Task.isCancelled else { return }
                publish(newMetrics)

                do {
                    try await Task.sleep(nanoseconds: sampleIntervalNanoseconds)
                } catch {
                    return
                }
            }
        }
    }

    func stopMonitoring() {
        monitorTask?.cancel()
        monitorTask = nil
        refreshTask?.cancel()
        refreshTask = nil
        isPopoverVisible = false
    }

    func setPopoverVisible(_ isVisible: Bool) {
        guard isPopoverVisible != isVisible else { return }
        isPopoverVisible = isVisible
        if isVisible {
            requestRefresh(includeProcesses: true)
        }
    }

    func purgeMemoryNow() {
        requestRefresh(includeProcesses: isPopoverVisible)
    }

    private func requestRefresh(includeProcesses: Bool) {
        guard monitoringEnabled else { return }
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            guard let self else { return }
            let newMetrics = await sampler.sample(includeProcesses: includeProcesses)
            guard !Task.isCancelled else { return }
            publish(newMetrics)
        }
    }

    private func publish(_ newMetrics: SystemMetrics) {
        if metrics != newMetrics {
            metrics = newMetrics
        }
    }
}
