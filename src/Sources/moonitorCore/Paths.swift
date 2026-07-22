import Foundation

/// Resolves Kimi Code CLI local data paths. Honors `KIMI_CODE_HOME` when set
/// (per the official docs), falling back to `~/.kimi-code/`.
public enum KimiPaths {
    public static var home: URL { FileManager.default.homeDirectoryForCurrentUser }

    public static var kimiCodeHome: URL {
        if let p = ProcessInfo.processInfo.environment["KIMI_CODE_HOME"], !p.isEmpty {
            return URL(fileURLWithPath: p)
        }
        return home.appendingPathComponent(".kimi-code")
    }

    public static var kimiCode: URL { kimiCodeHome }
    public static var sessions: URL { kimiCode.appendingPathComponent("sessions") }
    public static var sessionIndex: URL { kimiCode.appendingPathComponent("session_index.jsonl") }
    public static var workspaces: URL { kimiCode.appendingPathComponent("workspaces.json") }
    public static var status: URL { kimiCode.appendingPathComponent("status") }
    public static var config: URL { kimiCode.appendingPathComponent("config.toml") }
}
