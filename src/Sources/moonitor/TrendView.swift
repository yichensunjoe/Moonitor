import SwiftUI
import Charts
import moonitorCore

struct TrendView: View {
    let series: [(day: Date, usage: KimiUsage)]

    @AppStorage("moonitor.theme") private var themeID: String = "default"
    private var theme: Theme { Themes.resolve(themeID) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("近 \(series.count) 日趋势").font(.headline)
            Chart(series, id: \.day) { e in
                BarMark(
                    x: .value("日", e.day, unit: .day),
                    y: .value("Tokens", e.usage.total)
                )
                .foregroundStyle(theme.accent)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.day().month())
                }
            }
            .chartYAxis {
                AxisMarks { v in
                    AxisValueLabel { Text(KimiFormat.tokens(v.as(Int.self) ?? 0)) }
                }
            }
        }
    }
}
