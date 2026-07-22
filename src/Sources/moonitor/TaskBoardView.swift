import SwiftUI
import moonitorCore

struct TaskBoardView: View {
    @EnvironmentObject var dataStore: KimiDataStore

    var body: some View {
        let sessions = UsageAggregator.sessionsToday(in: dataStore.snapshot)
        let tasks = UsageAggregator.tasksToday(in: dataStore.snapshot)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日会话").font(.headline)
                    if sessions.isEmpty { Text("今日暂无会话").foregroundStyle(.secondary) }
                    ForEach(sessions) { sessionRow($0) }
                }
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日后台任务").font(.headline)
                    if tasks.isEmpty { Text("今日暂无后台任务").foregroundStyle(.secondary) }
                    ForEach(tasks) { taskRow($0) }
                }
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("定时任务 (cron)").font(.headline)
                    let cron = UsageAggregator.scheduledTasks(in: dataStore.snapshot)
                    if cron.isEmpty { Text("无定时任务").foregroundStyle(.secondary) }
                    ForEach(cron) { cronRow($0) }
                }
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("计划 (Plan 模式)").font(.headline)
                    let pl = UsageAggregator.plans(in: dataStore.snapshot)
                    if pl.isEmpty { Text("无计划文件").foregroundStyle(.secondary) }
                    ForEach(pl) { planRow($0) }
                }
            }
            .padding(20)
        }
        .navigationTitle("任务看板")
    }

    private func sessionRow(_ s: SessionInfo) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(s.title).fontWeight(.medium).lineLimit(1)
                if let p = s.lastPrompt {
                    Text(p).font(.caption).lineLimit(1).foregroundStyle(.secondary)
                }
                Text(s.workDir ?? "?").font(.caption2).foregroundStyle(.tertiary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(KimiFormat.tokens(s.totalUsage.total)).monospacedDigit()
                Text(KimiFormat.relativeShort(s.updatedAt)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(8)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }

    private func taskRow(_ t: moonitorCore.BackgroundTask) -> some View {
        HStack {
            Image(systemName: t.status == "completed" ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(t.status == "completed" ? .green : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.description).lineLimit(1)
                Text("\(t.kind) · \(t.taskID)").font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Text(KimiFormat.relativeShort(t.startedAt)).font(.caption).foregroundStyle(.secondary)
        }
        .padding(8)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }

    private func cronRow(_ c: ScheduledTask) -> some View {
        HStack {
            Image(systemName: c.recurring ? "clock.arrow.circlepath" : "alarm")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(c.prompt).lineLimit(2).truncationMode(.tail)
                Text("\(c.cron)\(c.recurring ? "" : " · 一次性")").font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            if let next = c.nextFireAt {
                Text(KimiFormat.relativeShort(next)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(8)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }

    private func planRow(_ p: PlanInfo) -> some View {
        HStack {
            Image(systemName: "doc.text").foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.title).fontWeight(.medium).lineLimit(1)
                Text(p.path).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Text(KimiFormat.relativeShort(p.modifiedAt)).font(.caption).foregroundStyle(.secondary)
        }
        .padding(8)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }
}
