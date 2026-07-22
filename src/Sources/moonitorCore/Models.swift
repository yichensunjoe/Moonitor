import Foundation

/// Token usage breakdown for a single record or aggregated window.
/// Maps Kimi Code's `usage` fields onto codexU's model (uncached / cache-hit / output).
public struct KimiUsage: Codable, Equatable {
    public var inputOther: Int          // uncached input tokens
    public var inputCacheRead: Int      // cache-hit input tokens
    public var inputCacheCreation: Int  // cache-write input tokens
    public var output: Int              // output tokens

    public init(inputOther: Int = 0, inputCacheRead: Int = 0, inputCacheCreation: Int = 0, output: Int = 0) {
        self.inputOther = inputOther
        self.inputCacheRead = inputCacheRead
        self.inputCacheCreation = inputCacheCreation
        self.output = output
    }

    public var totalInput: Int { inputOther + inputCacheRead + inputCacheCreation }
    public var total: Int { totalInput + output }

    public static var zero: KimiUsage { KimiUsage() }

    public static func + (lhs: KimiUsage, rhs: KimiUsage) -> KimiUsage {
        KimiUsage(
            inputOther: lhs.inputOther + rhs.inputOther,
            inputCacheRead: lhs.inputCacheRead + rhs.inputCacheRead,
            inputCacheCreation: lhs.inputCacheCreation + rhs.inputCacheCreation,
            output: lhs.output + rhs.output
        )
    }

    public static func += (lhs: inout KimiUsage, rhs: KimiUsage) { lhs = lhs + rhs }
}

public struct UsageRecord: Identifiable {
    public let id: String
    public let sessionID: String
    public let workspaceID: String?
    public let workDir: String?
    public let model: String
    public var usage: KimiUsage
    public let time: Date

    public init(id: String, sessionID: String, workspaceID: String?, workDir: String?, model: String, usage: KimiUsage, time: Date) {
        self.id = id; self.sessionID = sessionID; self.workspaceID = workspaceID
        self.workDir = workDir; self.model = model; self.usage = usage; self.time = time
    }
}

public struct ToolCall: Identifiable {
    public let id: String
    public let sessionID: String
    public let name: String
    public let skillName: String?
    public let time: Date
}

public struct SessionInfo: Identifiable {
    public let id: String
    public let sessionID: String
    public let workDir: String?
    public let workspaceID: String?
    public let title: String
    public let createdAt: Date
    public let updatedAt: Date
    public let lastPrompt: String?
    public var totalUsage: KimiUsage
    public var turnCount: Int
}

public struct WorkspaceInfo: Identifiable {
    public let id: String
    public let workspaceID: String
    public let name: String
    public let root: String
    public let createdAt: Date
    public let lastOpenedAt: Date
}

public struct BackgroundTask: Identifiable {
    public let id: String
    public let sessionID: String
    public let taskID: String
    public let description: String
    public let status: String
    public let kind: String
    public let startedAt: Date
    public let endedAt: Date?
    public let exitCode: Int?
}

public struct LiveStatus: Identifiable {
    public let id: String
    public let sessionID: String
    public let event: String
    public let state: String
    public let tool: String
    public let cwd: String
    public let updatedAt: Date
}

public struct ScheduledTask: Identifiable {
    public let id: String
    public let sessionID: String
    public let taskID: String
    public let cron: String
    public let prompt: String
    public let recurring: Bool
    public let nextFireAt: Date?
}

public struct PlanInfo: Identifiable {
    public let id: String
    public let sessionID: String
    public let title: String
    public let path: String
    public let modifiedAt: Date
}

public struct Snapshot {
    public var workspaces: [WorkspaceInfo] = []
    public var sessions: [SessionInfo] = []
    public var usageRecords: [UsageRecord] = []
    public var toolCalls: [ToolCall] = []
    public var backgroundTasks: [BackgroundTask] = []
    public var scheduledTasks: [ScheduledTask] = []
    public var plans: [PlanInfo] = []
    public var liveStatuses: [LiveStatus] = []
    public var generatedAt: Date = Date()

    public init() {}
}
