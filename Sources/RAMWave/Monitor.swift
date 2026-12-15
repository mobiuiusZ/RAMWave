import AppKit
import MemoryCore
import ServiceManagement
import SwiftUI

@MainActor
final class Monitor: ObservableObject {
    enum Page { case usage, processes, settings }

    @Published var preferences: Preferences
    @Published var page = Page.usage
    @Published var memory: Memory?
    @Published var history = History()
    @Published var processes: [ProcessUsage]?
    @Published var loginStatus = SMAppService.Status.notRegistered
    @Published var loginError: String?

    private var pending: Task<Void, Never>?
    private var revision = 0
    private let defaults: UserDefaults
    let version: String
    private static let settingsKey = "preferences.v2"

    var language: Language { preferences.language }
    var onChange: (() -> Void)?
    var close: (() -> Void)?

    init(defaults: UserDefaults = .standard, version: String? = nil) {
        self.defaults = defaults
        self.version = version ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")
        let saved = defaults.data(forKey: Self.settingsKey)
        preferences = Preferences.restore(saved, upgradingFromChineseVersion: defaults.bool(forKey: "didShowWelcome"))
        if saved == nil {
            defaults.set(try? JSONEncoder().encode(preferences), forKey: Self.settingsKey)
        }
    }

    func update(_ change: (inout Preferences) -> Void) {
        var next = preferences
        change(&next)
        guard next != preferences else { return }
        preferences = next
        defaults.set(try? JSONEncoder().encode(next), forKey: Self.settingsKey)
        onChange?()
    }

    func sample() {
        let reading = Memory.sample()
        if let reading {
            history.record(reading.ratio, at: Date.timeIntervalSinceReferenceDate)
        }
        memory = reading
        if page == .processes { loadProcesses() }
    }

    func show(_ next: Page) {
        revision += 1
        pending?.cancel()
        pending = nil
        processes = nil
        page = next
        if next == .processes { loadProcesses() }
        if next == .settings { refreshLogin() }
    }

    private func loadProcesses() {
        guard pending == nil else { return }
        let generation = revision
        pending = Task { [weak self] in
            let scan = Task.detached(priority: .utility) { ProcessUsage.largest() }
            let rows = await withTaskCancellationHandler {
                await scan.value
            } onCancel: {
                scan.cancel()
            }
            guard !Task.isCancelled, let self, self.revision == generation else { return }
            self.processes = rows
            self.pending = nil
        }
    }

    func refreshLogin() {
        loginStatus = SMAppService.mainApp.status
    }

    func setLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        defer { refreshLogin() }
        do {
            if enabled {
                if service.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                } else if service.status != .enabled {
                    try service.register()
                }
            } else if service.status == .enabled || service.status == .requiresApproval {
                try service.unregister()
            }
        } catch {
            loginError = error.localizedDescription
        }
    }

    func openActivityMonitor() {
        let workspace = NSWorkspace.shared
        let url = workspace.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor")
            ?? URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")
        workspace.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        close?()
    }
}

extension Pressure {
    var tint: NSColor {
        switch self {
        case .normal: .systemGreen
        case .warning: .systemOrange
        case .critical: .systemRed
        case .unknown: .secondaryLabelColor
        }
    }

    func label(_ l: Language) -> String {
        switch self {
        case .normal: l("Normal", "正常")
        case .warning: l("Warning", "偏高")
        case .critical: l("Critical", "紧张")
        case .unknown: l("Unavailable", "未知")
        }
    }
}
