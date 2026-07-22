import SwiftUI
import moonitorCore

struct SettingsView: View {
    @EnvironmentObject var dataStore: KimiDataStore
    @AppStorage("moonitor.theme") private var themeID: String = "default"

    var body: some View {
        Form {
            Section("外观") {
                Picker("配色", selection: $themeID) {
                    ForEach(Themes.all) { t in Text(t.name).tag(t.id) }
                }
                HStack(spacing: 10) {
                    ForEach(Themes.all) { t in
                        Circle()
                            .fill(t.accent)
                            .frame(width: 18, height: 18)
                            .overlay(Circle().stroke(.white.opacity(t.id == themeID ? 0.9 : 0), lineWidth: 2))
                            .onTapGesture { themeID = t.id }
                            .help(t.name)
                    }
                }
            }
            Section("数据") {
                Button("立即刷新") { dataStore.reload() }
                Text("数据源: \(KimiPaths.kimiCode.path)")
                    .font(.caption).foregroundStyle(.secondary)
                Text("更新于 \(KimiFormat.relativeShort(dataStore.snapshot.generatedAt))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("关于") {
                Text("Moonitor — Kimi Code CLI 用量小组件")
                Text("读取本机 ~/.kimi-code，不上传任何 usage / 线程 / 账户数据。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("设置")
    }
}
