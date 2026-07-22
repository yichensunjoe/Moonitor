import Foundation
import moonitorCore

// CLI diagnostic: scans real ~/.kimi-code and prints a usage summary.
// Run with: swift run MoonitorDiag

let snap = KimiScanner.scan()
let today = UsageAggregator.todayUsage(in: snap)
let week = UsageAggregator.windowUsage(in: snap, days: 7)
let cumulative = UsageAggregator.cumulativeUsage(in: snap)

print("Moonitor diagnostic — \(snap.generatedAt)")
print("root: \(KimiPaths.kimiCode.path)")
print("sessions: \(snap.sessions.count) | workspaces: \(snap.workspaces.count) | usage records: \(snap.usageRecords.count) | tool calls: \(snap.toolCalls.count) | cron: \(snap.scheduledTasks.count) | plans: \(snap.plans.count)")
print("(usage records include sub-agent wires: agents/agent-*/wire.jsonl)")
print("")
print("Token usage")
print("  today      : \(KimiFormat.tokens(today.total))  (uncached \(KimiFormat.tokens(today.inputOther)) / cache \(KimiFormat.tokens(today.inputCacheRead + today.inputCacheCreation)) / out \(KimiFormat.tokens(today.output)))")
print("  last 7 days: \(KimiFormat.tokens(week.total))")
print("  cumulative : \(KimiFormat.tokens(cumulative.total))")
print("")
print("Projects")
for (ws, u) in UsageAggregator.perWorkspace(in: snap) {
    print("  \(ws.name.padding(toLength: 20, withPad: " ", startingAt: 0))  \(KimiFormat.tokens(u.total))  \(ws.root)")
}
print("")
print("Models")
for (m, u) in UsageAggregator.perModel(in: snap) {
    print("  \(m.padding(toLength: 20, withPad: " ", startingAt: 0))  \(KimiFormat.tokens(u.total))")
}
print("")
print("Tools TOP")
for (name, n) in UsageAggregator.toolTop(in: snap, limit: 10) {
    print("  \(name.padding(toLength: 16, withPad: " ", startingAt: 0))  \(n)")
}
print("")
print("Live statuses")
for s in snap.liveStatuses.prefix(5) {
    print("  \(s.state) [\(s.event)] tool=\(s.tool) cwd=\(s.cwd)  updated \(KimiFormat.relativeShort(s.updatedAt))")
}
print("")
let est = ValueEstimator()
print("羊毛进度 (K3 API 等效): \(KimiFormat.currency(est.value(of: snap.usageRecords)))  [K3 官方价 ¥20/¥2/¥100 每 1M]")
if !snap.scheduledTasks.isEmpty {
    print("")
    print("定时任务 (cron)")
    for c in snap.scheduledTasks {
        let next = c.nextFireAt.map { KimiFormat.relativeShort($0) } ?? "?"
        print("  \(c.cron.padding(toLength: 18, withPad: " ", startingAt: 0))  \(next)  \(c.prompt.prefix(50))")
    }
}
