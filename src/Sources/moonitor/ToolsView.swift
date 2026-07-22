import SwiftUI
import moonitorCore

struct ToolsView: View {
    @EnvironmentObject var dataStore: KimiDataStore

    var body: some View {
        let tools = UsageAggregator.toolTop(in: dataStore.snapshot, limit: 20)
        let skills = UsageAggregator.skillTop(in: dataStore.snapshot, limit: 20)
        let maxTool = max(tools.map { $0.count }.max() ?? 1, 1)
        let maxSkill = max(skills.map { $0.count }.max() ?? 1, 1)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                section("工具 TOP", tools, maxTool)
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Skill TOP").font(.headline)
                    if skills.isEmpty {
                        Text("暂无 Skill 调用").foregroundStyle(.secondary)
                    } else {
                        ForEach(skills, id: \.name) { item in
                            barRow(item.name, item.count, maxSkill)
                        }
                    }
                }
            }
            .padding(20)
        }
        .navigationTitle("工具 / Skill")
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [(name: String, count: Int)], _ maxC: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ForEach(items, id: \.name) { item in
                barRow(item.name, item.count, maxC)
            }
        }
    }

    private func barRow(_ name: String, _ count: Int, _ maxC: Int) -> some View {
        HStack {
            Text(name).frame(width: 180, alignment: .leading)
            ProgressView(value: Double(count), total: Double(maxC))
            Text("\(count)").monospacedDigit().frame(width: 50, alignment: .trailing)
        }
    }
}
