import SwiftUI
import moonitorCore

struct DashboardView: View {
    @EnvironmentObject var dataStore: KimiDataStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryRow
                Divider()
                HeatmapView(series: UsageAggregator.dailySeries(in: dataStore.snapshot, days: 183))
                Divider()
                TrendView(series: UsageAggregator.dailySeries(in: dataStore.snapshot, days: 14))
                    .frame(height: 180)
                Divider()
                modelBreakdown
            }
            .padding(20)
        }
        .navigationTitle("概览")
    }

    private var summaryRow: some View {
        HStack(spacing: 16) {
            StatCard(title: "今日", usage: UsageAggregator.todayUsage(in: dataStore.snapshot))
            StatCard(title: "近 7 日", usage: UsageAggregator.windowUsage(in: dataStore.snapshot, days: 7))
            StatCard(title: "累计", usage: UsageAggregator.cumulativeUsage(in: dataStore.snapshot))
        }
    }

    @ViewBuilder private var modelBreakdown: some View {
        let models = UsageAggregator.perModel(in: dataStore.snapshot)
        VStack(alignment: .leading, spacing: 8) {
            Text("按模型").font(.headline)
            ForEach(models, id: \.0) { m, u in
                HStack {
                    Text(m)
                    Spacer()
                    Text(KimiFormat.tokens(u.total)).foregroundStyle(.secondary).monospacedDigit()
                }
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let usage: KimiUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(KimiFormat.tokens(usage.total))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
            VStack(alignment: .leading, spacing: 2) {
                row("未缓存输入", usage.inputOther)
                row("命中缓存", usage.inputCacheRead + usage.inputCacheCreation)
                row("输出", usage.output)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))
    }

    private func row(_ label: String, _ n: Int) -> some View {
        HStack { Text(label); Spacer(); Text(KimiFormat.tokens(n)).monospacedDigit() }
    }
}
