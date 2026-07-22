import SwiftUI
import moonitorCore

/// GitHub-style half-year daily heatmap.
struct HeatmapView: View {
    let series: [(day: Date, usage: KimiUsage)]
    private let cal = Calendar.current

    @AppStorage("moonitor.theme") private var themeID: String = "default"
    private var theme: Theme { Themes.resolve(themeID) }

    var body: some View {
        let weeks = chunkIntoWeeks(series)
        return VStack(alignment: .leading, spacing: 6) {
            Text("近半年每日用量").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 3) {
                    ForEach(0..<weeks.count, id: \.self) { wi in
                        VStack(spacing: 3) {
                            ForEach(0..<7, id: \.self) { di in
                                cell(weeks[wi][di])
                            }
                        }
                    }
                }
            }
        }
    }

    private func cell(_ entry: (day: Date, usage: KimiUsage)?) -> some View {
        let total = entry?.usage.total ?? 0
        return RoundedRectangle(cornerRadius: 2)
            .fill(color(for: total))
            .frame(width: 12, height: 12)
            .help(entry.map { "\(Self.dayFmt.string(from: $0.day)): \(KimiFormat.tokens($0.usage.total))" } ?? "")
    }

    private func color(for total: Int) -> Color {
        if total == 0 { return Color.secondary.opacity(0.12) }
        let t = min(1.0, Double(total) / 1_000_000) // 1M tokens = full intensity
        return theme.accent.opacity(0.25 + 0.75 * t)
    }

    private func chunkIntoWeeks(_ s: [(day: Date, usage: KimiUsage)]) -> [[(day: Date, usage: KimiUsage)?]] {
        var weeks: [[(day: Date, usage: KimiUsage)?]] = []
        var current: [(day: Date, usage: KimiUsage)?] = []
        if let first = s.first {
            let weekday = cal.component(.weekday, from: first.day) // 1 = Sunday
            for _ in 0..<(weekday - 1) { current.append(nil) }
        }
        for e in s {
            current.append(e)
            if current.count == 7 { weeks.append(current); current = [] }
        }
        if !current.isEmpty {
            while current.count < 7 { current.append(nil) }
            weeks.append(current)
        }
        return weeks
    }

    private static let dayFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}
