import Foundation

/// Scans `~/.kimi-code/` (or `$KIMI_CODE_HOME`) and builds a `Snapshot`.
/// Pure (no UI), so it is unit-testable. Parses every agent's `wire.jsonl`
/// (main + sub-agents `agent-0`, `agent-1`, ...) so sub-agent usage is counted.
public enum KimiScanner {
    public static func scan(root: URL = KimiPaths.kimiCode) -> Snapshot {
        var snap = Snapshot()
        let iso = ISO8601DateFormatter()

        snap.workspaces = loadWorkspaces(root.appendingPathComponent("workspaces.json"), iso: iso)

        let index = loadSessionIndex(root.appendingPathComponent("session_index.jsonl"))
        for entry in index {
            let sessionDir = URL(fileURLWithPath: entry.sessionDir)
            let workspaceID = extractWorkspaceID(from: sessionDir)
            let state = loadState(sessionDir.appendingPathComponent("state.json"), iso: iso)
            let workDir = state?.workDir ?? entry.workDir
            let agentsDir = sessionDir.appendingPathComponent("agents")
            let agentDirs = listAgentDirs(agentsDir)

            var total = KimiUsage.zero
            var turnCount = 0
            for agentDir in agentDirs {
                let agentName = agentDir.lastPathComponent
                let wire = WireParser.parse(url: agentDir.appendingPathComponent("wire.jsonl"))
                for u in wire.usageRecords { total += u.usage }
                turnCount += wire.usageRecords.count
                for (i, u) in wire.usageRecords.enumerated() {
                    snap.usageRecords.append(UsageRecord(
                        id: "\(entry.sessionID)-\(agentName)-\(i)",
                        sessionID: entry.sessionID,
                        workspaceID: workspaceID,
                        workDir: workDir,
                        model: u.model,
                        usage: u.usage,
                        time: u.time
                    ))
                }
                for (i, t) in wire.toolCalls.enumerated() {
                    snap.toolCalls.append(ToolCall(
                        id: "\(entry.sessionID)-\(agentName)-\(i)",
                        sessionID: entry.sessionID,
                        name: t.name,
                        skillName: t.skillName,
                        time: t.time
                    ))
                }
                snap.backgroundTasks.append(contentsOf: loadTasks(
                    in: agentDir.appendingPathComponent("tasks"),
                    sessionID: entry.sessionID
                ))
            }

            let session = SessionInfo(
                id: entry.sessionID,
                sessionID: entry.sessionID,
                workDir: workDir,
                workspaceID: workspaceID,
                title: state?.title ?? "(未命名)",
                createdAt: state?.createdAt ?? Date(),
                updatedAt: state?.updatedAt ?? Date(),
                lastPrompt: state?.lastPrompt,
                totalUsage: total,
                turnCount: turnCount
            )
            snap.sessions.append(session)

            // cron + plans live under the main agent dir
            let mainAgentDir = agentsDir.appendingPathComponent("main")
            snap.scheduledTasks.append(contentsOf: loadCron(
                in: mainAgentDir.appendingPathComponent("cron"),
                sessionID: entry.sessionID, iso: iso
            ))
            snap.plans.append(contentsOf: loadPlans(
                in: mainAgentDir.appendingPathComponent("plans"),
                sessionID: entry.sessionID
            ))
        }

        snap.liveStatuses = loadStatuses(root.appendingPathComponent("status"))
        snap.generatedAt = Date()
        return snap
    }

    // MARK: - Loaders

    private struct SessionIndexEntry {
        let sessionID: String
        let sessionDir: String
        let workDir: String?
    }

    private struct SessionState {
        let title: String
        let createdAt: Date
        let updatedAt: Date
        let workDir: String?
        let lastPrompt: String?
    }

    private static func listAgentDirs(_ agentsDir: URL) -> [URL] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(at: agentsDir, includingPropertiesForKeys: [.isDirectoryKey]) else { return [] }
        let dirs = names.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
        let main = dirs.filter { $0.lastPathComponent == "main" }
        let others = dirs.filter { $0.lastPathComponent != "main" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        return main + others
    }

    private static func loadWorkspaces(_ url: URL, iso: ISO8601DateFormatter) -> [WorkspaceInfo] {
        guard let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let map = obj["workspaces"] as? [String: Any] else { return [] }
        var out: [WorkspaceInfo] = []
        for (id, v) in map {
            guard let d = v as? [String: Any] else { continue }
            out.append(WorkspaceInfo(
                id: id,
                workspaceID: id,
                name: (d["name"] as? String) ?? id,
                root: (d["root"] as? String) ?? "",
                createdAt: iso.date(from: (d["created_at"] as? String) ?? "") ?? Date(),
                lastOpenedAt: iso.date(from: (d["last_opened_at"] as? String) ?? "") ?? Date()
            ))
        }
        return out.sorted { $0.lastOpenedAt > $1.lastOpenedAt }
    }

