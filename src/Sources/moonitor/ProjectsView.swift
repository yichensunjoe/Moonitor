import SwiftUI
import moonitorCore

struct ProjectsView: View {
    @EnvironmentObject var dataStore: KimiDataStore

    var body: some View {
        let rows = UsageAggregator.perWorkspace(in: dataStore.snapshot)
        let maxTotal = max(rows.map { $0.1.total }.max() ?? 1, 1)
        return List(rows, id: \.0.workspaceID) { ws, u in
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ws.name).fontWeight(.medium)
                    Text(ws.root).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Text(KimiFormat.tokens(u.total)).monospacedDigit()
                ProgressView(value: Double(u.total), total: Double(maxTotal))
                    .frame(width: 140)
                Text(KimiFormat.relativeShort(ws.lastOpenedAt))
                    .foregroundStyle(.secondary)
                    .frame(width: 70, alignment: .trailing)
            }
            .padding(.vertical, 2)
        }
        .navigationTitle("项目排行")
    }
}
