import Foundation
import moonitorCore

// Standalone test runner (no XCTest - Command Line Tools has no XCTest).
// Run with: swift run moonitorTests

var failures = 0

func assertEqual<T: Equatable>(_ a: T, _ b: T, _ msg: String) {
    if a == b { print("  ✓ \(msg)") }
    else { failures += 1; print("  ✗ \(msg): expected \(b), got \(a)") }
}

func assertEqualDouble(_ a: Double, _ b: Double, _ acc: Double, _ msg: String) {
    if abs(a - b) <= acc { print("  ✓ \(msg)") }
    else { failures += 1; print("  ✗ \(msg): expected \(b), got \(a)") }
}

func tmpFile(_ lines: [String]) throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("wire-\(UUID().uuidString).jsonl")
    try (lines.joined(separator: "\n") + "\n").data(using: .utf8)!.write(to: url)
    return url
}

// MARK: WireParser

print("WireParser.parse: usage.record")
do {
    let line = #"{"type":"usage.record","model":"kimi-code/k3","usage":{"inputOther":100,"output":5,"inputCacheRead":50,"inputCacheCreation":0},"usageScope":"turn","time":1784621891888}"#
    let url = try tmpFile([line])
    defer { try? FileManager.default.removeItem(at: url) }
    let events = WireParser.parse(url: url)
    assertEqual(events.usageRecords.count, 1, "parses one usage record")
    let u = events.usageRecords[0]
    assertEqual(u.usage.inputOther, 100, "inputOther")
    assertEqual(u.usage.inputCacheRead, 50, "inputCacheRead")
    assertEqual(u.usage.output, 5, "output")
    assertEqual(u.usage.total, 155, "total")
    assertEqual(u.model, "kimi-code/k3", "model")
}

print("WireParser.parse: tool.call + Skill")
do {
    let lines = [
        #"{"type":"context.append_loop_event","event":{"type":"tool.call","name":"Bash","args":{"command":"ls"}},"time":1784621891888}"#,
        #"{"type":"context.append_loop_event","event":{"type":"tool.call","name":"Skill","args":{"name":"deploy"}},"time":1784621891888}"#
    ]
    let url = try tmpFile(lines)
    defer { try? FileManager.default.removeItem(at: url) }
    let events = WireParser.parse(url: url)
    assertEqual(events.toolCalls.count, 2, "two tool calls")
    assertEqual(events.toolCalls[0].name, "Bash", "first tool name")
    assertEqual(events.toolCalls[1].name, "Skill", "second tool name")
    assertEqual(events.toolCalls[1].skillName ?? "", "deploy", "skill name extracted")
}

print("WireParser.parse: ignores unknown/garbage lines")
do {
    let url = try tmpFile([
        #"{"type":"metadata","protocol_version":"1.4","created_at":1784621630816}"#,
        "not json",
        ""
    ])
    defer { try? FileManager.default.removeItem(at: url) }
    let events = WireParser.parse(url: url)
    assertEqual(events.usageRecords.count, 0, "no usage records")
    assertEqual(events.toolCalls.count, 0, "no tool calls")
}

// MARK: Aggregator

print("UsageAggregator: today/window/cumulative")
do {
    var snap = Snapshot()
    let now = Date()
    let today = Calendar.current.startOfDay(for: now)
    snap.usageRecords.append(UsageRecord(id: "a", sessionID: "s", workspaceID: "wd_a", workDir: nil,
                                         model: "kimi-code/k3",
                                         usage: KimiUsage(inputOther: 100, output: 10),
                                         time: today.addingTimeInterval(3600)))
    snap.usageRecords.append(UsageRecord(id: "b", sessionID: "s", workspaceID: "wd_a", workDir: nil,
                                         model: "kimi-code/k3",
                                         usage: KimiUsage(inputOther: 200, output: 20),
                                         time: today.addingTimeInterval(-11 * 86400)))
    assertEqual(UsageAggregator.todayUsage(in: snap, now: now).total, 110, "today total")
    assertEqual(UsageAggregator.windowUsage(in: snap, days: 7, now: now).total, 110, "7-day total")
    assertEqual(UsageAggregator.cumulativeUsage(in: snap).total, 330, "cumulative total")
}

// MARK: ValueEstimator

print("ValueEstimator: API-equivalent value")
do {
    let est = ValueEstimator()
    let usage = KimiUsage(inputOther: 1_000_000, inputCacheRead: 1_000_000, output: 1_000_000)
    // K3 official CNY rates: 20 + 2 + 100 = 122
    assertEqualDouble(est.value(of: usage, model: "kimi-code/k3"), 122.0, 0.001, "value for 1M each at K3 rates")
}

print("")
if failures == 0 { print("ALL PASSED"); exit(0) }
print("\(failures) FAILED"); exit(1)
