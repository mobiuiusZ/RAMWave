import MemoryCore
import ServiceManagement
import SwiftUI

struct SettingsPane: View {
    @ObservedObject var monitor: Monitor
    private var l: Language { monitor.language }

    private func binding<T>(_ key: WritableKeyPath<Preferences, T>) -> Binding<T> {
        Binding(get: { monitor.preferences[keyPath: key] },
                set: { value in monitor.update { $0[keyPath: key] = value } })
    }

    var body: some View {
        VStack(spacing: 15) {
            Divider()
            row(l("Menu bar", "菜单栏格式")) {
                Picker(l("Menu bar", "菜单栏格式"), selection: binding(\.display)) {
                    ForEach(Display.allCases, id: \.self) { style in
                        if style == .graph {
                            Label(l("Graph + %", "图形 + 百分比"), systemImage: "chart.bar.fill").tag(style)
                        } else if let sample = monitor.memory {
                            Text(style.title(sample, language: l)).tag(style)
                        } else {
                            Text(style.rawValue).tag(style)
                        }
                    }
                }
            }
            row(l("Refresh", "刷新间隔")) {
                Picker(l("Refresh", "刷新间隔"), selection: binding(\.seconds)) {
                    ForEach(Preferences.intervals, id: \.self) { seconds in
                        Text("\(seconds)" + l(" seconds", " 秒")).tag(seconds)
                    }
                }
            }
            row(l("Language", "语言")) {
                Picker(l("Language", "语言"), selection: binding(\.language)) {
                    Text(l("System", "跟随系统")).tag(Language.system)
                    Text("简体中文").tag(Language.chinese)
                    Text("English").tag(Language.english)
                }
            }
            Divider()
            setting(l("Color by pressure", "按内存压力着色"), isOn: binding(\.color))
            setting(l("Show 5-minute trend", "显示 5 分钟趋势"), isOn: binding(\.trend))
            setting(l("Launch at login", "登录时启动"), isOn: Binding(
                get: { monitor.loginStatus == .enabled || monitor.loginStatus == .requiresApproval },
                set: { monitor.setLogin($0) }
            ))
            if monitor.loginStatus == .requiresApproval {
                Button(l("Approval needed · Open Login Items", "等待批准 · 打开登录项设置")) {
                    SMAppService.openSystemSettingsLoginItems()
                }.buttonStyle(.link)
            }
            Divider()
            HStack {
                Button(l("Reset preferences", "恢复偏好设置默认值")) { monitor.update { $0 = Preferences() } }
                Spacer()
                Text("v" + monitor.version)
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.regular)
        .tint(.blue)
        .alert(l("Login item unavailable", "无法更改登录项"),
               isPresented: Binding(get: { monitor.loginError != nil }, set: { if !$0 { monitor.loginError = nil } })) {
            Button(l("Login Items", "打开登录项设置")) { SMAppService.openSystemSettingsLoginItems() }
            Button(l("OK", "好"), role: .cancel) {}
        } message: { Text(monitor.loginError ?? "") }
    }

    private func setting(_ label: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(label)
            Spacer()
            Toggle(label, isOn: isOn).labelsHidden().controlSize(.small)
        }
    }

    private func row<Content: View>(_ label: String, @ViewBuilder control: () -> Content) -> some View {
        HStack {
            Text(label)
            Spacer()
            control().labelsHidden().frame(width: 153)
        }
    }
}
