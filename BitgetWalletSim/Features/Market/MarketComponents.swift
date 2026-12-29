import SwiftUI

/// Green/pink breadth bar under the "加密货币" header on the market discover page.
struct BreadthBar: View {
    let up: Int
    let down: Int

    private var ratio: CGFloat {
        let total = max(up + down, 1)
        return CGFloat(up) / CGFloat(total)
    }

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.up)
                        .frame(width: max((geo.size.width - 3) * ratio, 0))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.down)
                }
            }
            .frame(height: 4)

            HStack {
                Text("涨 \(Fmt.price(Double(up), maxDigits: 0))")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.up)
                Spacer()
                Text("跌 \(Fmt.price(Double(down), maxDigits: 0))")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.down)
            }
        }
    }
}

struct MarketCryptoRow: View {
    let asset: DemoAsset

    private var priceString: String {
        let digits = asset.price < 10 ? 4 : 3
        return Fmt.price(asset.price, maxDigits: digits)
    }

    private func tagColor(_ tag: String) -> Color {
        if tag.contains("做空") || tag.contains("承压") {
            return Theme.down
        }
        return Theme.up
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            CoinIcon(symbol: asset.symbol, size: 30)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(asset.symbol)USDT")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Spacer(minLength: 6)
                    Text(priceString)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
                HStack(spacing: 6) {
                    ForEach(asset.tags, id: \.self) { tag in
                        TagChip(text: tag, color: tagColor(tag))
                    }
                    Spacer(minLength: 2)
                    Text(Fmt.percent(asset.change))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                }
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Text(asset.note)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.sub)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Theme.sub)
                }
            }
        }
    }
}

struct MarketStockRow: View {
    let asset: DemoAsset

    private func tagColor(_ tag: String) -> Color {
        if tag.contains("承压") || tag.contains("做空") {
            return Theme.down
        }
        return Theme.up
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            CoinIcon(symbol: asset.symbol, size: 30)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(asset.name)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text(asset.symbol)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sub)
                    Spacer(minLength: 6)
                    Text(Fmt.grouped(asset.price, digits: 2))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
                HStack(spacing: 6) {
                    ForEach(asset.tags, id: \.self) { tag in
                        TagChip(text: tag, color: tagColor(tag))
                    }
                    Spacer(minLength: 2)
                    Text(Fmt.percent(asset.change))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                }
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Text(asset.note)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.sub)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Theme.sub)
                }
            }
        }
    }
}

struct MarketAssetRow: View {
    let asset: DemoAsset
    var showSpark: Bool = false

    private var title: String {
        if asset.kind == "crypto" {
            return "\(asset.symbol)/USDT"
        }
        return asset.name
    }

    private var priceString: String {
        let p = asset.price
        let digits: Int
        if p < 0.001 {
            digits = 7
        } else if p < 1 {
            digits = 5
        } else if p < 10 {
            digits = 4
        } else {
            digits = 2
        }
        return Fmt.price(p, maxDigits: digits)
    }

    var body: some View {
        HStack(spacing: 10) {
            CoinIcon(symbol: asset.symbol, size: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                Text(asset.kindLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
            }
            Spacer(minLength: 4)
            if showSpark {
                Sparkline(
                    values: sparkSeries(seed: asset.symbol, up: asset.change >= 0),
                    color: asset.change >= 0 ? Theme.up : Theme.down
                )
                .frame(width: 44, height: 20)
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(priceString)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(Fmt.percent(asset.change))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
            }
        }
        .padding(.vertical, 8)
    }
}

struct OnchainCard: View {
    let asset: DemoAsset

    private var priceString: String {
        let p = asset.price
        let digits: Int
        if p < 0.001 {
            digits = 7
        } else if p < 1 {
            digits = 4
        } else {
            digits = 2
        }
        return "$" + Fmt.price(p, maxDigits: digits)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            CoinIcon(symbol: asset.symbol, size: 26)
            Spacer(minLength: 4)
            Text(asset.name)
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
                .lineLimit(1)
            Text(priceString)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(Fmt.percent(asset.change))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
        }
        .padding(10)
        .frame(width: 104, height: 112, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct RobotToolCard: View {
    let iconSymbol: String
    let title: String
    let subtitle: String
    let subtitleValue: String
    let bigValue: String
    let legendA: String
    let legendB: String
    let seed: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                CoinIcon(symbol: iconSymbol, size: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    HStack(spacing: 4) {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.sub)
                        Text(subtitleValue)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.up)
                    }
                }
                Spacer(minLength: 0)
            }
            HStack(alignment: .bottom, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(bigValue)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.up)
                    Text("30日累计收益率")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 3) {
                    ZStack {
                        Sparkline(
                            values: sparkSeries(seed: seed + "b", up: false),
                            color: Theme.sub.opacity(0.65),
                            lineWidth: 1.2
                        )
                        Sparkline(
                            values: sparkSeries(seed: seed, up: true),
                            color: Theme.up,
                            lineWidth: 1.6
                        )
                    }
                    .frame(width: 132, height: 34)
                    HStack(spacing: 8) {
                        legendDot(color: Theme.up, text: legendA)
                        legendDot(color: Theme.sub.opacity(0.7), text: legendB)
                    }
                }
            }
        }
        .padding(12)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 3) {
            RoundedRectangle(cornerRadius: 1)
                .fill(color)
                .frame(width: 8, height: 2)
            Text(text)
                .font(.system(size: 10))
                .foregroundStyle(Theme.sub)
        }
    }
}

