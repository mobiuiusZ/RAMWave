import AppKit
import MemoryCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let monitor = Monitor()
    private let popover = NSPopover()
    private var item: NSStatusItem!
    private var timer: Timer?
    private var lastTitle: String?
    private var lastTint: Pressure?
    private var lastHint: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        item.button?.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        popover.behavior = .transient
        popover.delegate = self
        monitor.close = { [weak self] in self?.popover.performClose(nil) }
        monitor.onChange = { [weak self] in
            self?.schedule()
            self?.renderStatus()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil
        )
        refresh()
        schedule()
        if !UserDefaults.standard.bool(forKey: "didShowWelcome") {
            UserDefaults.standard.set(true, forKey: "didShowWelcome")
            DispatchQueue.main.async { [weak self] in self?.present() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        present()
        return true
    }

    private func schedule() {
        let interval = TimeInterval(monitor.preferences.seconds)
        guard timer?.timeInterval != interval else { return }
        timer?.invalidate()
        let next = Timer(timeInterval: interval, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
        next.fireDate = Date(timeIntervalSinceNow: interval)
        next.tolerance = interval * 0.1
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    @objc private func refresh() {
        monitor.sample()
        renderStatus()
    }

    private func renderStatus() {
        guard let button = item.button else { return }
        let options = monitor.preferences
        let language = options.language
        guard let memory = monitor.memory else {
            lastTitle = nil
            lastHint = nil
            button.image = nil
            button.title = "—"
            button.toolTip = language("Memory unavailable", "内存数据暂不可用")
            button.setAccessibilityLabel(button.toolTip)
            return
        }
        let title = options.display.title(memory, language: language)
        let tint = options.color && memory.pressure != .unknown ? memory.pressure : nil
        if title != lastTitle || tint != lastTint {
            var attributes: [NSAttributedString.Key: Any] = [:]
            if let tint { attributes[.foregroundColor] = tint.tint }
            button.attributedTitle = NSAttributedString(string: title, attributes: attributes)
            lastTitle = title
            lastTint = tint
        }
        if options.display == .graph {
            button.imagePosition = .imageLeading
            button.image = graph()
        } else if button.image != nil {
            button.image = nil
            button.imagePosition = .noImage
        }
        let capacity = Units.gigabytes(memory.used) + " / " + Units.total(memory.total) + " GB"
        let pressure = language("Pressure", "内存压力") + " · " + memory.pressure.label(language)
        let hint = "\(capacity) (\(memory.percent)%)   \(pressure)"
        if hint != lastHint {
            button.toolTip = hint
            button.setAccessibilityLabel("MemoryBar, " + hint)
            lastHint = hint
        }
    }

    private func graph() -> NSImage {
        let points = monitor.history.points.suffix(10)
        let image = NSImage(size: NSSize(width: 24, height: 14), flipped: false) { _ in
            NSColor.black.setFill()
            for (index, point) in points.enumerated() {
                let x = CGFloat(10 - points.count + index) * 2.4
                NSRect(x: x, y: 1, width: 1.6, height: max(1, point.value * 12)).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    @objc private func togglePanel() {
        if popover.isShown { popover.performClose(nil) } else { present() }
    }

    private func present() {
        guard !popover.isShown, let button = item?.button, button.window != nil else { return }
        refresh()
        let controller = NSHostingController(rootView: Panel(monitor: monitor))
        controller.sizingOptions = [.preferredContentSize]
        popover.contentViewController = controller
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func popoverDidClose(_ notification: Notification) {
        monitor.show(.usage)
        popover.contentViewController = nil
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if monitor.page == .settings { monitor.refreshLogin() }
    }
}
