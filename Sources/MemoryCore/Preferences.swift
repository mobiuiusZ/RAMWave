import Foundation

public enum Language: String, CaseIterable, Codable, Sendable {
    case system, chinese, english

    public var isChinese: Bool {
        switch self {
        case .chinese: true
        case .english: false
        case .system:
            Bundle.preferredLocalizations(from: ["en", "zh-Hans"]).first == "zh-Hans"
        }
    }

    public func callAsFunction(_ english: String, _ chinese: String) -> String {
        isChinese ? chinese : english
    }
}

public enum Display: String, CaseIterable, Codable, Sendable {
    case compact, labeled, ram, capacity, fraction, graph

    public func title(_ memory: Memory, language: Language) -> String {
        let percent = "\(memory.percent)%"
        switch self {
        case .compact, .graph: return percent
        case .labeled: return language("Mem ", "内存 ") + percent
        case .ram: return "RAM " + percent
        case .capacity: return Units.gigabytes(memory.used) + " GB"
        case .fraction: return Units.gigabytes(memory.used) + "/" + Units.total(memory.total) + " GB"
        }
    }
}

public enum Units {
    public static let gb: UInt64 = 1 << 30
    public static func gigabytes(_ bytes: UInt64, digits: Int = 1) -> String {
        String(format: "%.*f", digits, Double(bytes) / Double(gb))
    }

    public static func total(_ bytes: UInt64) -> String {
        bytes.isMultiple(of: gb) ? String(bytes / gb) : gigabytes(bytes)
    }

    public static func amount(_ bytes: UInt64?) -> String {
        guard let bytes else { return "—" }
        if bytes == 0 { return "0 MB" }
        if bytes < 1 << 20 { return "<1 MB" }
        if bytes < gb { return String(format: "%.0f MB", Double(bytes) / 1_048_576) }
        return gigabytes(bytes, digits: 2) + " GB"
    }
}

public struct Preferences: Codable, Equatable, Sendable {
    public static let intervals = [2, 5, 10, 30]
    public var seconds = 5
    public var display = Display.labeled
    public var language = Language.system
    public var color = false
    public var trend = true

    public init() {}

    public static func restore(_ data: Data?, upgradingFromChineseVersion: Bool = false) -> Self {
        if data == nil && upgradingFromChineseVersion {
            var migrated = Self()
            migrated.language = .chinese
            return migrated
        }
        guard let data, var value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        if !intervals.contains(value.seconds) { value.seconds = Self().seconds }
        return value
    }
}