/// Decorative commodity chart (gold / silver) with gradient bands and a black line.
struct CommodityChartView: View {
    let metric: String
    var series: [CGFloat]? = nil

    private let yLabels = ["3.2%", "1.7%", "0.1%", "-1.5%"]
    private let xLabels = ["2020/10/04", "2022/10/30", "2024/11/24", "2026/12/20"]
    private let defaultValues: [CGFloat] = [
        0.10, 0.08, 0.12, 0.09, 0.11, 0.10, 0.13, 0.12, 0.14, 0.13,
        0.16, 0.19, 0.24, 0.22, 0.28, 0.37, 0.43, 0.36, 0.44, 0.47,
        0.45, 0.50, 0.43, 0.48, 0.51, 0.46, 0.49, 0.52, 0.47, 0.44,
        0.47, 0.51, 0.48, 0.53, 0.50, 0.52, 0.47, 0.50, 0.55, 0.52,
        0.56, 0.53, 0.58, 0.61, 0.57, 0.60, 0.63, 0.59, 0.62, 0.66,
        0.63, 0.67, 0.70, 0.67, 0.71, 0.74, 0.72, 0.76, 0.79, 0.81,
        0.78, 0.83, 0.86
    ]

    private var caption: String {
        switch metric {
        case "美元指数":
            return "美元走强，利空黄金，美元走弱，利好黄金"
        case "通胀预期":
            return "通胀预期上行，利好黄金，通胀预期下行，利空黄金"
        default:
            return "TIPS 下行，利好黄金，TIPS 上行，利空黄金"
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .top, spacing: 4) {
                VStack(alignment: .leading) {
                    Text(yLabels[0])
                    Spacer(minLength: 0)
                    Text(yLabels[1])
                    Spacer(minLength: 0)
                    Text(yLabels[2])
                    Spacer(minLength: 0)
                    Text(yLabels[3])
                }
                .font(.system(size: 9))
                .foregroundStyle(Theme.sub)
                .frame(width: 30, height: 132, alignment: .leading)

                GeometryReader { geo in
                    ZStack {
                        VStack(spacing: 0) {
                            LinearGradient(
                                colors: [Theme.down.opacity(0.14), Theme.down.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: geo.size.height * 0.40)
                            Spacer(minLength: 0)
                            LinearGradient(
                                colors: [Theme.up.opacity(0.02), Theme.up.opacity(0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: geo.size.height * 0.34)
                        }
                        VStack(spacing: 0) {
                            Spacer().frame(height: geo.size.height * 0.40)
                            Rectangle()
                                .fill(Theme.sub.opacity(0.45))
                                .frame(height: 0.6)
                            Spacer(minLength: 0)
                        }
                        SparklineShape(values: series ?? defaultValues)
                            .stroke(Color(hex: 0x1A1A1A), style: StrokeStyle(lineWidth: 1.0, lineJoin: .round))
                    }
                }
                .frame(height: 132)

                VStack(alignment: .trailing) {
                    Text("70").padding(.top, 40)
                    Text("30").padding(.top, 30)
                    Spacer(minLength: 0)
                }
                .font(.system(size: 9))
                .foregroundStyle(Theme.sub)
                .frame(width: 18, height: 132, alignment: .trailing)
            }

            HStack(spacing: 0) {
                Spacer().frame(width: 34)
                ForEach(xLabels.indices, id: \.self) { index in
                    Text(xLabels[index])
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.sub)
                    if index < xLabels.count - 1 {
                        Spacer(minLength: 2)
                    }
                }
            }

            Text(caption)
                .font(.system(size: 11))
                .foregroundStyle(Theme.sub)
                .multilineTextAlignment(.center)
                .padding(.top, 2)
        }
    }
}

/// Abstract glass-like infinity illustration used by the "链上交易" hero page.
struct InfinityMark: View {
    var body: some View {
        ZStack {
            Image(systemName: "infinity")
                .font(.system(size: 96, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x9AA3A8),
                            Color(hex: 0xE8ECEF),
                            Color(hex: 0x8B949A),
                            Color(hex: 0x3FD9EE)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .rotationEffect(.degrees(-8))
                .shadow(color: Color(hex: 0x35D5EA).opacity(0.25), radius: 16, x: 0, y: 6)
            Image(systemName: "infinity")
                .font(.system(size: 60, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.35))
                .rotationEffect(.degrees(-8))
                .offset(x: -2, y: -4)
        }
    }
}

/// Tiny overlapping flag-style icon for FX pairs (e.g. USDJPY → 🇺🇸🇯🇵).
struct FxFlagIcon: View {
    let code: String

    private var flags: (String, String) {
        let map: [String: String] = [
            "USD": "🇺🇸",
            "EUR": "🇪🇺",
            "GBP": "🇬🇧",
            "AUD": "🇦🇺",
            "CNH": "🇨🇳",
            "CNY": "🇨🇳",
            "CHF": "🇨🇭",
            "JPY": "🇯🇵",
            "CAD": "🇨🇦",
            "HKD": "🇭🇰"
        ]
        let base = String(code.prefix(3))
        let quote = String(code.dropFirst(3))
        return (map[base] ?? "🏳️", map[quote] ?? "🏳️")
    }

    var body: some View {
        let pair = flags
        ZStack {
            Text(pair.0)
                .font(.system(size: 16))
                .offset(x: -5, y: 1)
            Text(pair.1)
                .font(.system(size: 16))
                .offset(x: 5, y: -1)
        }
        .frame(width: 28, height: 24)
    }
}
