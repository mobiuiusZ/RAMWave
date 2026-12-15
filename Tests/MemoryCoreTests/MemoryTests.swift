import XCTest
import Darwin
@testable import MemoryCore

final class MemoryTests: XCTestCase {
    func testPageAccounting() {
        var stats = vm_statistics64()
        stats.internal_page_count = 300
        stats.external_page_count = 125
        stats.purgeable_count = 20
        stats.free_count = 80
        stats.speculative_count = 30
        stats.wire_count = 50
        stats.compressor_page_count = 75
        for page: UInt64 in [4096, 16384] {
            let sample = Memory(stats: stats, page: page, total: 600 * page, swap: nil, pressure: .normal)
            XCTAssertEqual(sample.used, 405 * page)
            XCTAssertEqual(sample.free, 50 * page)
            XCTAssertEqual(sample.cached, 145 * page)
            XCTAssertEqual(sample.percent, 68)
            XCTAssertNil(sample.swap)
        }
    }

    func testCounterSkew() {
        var stats = vm_statistics64()
        stats.purgeable_count = 3
        stats.speculative_count = 4
        stats.wire_count = 9
        let sample = Memory(stats: stats, page: 4096, total: 4096, swap: 0, pressure: .unknown)
        XCTAssertEqual(sample.app, 0)
        XCTAssertEqual(sample.free, 0)
        XCTAssertEqual(sample.ratio, 1)
        XCTAssertEqual(Memory(stats: stats, page: 1, total: 0, swap: nil, pressure: .normal).ratio, 0)
    }

    func testPressureMasks() {
        XCTAssertEqual(Pressure(mask: 1), .normal)
        XCTAssertEqual(Pressure(mask: 2), .warning)
        XCTAssertEqual(Pressure(mask: 4), .critical)
        XCTAssertEqual(Pressure(mask: 3), .unknown)
        XCTAssertEqual(Pressure(mask: nil), .unknown)
    }

    func testRollingWindowAndClockChange() {
        var history = History()
        for second in 0...700 { history.record(0.75, at: Double(second)) }
        XCTAssertEqual(history.points.count, 301)
        XCTAssertEqual(history.points.first?.time, 400)
        history.record(2, at: 700)
        XCTAssertEqual(history.points.last?.value, 1)
        XCTAssertEqual(history.points.count, 301)
        history.record(-1, at: 1001)
        XCTAssertEqual(history.points, [Point(time: 1001, value: 0)])
        history.record(0.5, at: 0)
        XCTAssertEqual(history.points.count, 1)
    }

    func testPreferences() throws {
        var value = Preferences()
        value.display = .graph
        value.language = .chinese
        value.seconds = 30
        value.color = true
        value.trend = false
        XCTAssertEqual(Preferences.restore(try JSONEncoder().encode(value)), value)
        value.seconds = 0
        XCTAssertEqual(Preferences.restore(try JSONEncoder().encode(value)).seconds, 5)
        XCTAssertEqual(Preferences.restore(nil), Preferences())
        XCTAssertEqual(Preferences.restore(Data([1])), Preferences())
    }

    func testUpgradeKeepsChineseAndExistingPreferencesWin() throws {
        let migrated = Preferences.restore(nil, upgradingFromChineseVersion: true)
        XCTAssertEqual(migrated.language, .chinese)
        XCTAssertEqual(migrated.seconds, 5)
        XCTAssertEqual(migrated.display, .labeled)
        let data = try JSONEncoder().encode(Preferences())
        XCTAssertEqual(Preferences.restore(data, upgradingFromChineseVersion: true).language, .system)
    }

    func testFormats() {
        let gb = Units.gb
        let memory = Memory(total: gb * 8, app: gb * 4, wired: gb, compressed: gb,
                            cached: gb, free: gb, swap: nil, pressure: .warning)
        XCTAssertEqual(Display.allCases.map { $0.title(memory, language: .chinese) },
                       ["75%", "内存 75%", "RAM 75%", "6.0 GB", "6.0/8 GB", "75%"])
        XCTAssertEqual(Display.labeled.title(memory, language: .english), "Mem 75%")
        XCTAssertEqual(Units.amount(nil), "—")
        XCTAssertEqual(Units.amount(0), "0 MB")
        XCTAssertEqual(Units.amount(1024), "<1 MB")
        XCTAssertEqual(Units.amount(gb / 2), "512 MB")
        XCTAssertEqual(Units.amount(gb), "1.00 GB")
    }

    func testSystemSample() throws {
        let reading = try XCTUnwrap(Memory.sample())
        XCTAssertEqual(reading.total, ProcessInfo.processInfo.physicalMemory)
        XCTAssertGreaterThan(reading.wired, 0)
        XCTAssertGreaterThan(reading.used, 0)
        XCTAssertLessThanOrEqual(reading.ratio, 1)
    }
}
