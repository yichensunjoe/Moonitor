import Foundation

public struct ParsedUsageRecord {
    public let model: String
    public let usage: KimiUsage
    public let scope: String
    public let time: Date
}

public struct ParsedToolCall {
    public let name: String
    public let skillName: String?
    public let time: Date
}

public struct ParsedTurnPrompt {
    public let text: String
    public let time: Date
}

public struct WireEvents {
    public var usageRecords: [ParsedUsageRecord] = []
    public var toolCalls: [ParsedToolCall] = []
    public var turnPrompts: [ParsedTurnPrompt] = []
}

/// Parses a single session `agents/main/wire.jsonl` transcript (Kimi Code protocol 1.4).
public enum WireParser {
    public static func parse(url: URL) -> WireEvents {
        var events = WireEvents()
        guard let reader = LineReader(url: url) else { return events }
        while let line = reader.nextLine() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty,
                  let data = trimmed.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let type = obj["type"] as? String else { continue }
            let time = dateFromMs(obj)
            switch type {
            case "usage.record":
                guard let model = obj["model"] as? String,
                      let u = obj["usage"] as? [String: Any] else { continue }
                let usage = KimiUsage(
                    inputOther: intField(u, "inputOther"),
                    inputCacheRead: intField(u, "inputCacheRead"),
                    inputCacheCreation: intField(u, "inputCacheCreation"),
                    output: intField(u, "output")
                )
                let scope = (obj["usageScope"] as? String) ?? "turn"
                events.usageRecords.append(ParsedUsageRecord(model: model, usage: usage, scope: scope, time: time))
            case "context.append_loop_event":
                guard let ev = obj["event"] as? [String: Any], let et = ev["type"] as? String else { continue }
                if et == "tool.call" {
                    let name = (ev["name"] as? String) ?? "?"
                    var skillName: String? = nil
                    if name == "Skill", let args = ev["args"] as? [String: Any] {
                        skillName = (args["name"] as? String)
                            ?? (args["skill"] as? String)
                            ?? (args["skillName"] as? String)
                            ?? (args["path"] as? String)
                    }
                    events.toolCalls.append(ParsedToolCall(name: name, skillName: skillName, time: time))
                }
            case "turn.prompt":
                var text = ""
                if let input = obj["input"] as? [[String: Any]] {
                    for part in input {
                        if let t = part["text"] as? String { text += t }
                    }
                }
                events.turnPrompts.append(ParsedTurnPrompt(text: text, time: time))
            default:
                break
            }
        }
        return events
    }

    private static func intField(_ obj: [String: Any], _ key: String) -> Int {
        if let n = obj[key] as? NSNumber { return n.intValue }
        if let i = obj[key] as? Int { return i }
        return 0
    }

    private static func dateFromMs(_ obj: [String: Any]) -> Date {
        if let n = obj["time"] as? NSNumber { return Date(timeIntervalSince1970: n.doubleValue / 1000) }
        if let i = obj["time"] as? Int { return Date(timeIntervalSince1970: Double(i) / 1000) }
        return Date()
    }
}

/// Streams a file line by line without loading it whole into memory.
final class LineReader {
    private let handle: FileHandle
    private var buffer = Data()
    private var atEOF = false

    init?(url: URL) {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        self.handle = h
    }

    func nextLine() -> String? {
        while !atEOF {
            if let nl = buffer.firstIndex(of: 0x0A) {
                let lineData = buffer.subdata(in: 0..<nl)
                buffer.removeSubrange(0...nl)
                if let s = String(data: lineData, encoding: .utf8) { return s }
                return ""
            }
            let chunk = handle.readData(ofLength: 64_000)
            if chunk.isEmpty { atEOF = true } else { buffer.append(chunk) }
        }
        if !buffer.isEmpty {
            let lineData = buffer
            buffer = Data()
            return String(data: lineData, encoding: .utf8)
        }
        return nil
    }

    deinit { try? handle.close() }
}
