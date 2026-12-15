import Darwin
import Foundation

public struct ProcessUsage: Sendable, Identifiable {
    public let id: pid_t
    public let name: String
    public let bytes: UInt64

    public init(id: pid_t, name: String, bytes: UInt64) {
        self.id = id
        self.name = name
        self.bytes = bytes
    }

    // Read names only for the five largest readable processes of this user.
    public static func largest() -> [Self] {
        let type = UInt32(PROC_UID_ONLY)
        let uid = getuid()
        let size = proc_listpids(type, uid, nil, 0)
        guard size > 0 else { return [] }
        let stride = MemoryLayout<pid_t>.stride
        var pids = [pid_t](repeating: 0, count: Int(size) / stride + 64)
        let bytes = pids.withUnsafeMutableBytes { buffer in
            proc_listpids(type, uid, buffer.baseAddress, Int32(buffer.count))
        }
        guard bytes > 0 else { return [] }
        var top: [(pid: pid_t, footprint: UInt64)] = []
        for pid in pids.prefix(Int(bytes) / stride) where pid > 0 {
            if Task.isCancelled { return [] }
            var usage = rusage_info_v2()
            let result = withUnsafeMutablePointer(to: &usage) { pointer in
                pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                    proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
                }
            }
            guard result == 0, usage.ri_phys_footprint > 0 else { continue }
            if top.count == 5, usage.ri_phys_footprint <= top[4].footprint { continue }
            top.append((pid, usage.ri_phys_footprint))
            top.sort { $0.footprint > $1.footprint }
            if top.count > 5 { top.removeLast() }
        }
        return top.compactMap { pid, footprint in
            var name = [UInt8](repeating: 0, count: 1024)
            let length = name.withUnsafeMutableBytes {
                proc_name(pid, $0.baseAddress, UInt32($0.count))
            }
            guard length > 0 else { return nil }
            return Self(id: pid, name: String(decoding: name.prefix(Int(length)), as: UTF8.self), bytes: footprint)
        }
    }
}
