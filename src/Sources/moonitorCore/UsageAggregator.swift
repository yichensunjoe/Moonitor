import Foundation

/// Pure aggregation functions over a `Snapshot`. All side-effect free, so unit-testable.
public enum UsageAggregator {
    public static func todayUsage(in snap: Snapshot, now: Date = Date()) -> KimiUsage {
        let start = Calendar.current.startOfDay(for: now)
        return snap.usageRecords.filter { $0.time >= start }.reduce(.zero) { $0 + $1.usage }
    }

    public static func windowUsage(in snap: Snapshot, days: Int, now: Date = Date()) -> KimiUsage {
        let cutoff = Calendar.current.startOfDay(for: now).addingTimeInterval(-Double((days - 1) * 86400))
        return snap.usageRecords.filter { $0.time >= cutoff }.reduce(.zero) { $0 + $1.usage }
    }

    public static func cumulativeUsage(in snap: Snapshot) -> KimiUsage {
        snap.usageRecords.reduce(.zero) { $0 + $1.usage }
    }

    public static func perWorkspace(in snap: Snapshot) -> [(WorkspaceInfo, KimiUsage)] {
        var map: [String: KimiUsage] = [:]
        for u in snap.usageRecords {
            guard let wid = u.workspaceID else { continue }
            map[wid, default: .zero] += u.usage
        }
        return snap.workspaces.map { ($0, map[$0.workspaceID] ?? .zero) }
            .sorted { $0.1.total > $1.1.total }
    }

    public static func perModel(in snap: Snapshot) -> [(String, KimiUsage)] {
        var map: [String: KimiUsage] = [:]
        for u in snap.usageRecords { map[u.model, default: .zero] += u.usage }
        return map.sorted { $0.1.total > $1.1.total }
    }

    /// Daily series ordered oldest -> newest, length `days`, ending today.
    public static func dailySeries(in snap: Snapshot, days: Int, now: Date = Date()) -> [(day: Date, usage: KimiUsage)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        var buckets: [Date: KimiUsage] = [:]
        for d in 0..<days {
            buckets[cal.date(byAdding: .day, value: -d, to: today)!] = .zero
        }
        for u in snap.usageRecords {
            let day = cal.startOfDay(for: u.time)
            if buckets[day] != nil { buckets[day, default: .zero] += u.usage }
        }
        return (0..<days).map { d in
            let day = cal.date(byAdding: .day, value: -(days - 1 - d), to: today)!
            return (day, buckets[day] ?? .zero)
        }
    }

    public static func toolTop(in snap: Snapshot, limit: Int = 20) -> [(name: String, count: Int)] {
        var map: [String: Int] = [:]
        for t in snap.toolCalls { map[t.name, default: 0] += 1 }
        return map.sorted { $0.1 > $1.1 }.prefix(limit).map { ($0.key, $0.value) }
    }

    public static func skillTop(in snap: Snapshot, limit: Int = 20) -> [(name: String, count: Int)] {
        var map: [String: Int] = [:]
        for t in snap.toolCalls where t.name == "Skill" {
            map[t.skillName ?? "(unknown)", default: 0] += 1
        }
        return map.sorted { $0.1 > $1.1 }.prefix(limit).map { ($0.key, $0.value) }
    }

    public static func tasksToday(in snap: Snapshot, now: Date = Date()) -> [BackgroundTask] {
        let start = Calendar.current.startOfDay(for: now)
        return snap.backgroundTasks.filter { $0.startedAt >= start }.sorted { $0.startedAt > $1.startedAt }
    }

    public static func sessionsToday(in snap: Snapshot, now: Date = Date()) -> [SessionInfo] {
        let start = Calendar.current.startOfDay(for: now)
        return snap.sessions.filter { $0.updatedAt >= start }.sorted { $0.updatedAt > $1.updatedAt }
    }

    public static func scheduledTasks(in snap: Snapshot) -> [ScheduledTask] {
        snap.scheduledTasks.sorted { ($0.nextFireAt ?? .distantFuture) < ($1.nextFireAt ?? .distantFuture) }
    }

    public static func plans(in snap: Snapshot) -> [PlanInfo] {
        snap.plans.sorted { $0.modifiedAt > $1.modifiedAt }
    }
}
