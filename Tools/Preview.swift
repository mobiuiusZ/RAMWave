// Compile with scripts/preview.sh. This target is excluded from the shipped app.
import AppKit
import MemoryCore
import SwiftUI
import ImageIO
import UniformTypeIdentifiers

@main
struct Preview {
    @MainActor static func main() throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        app.applicationIconImage = NSImage(contentsOfFile: "Resources/MemoryBar.icns")
        let info = try Data(contentsOf: URL(fileURLWithPath: "Resources/Info.plist"))
        let plist = try PropertyListSerialization.propertyList(from: info, format: nil) as? [String: Any]
        let suite = "MemoryBar.Preview." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { throw CocoaError(.fileWriteUnknown) }
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = Monitor(defaults: defaults, version: plist?["CFBundleShortVersionString"] as? String)
        let gb = Units.gb
        for language in [Language.english, .chinese] {
            for mode in ["dark", "light"] {
                let scheme: ColorScheme = mode == "dark" ? .dark : .light
                app.appearance = NSAppearance(named: mode == "dark" ? .darkAqua : .aqua)
                model.preferences = Preferences()
                model.preferences.language = language
                model.loginStatus = .notRegistered
                model.processes = ["Studio", "Browser", "Mail", "Notes", "Music"].enumerated().map { index, name in
                    ProcessUsage(id: Int32(index + 1), name: name, bytes: UInt64([1490, 827, 461, 285, 231][index]) << 20)
                }
                for (viewName, page) in [("usage", Monitor.Page.usage), ("settings", .settings), ("processes", .processes)] {
                    model.page = page
                    model.history = History()
                    for step in 0...60 {
                        let x = Double(step)
                        let ratio = 0.49 + x * 0.002 + 0.045 * sin(x * 0.28) + 0.015 * sin(x * 1.7)
                            + ((18...24).contains(step) ? 0.09 : 0) + ((42...47).contains(step) ? 0.05 : 0)
                        model.history.record(step == 60 ? 0.625 : ratio, at: x * 5)
                    }
                    model.memory = Memory(total: 16 * gb, app: 6 * gb + gb / 4, wired: 2 * gb,
                                          compressed: gb + gb * 3 / 4, cached: 5 * gb, free: gb,
                                          swap: gb / 8, pressure: .normal)
                    let view = Panel(monitor: model).environment(\.colorScheme, scheme)
                    let host = NSHostingView(rootView: view)
                    let window = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize),
                                          styleMask: .borderless, backing: .buffered, defer: false)
                    window.backgroundColor = mode == "dark" ? NSColor(white: 0.15, alpha: 1) : .white
                    window.contentView = host
                    window.setContentSize(host.fittingSize)
                    host.layoutSubtreeIfNeeded()
                    window.display()
                    let bounds = host.bounds
                    guard let bitmap = host.bitmapImageRepForCachingDisplay(in: bounds)
                    else { throw CocoaError(.fileWriteUnknown) }
                    host.cacheDisplay(in: bounds, to: bitmap)
                    guard let png = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
                    let name = "\(language.rawValue)-\(mode)-\(viewName).png"
                    try png.write(to: URL(fileURLWithPath: ".build/previews/" + name))
                    print(name, bounds.size)
                }
            }
            try demo(language: language.rawValue)
        }
    }

    // Compose the native panel snapshots at their logical size on a stable canvas.
    @MainActor static func demo(language: String) throws {
        let directory = URL(fileURLWithPath: ".build/previews")
        let url = directory.appendingPathComponent("\(language).gif")
        let sequence = ["dark-usage", "dark-processes", "dark-settings", "light-settings", "light-usage"]
        guard let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, sequence.count, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFLoopCount: 0
        ]] as CFDictionary)
        for suffix in sequence {
            let file = directory.appendingPathComponent("\(language)-\(suffix).png")
            guard let source = NSImage(contentsOf: file),
                  let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 376, pixelsHigh: 536,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
                  let context = NSGraphicsContext(bitmapImageRep: bitmap)
            else { throw CocoaError(.fileReadCorruptFile) }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            let canvas = NSRect(x: 0, y: 0, width: 376, height: 536)
            NSGradient(starting: NSColor(red: 0.12, green: 0.30, blue: 0.54, alpha: 1),
                       ending: NSColor(red: 0.22, green: 0.12, blue: 0.42, alpha: 1))?.draw(in: canvas, angle: 35)
            let height = (336 * source.size.height / source.size.width).rounded()
            let rect = NSRect(x: 20, y: 516 - height, width: 336, height: height)
            NSBezierPath(roundedRect: rect, xRadius: 13, yRadius: 13).addClip()
            source.draw(in: rect)
            NSGraphicsContext.restoreGraphicsState()
            guard let image = bitmap.cgImage else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationAddImage(gif, image, [kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: 1.2
            ]] as CFDictionary)
        }
        guard CGImageDestinationFinalize(gif) else { throw CocoaError(.fileWriteUnknown) }
    }
}
