import SwiftUI
import moonitorCore

enum AppSection: String, CaseIterable, Identifiable {
    case dashboard = "概览"
    case projects  = "项目排行"
    case tools     = "工具 / Skill"
    case tasks     = "任务看板"
    case value     = "羊毛进度"
    case settings  = "设置"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .dashboard: return "speedometer"
        case .projects:  return "folder"
        case .tools:     return "wrench.and.screwdriver"
        case .tasks:     return "list.checklist"
        case .value:     return "dollarsign.circle"
        case .settings:  return "gearshape"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var dataStore: KimiDataStore
    @State private var section: AppSection? = .dashboard
    @AppStorage("moonitor.theme") private var themeID: String = "default"

    private var theme: Theme { Themes.resolve(themeID) }

    var body: some View {
        NavigationSplitView {
            List(selection: $section) {
                ForEach(AppSection.allCases) { s in
                    Label(s.rawValue, systemImage: s.icon).tag(s)
                }
            }
            .navigationTitle("Moonitor")
            .safeAreaInset(edge: .bottom) {
                Text("更新于 \(KimiFormat.relativeShort(dataStore.snapshot.generatedAt))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(8)
                    .frame(maxWidth: .infinity)
            }
        } detail: {
            detail
                .tint(theme.accent)
        }
    }

    @ViewBuilder private var detail: some View {
        switch section {
        case .dashboard: DashboardView()
        case .projects:  ProjectsView()
        case .tools:     ToolsView()
        case .tasks:     TaskBoardView()
        case .value:     ValueView()
        case .settings:  SettingsView()
        case nil:        DashboardView()
        }
    }
}
