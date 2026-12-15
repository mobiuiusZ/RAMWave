import MemoryCore
import SwiftUI

struct Panel: View {
    @ObservedObject var monitor: Monitor
    private var l: Language { monitor.language }
    private var settings: Bool { monitor.page == .settings }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 27, height: 27)
                    .accessibilityHidden(true)
                Text(settings ? l("Settings", "设置") : "MemoryBar")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Button { monitor.show(settings ? .usage : .settings) } label: {
                    Image(systemName: settings ? "checkmark.circle.fill" : "gearshape")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(settings ? Color.blue : .secondary)
                        .frame(width: 25, height: 25)
                }
                .buttonStyle(.plain)
                .help(settings ? l("Done", "完成") : l("Settings", "设置"))
                .accessibilityLabel(settings ? l("Done", "完成") : l("Settings", "设置"))
                .keyboardShortcut(",", modifiers: .command)
            }
            if settings {
                SettingsPane(monitor: monitor)
            } else {
                if let memory = monitor.memory {
                    summary(memory)
                    if monitor.preferences.trend {
                        Trend(points: monitor.history.points, language: l)
                    }
                    Picker(l("Details", "详情"), selection: Binding(
                        get: { monitor.page }, set: { monitor.show($0) }
                    )) {
                        Text(l("Breakdown", "内存明细")).tag(Monitor.Page.usage)
                        Text(l("Top processes", "占用前五")).tag(Monitor.Page.processes)
                    }.pickerStyle(.segmented).labelsHidden()
                    if monitor.page == .processes {
                        processes
                    } else {
                        breakdown(memory)
                    }
                } else {
                    Text(l("Memory unavailable. Retrying…", "暂时无法读取内存，正在重试…"))
                        .frame(height: 88)
                }
                Divider()
                HStack {
                    Button { monitor.openActivityMonitor() } label: {
                        Label(l("Activity Monitor", "打开活动监视器"), systemImage: "waveform.path.ecg")
                    }
                    .keyboardShortcut("a", modifiers: .command)
                    Spacer()
                    Button(l("Quit", "退出")) { NSApp.terminate(nil) }
                        .keyboardShortcut("q", modifiers: .command)
                }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 19).padding(.vertical, 16)
        .frame(width: 336)
        .fixedSize(horizontal: false, vertical: true)
        .background(.regularMaterial)
        .onExitCommand {
            if settings { monitor.show(.usage) } else { monitor.close?() }
        }
    }

    private func summary(_ memory: Memory) -> some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(memory.percent)").font(.system(size: 43, weight: .semibold, design: .rounded))
                Text("%").font(.system(size: 22, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(Units.gigabytes(memory.used, digits: 2) + " / " + Units.total(memory.total) + " GB")
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
            }.monospacedDigit()
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.secondary.opacity(0.16))
                    Capsule().fill(LinearGradient(colors: [.cyan, .blue, .indigo],
                                                 startPoint: .leading, endPoint: .trailing))
                        .frame(width: geometry.size.width * memory.ratio)
                }
            }.frame(height: 7)
            HStack(spacing: 6) {
                Circle().fill(Color(nsColor: memory.pressure.tint)).frame(width: 8, height: 8)
                Text(l("Memory pressure", "内存压力"))
                Spacer()
                Text(memory.pressure.label(l)).fontWeight(.medium)
            }.font(.system(size: 12))
        }
    }

    private func breakdown(_ memory: Memory) -> some View {
        VStack(spacing: 7) {
            metric(l("App memory", "应用内存"), memory.app, "square.stack.3d.up")
            metric(l("Wired", "锁定内存"), memory.wired, "lock")
            metric(l("Compressed", "压缩内存"), memory.compressed, "arrow.down.right.and.arrow.up.left")
            metric(l("Cached files", "文件缓存"), memory.cached, "doc.on.doc")
            metric(l("Free", "空闲内存"), memory.free, "circle.dashed")
            metric(l("Swap used", "已用交换空间"), memory.swap, "internaldrive")
        }
    }

    private func metric(_ name: String, _ value: UInt64?, _ symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).frame(width: 16).foregroundStyle(.secondary).accessibilityHidden(true)
            Text(name)
            Spacer()
            Text(Units.amount(value)).monospacedDigit().foregroundStyle(.secondary)
        }.frame(height: 17).accessibilityElement(children: .combine)
    }

    private var processes: some View {
        VStack(spacing: 7) {
            if let rows = monitor.processes {
                if rows.isEmpty {
                    Text(l("Process data unavailable", "暂无可读取的进程")).foregroundStyle(.secondary)
                } else {
                    ForEach(rows) { row in
                        HStack {
                            Text(verbatim: row.name).lineLimit(1).truncationMode(.middle)
                            Spacer()
                            Text(Units.amount(row.bytes)).monospacedDigit().foregroundStyle(.secondary)
                        }.frame(height: 17).help("PID \(row.id)")
                    }
                    Text(l("Your processes · physical footprint", "当前用户的进程 · 按物理占用排序"))
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                ProgressView().controlSize(.small)
            }
        }.frame(height: 137)
    }
}