    private static func loadSessionIndex(_ url: URL) -> [SessionIndexEntry] {
        guard let reader = LineReader(url: url) else { return [] }
        var out: [SessionIndexEntry] = []
        while let line = reader.nextLine() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty,
                  let data = trimmed.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sid = obj["sessionId"] as? String,
                  let dir = obj["sessionDir"] as? String else { continue }
            out.append(SessionIndexEntry(sessionID: sid, sessionDir: dir, workDir: obj["workDir"] as? String))
        }
        return out
    }

    private static func loadState(_ url: URL, iso: ISO8601DateFormatter) -> SessionState? {
        guard let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return SessionState(
            title: (obj["title"] as? String) ?? "(未命名)",
            createdAt: iso.date(from: (obj["createdAt"] as? String) ?? "") ?? Date(),
            updatedAt: iso.date(from: (obj["updatedAt"] as? String) ?? "") ?? Date(),
            workDir: obj["workDir"] as? String,
            lastPrompt: obj["lastPrompt"] as? String
        )
    }

    private static func loadTasks(in dir: URL, sessionID: String) -> [BackgroundTask] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var out: [BackgroundTask] = []
        for f in names where f.pathExtension == "json" {
            guard let data = try? Data(contentsOf: f),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            out.append(BackgroundTask(
                id: "\(sessionID)-\((obj["taskId"] as? String) ?? f.lastPathComponent)",
                sessionID: sessionID,
                taskID: (obj["taskId"] as? String) ?? f.deletingPathExtension().lastPathComponent,
                description: (obj["description"] as? String) ?? "",
                status: (obj["status"] as? String) ?? "",
                kind: (obj["kind"] as? String) ?? "",
                startedAt: msToDate(obj["startedAt"]) ?? Date(),
                endedAt: msToDate(obj["endedAt"]),
                exitCode: (obj["exitCode"] as? NSNumber)?.intValue
            ))
        }
        return out
    }

    private static func loadCron(in dir: URL, sessionID: String, iso: ISO8601DateFormatter) -> [ScheduledTask] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var out: [ScheduledTask] = []
        for f in names where f.pathExtension == "json" {
            guard let data = try? Data(contentsOf: f),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            let id = f.deletingPathExtension().lastPathComponent
            out.append(ScheduledTask(
                id: "\(sessionID)-\(id)",
                sessionID: sessionID,
                taskID: id,
                cron: (obj["cron"] as? String) ?? "",
                prompt: (obj["prompt"] as? String) ?? "",
                recurring: (obj["recurring"] as? Bool) ?? true,
                nextFireAt: dateFromAny(obj["nextFireAt"], iso: iso)
            ))
        }
        return out
    }

    private static func loadPlans(in dir: URL, sessionID: String) -> [PlanInfo] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var out: [PlanInfo] = []
        for f in names where f.pathExtension == "md" {
            let id = f.deletingPathExtension().lastPathComponent
            let attrs = try? fm.attributesOfItem(atPath: f.path)
            let mtime = (attrs?[.modificationDate] as? Date) ?? Date()
            out.append(PlanInfo(
                id: "\(sessionID)-\(id)",
                sessionID: sessionID,
                title: id,
                path: f.path,
                modifiedAt: mtime
            ))
        }
        return out
    }

    private static func loadStatuses(_ dir: URL) -> [LiveStatus] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return [] }
        var out: [LiveStatus] = []
        for f in names where f.pathExtension == "json" {
            guard let data = try? Data(contentsOf: f),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sid = obj["session_id"] as? String else { continue }
            out.append(LiveStatus(
                id: sid,
                sessionID: sid,
                event: (obj["event"] as? String) ?? "",
                state: (obj["state"] as? String) ?? "",
                tool: (obj["tool"] as? String) ?? "",
                cwd: (obj["cwd"] as? String) ?? "",
                updatedAt: secToDate(obj["updated_at"])
            ))
        }
        return out.sorted { $0.updatedAt > $1.updatedAt }
    }

    private static func extractWorkspaceID(from sessionDir: URL) -> String? {
        for comp in sessionDir.pathComponents where comp.hasPrefix("wd_") { return comp }
        return nil
    }

    private static func msToDate(_ v: Any?) -> Date? {
        guard let n = v as? NSNumber else { return nil }
        return Date(timeIntervalSince1970: n.doubleValue / 1000)
    }
    private static func secToDate(_ v: Any?) -> Date {
        if let n = v as? NSNumber { return Date(timeIntervalSince1970: n.doubleValue) }
        return Date()
    }
    private static func dateFromAny(_ v: Any?, iso: ISO8601DateFormatter) -> Date? {
        if let s = v as? String { return iso.date(from: s) }
        if let n = v as? NSNumber { return Date(timeIntervalSince1970: n.doubleValue / 1000) }
        return nil
    }
}
