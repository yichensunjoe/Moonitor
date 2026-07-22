import SwiftUI
import moonitorCore

/// 羊毛进度: API-equivalent dollar value of this month's Kimi usage.
struct ValueView: View {
    @EnvironmentObject var dataStore: KimiDataStore
    @AppStorage("moonitor.theme") private var themeID: String = "default"
    private var theme: Theme { Themes.resolve(themeID) }
    private let estimator = ValueEstimator()

    var body: some View {
        let value = estimator.value(of: dataStore.snapshot.usageRecords)
        let cumulative = UsageAggregator.cumulativeUsage(in: dataStore.snapshot)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("本月 K3 API 等效价值").font(.caption).foregroundStyle(.secondary)
                    Text(KimiFormat.currency(value))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(ValueEstimator.tiers, id: \.label) { tier in
                        HStack {
                            Text(tier.label).frame(width: 64, alignment: .leading)
                            ZStack(alignment: .leading) {
                                Capsule().fill(.quaternary).frame(height: 10)
                                Capsule().fill(theme.accent)
                                    .frame(width: barWidth(value, tier: tier.value), height: 10)
                            }
                            Text(KimiFormat.currency(tier.value)).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("累计 token: \(KimiFormat.tokens(cumulative.total))").foregroundStyle(.secondary)
                    Text("单价: Kimi K3 官方 API 价 ¥20 / ¥2 / ¥100 每 1M（未缓存输入 / 缓存命中 / 输出）")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("满额月参考 ≈ ¥162,000（2 亿 tokens/天 × 30 天，30% 未缓存 / 50% 缓存 / 20% 输出折算）")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("说明: Kimi Code 为订阅 / 加油包计费，此值为 K3 API 等效参考，非实际账单或返现。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(20)
        }
        .navigationTitle("羊毛进度")
    }

    private func barWidth(_ value: Double, tier: Double) -> CGFloat {
        let w = min(1.0, value / max(tier, 1))
        return CGFloat(w) * 220
    }
}
