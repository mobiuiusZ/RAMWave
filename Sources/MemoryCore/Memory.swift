import Darwin
import Foundation

public enum Pressure: Equatable, Sendable {
    case normal, warning, critical, unknown

    // This sysctl returns the user-space dispatch mask, not the internal VM enum.
    public init(mask: Int32?) {
        switch mask {
        case 1: self = .normal
        case 2: self = .warning
        case 4: self = .critical
        default: self = .unknown
        }
    }
}

public struct Memory: Sendable {
    public let total: UInt64
    public let app: UInt64
    public let wired: UInt64
    public let compressed: UInt64
    public let cached: UInt64
    public let free: UInt64
    public let swap: UInt64?
    public let pressure: Pressure

    public init(total: UInt64, app: UInt64, wired: UInt64, compressed: UInt64,
                cached: UInt64, free: UInt64, swap: UInt64?, pressure: Pressure) {
        self.total = total
        self.app = app
        self.wired = wired
        self.compressed = compressed
        self.cached = cached
        self.free = free
        self.swap = swap
        self.pressure = pressure
    }

    public var used: UInt64 { min(total, app + wired + compressed) }
    public var ratio: Double { total > 0 ? Double(used) / Double(total) : 0 }
    public var percent: Int { Int((ratio * 100).rounded()) }
}

extension Memory {
    init(stats: vm_statistics64, page: UInt64, total: UInt64, swap: UInt64?, pressure: Pressure) {
        let anonymous = UInt64(stats.internal_page_count)
        let reclaimable = min(anonymous, UInt64(stats.purgeable_count))
        // Speculative pages also occur among file-backed pages. Count only truly idle pages here.
        let freePages = UInt64(stats.free_count) - min(UInt64(stats.speculative_count), UInt64(stats.free_count))
        self.init(
            total: total,
            app: (anonymous - reclaimable) * page,
            wired: UInt64(stats.wire_count) * page,
            compressed: UInt64(stats.compressor_page_count) * page,
            cached: (UInt64(stats.external_page_count) + reclaimable) * page,
            free: freePages * page,
            swap: swap, pressure: pressure
        )
    }

    public static func sample() -> Memory? {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var stats = vm_statistics64()
        let capacity = MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.stride
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        var usage = xsw_usage()
        var length = MemoryLayout<xsw_usage>.size
        let hasSwap = sysctlbyname("vm.swapusage", &usage, &length, nil, 0) == 0
        var mask: Int32 = 0
        length = MemoryLayout<Int32>.size
        let hasPressure = sysctlbyname("kern.memorystatus_vm_pressure_level", &mask, &length, nil, 0) == 0
        return Memory(stats: stats, page: UInt64(getpagesize()), total: ProcessInfo.processInfo.physicalMemory,
                      swap: hasSwap ? usage.xsu_used : nil, pressure: Pressure(mask: hasPressure ? mask : nil))
    }
}

public struct Point: Sendable, Equatable {
    public let time: TimeInterval
    public let value: Double

    public init(time: TimeInterval, value: Double) {
        self.time = time
        self.value = value
    }
}

public struct History: Sendable {
    public static let duration: TimeInterval = 300
    public private(set) var points: [Point] = []

    public init() {}

    public mutating func record(_ ratio: Double, at time: TimeInterval) {
        if let last = points.last {
            if time < last.time { points.removeAll(keepingCapacity: true) }
            else if time - last.time < 1 { points.removeLast() }
        }
        points.removeAll { time - $0.time > Self.duration }
        points.append(Point(time: time, value: min(1, max(0, ratio))))
    }
}
