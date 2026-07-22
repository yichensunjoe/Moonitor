import Foundation

/// 羊毛进度: estimates the Kimi K3 API-equivalent value (CNY) of token usage.
/// Prices are the official Kimi K3 platform rates (¥/1M tokens):
///   未缓存输入 ¥20 · 缓存命中 ¥2 · 输出 ¥100
/// Source: https://platform.kimi.com/docs/pricing/chat-k3.md
public struct TokenPricing: Codable, Equatable {
    public var uncachedInputPer1M: Double
    public var cachedInputPer1M: Double
    public var outputPer1M: Double
    public init(uncachedInputPer1M: Double, cachedInputPer1M: Double, outputPer1M: Double) {
        self.uncachedInputPer1M = uncachedInputPer1M
        self.cachedInputPer1M = cachedInputPer1M
        self.outputPer1M = outputPer1M
    }
}

public struct ValueEstimator {
    public var pricingByModel: [String: TokenPricing]

    public init(pricingByModel: [String: TokenPricing] = ValueEstimator.defaultPricing) {
        self.pricingByModel = pricingByModel
    }

    public func value(of usage: KimiUsage, model: String) -> Double {
        guard let p = pricingByModel[model] ?? pricingByModel.values.first else { return 0 }
        let uncached = Double(usage.inputOther) / 1_000_000 * p.uncachedInputPer1M
        let cached = Double(usage.inputCacheRead + usage.inputCacheCreation) / 1_000_000 * p.cachedInputPer1M
        let out = Double(usage.output) / 1_000_000 * p.outputPer1M
        return uncached + cached + out
    }

    public func value(of records: [UsageRecord]) -> Double {
        records.reduce(0) { $0 + value(of: $1.usage, model: $1.model) }
    }

    /// Official Kimi K3 platform rates (CNY per 1M tokens).
    public static let defaultPricing: [String: TokenPricing] = [
        "kimi-code/k3": TokenPricing(uncachedInputPer1M: 20.0, cachedInputPer1M: 2.0, outputPer1M: 100.0),
        "kimi-k3":      TokenPricing(uncachedInputPer1M: 20.0, cachedInputPer1M: 2.0, outputPer1M: 100.0),
        "k3":           TokenPricing(uncachedInputPer1M: 20.0, cachedInputPer1M: 2.0, outputPer1M: 100.0)
    ]

    /// CNY reference milestones for the progress bar. Kimi Code uses a
    /// subscription / fuel-pack model (not per-token billing), so these are a
    /// scan-scale reference, not a real break-even. 满额月参考 ≈ ¥162,000
    /// (2 亿 tokens/天 × 30 天, mix 30% 未缓存 / 50% 缓存 / 20% 输出 → ¥27/1M).
    public static let tiers: [(label: String, value: Double)] = [
        ("¥100", 100),
        ("¥1,000", 1_000),
        ("¥10,000", 10_000),
        ("满额月参考", 162_000)
    ]
}
