import SwiftUI
import Combine

/// Coin / stock detail page with real Bitget candles (crypto) or a deterministic fallback chart.
struct CoinDetailView: View {
    let asset: DemoAsset
    let onBack: () -> Void
    let onTrade: () -> Void

    @EnvironmentObject private var store: AppStore
    @State private var granularity = "分时"
    @State private var candles: [Candle] = []

    private let granularities = ["分时", "15m", "1H", "4H", "1D"]

    private var current: DemoAsset {
        store.data.asset(asset.symbol) ?? asset
    }

    private var titleText: String {
        current.kind == "crypto" ? "\(current.symbol)/USDT" : current.name
    }

    private var priceString: String {
        let p = current.price
        let digits: Int
        if p < 0.001 {
            digits = 7
        } else if p < 1 {
            digits = 5
        } else if p < 10 {
            digits = 4
        } else if p < 1000 {
            digits = 3
        } else {
            digits = 2
        }
        return "$" + Fmt.price(p, maxDigits: digits)
    }

    private var high24: Double {
        max(candles.map(\.high).max() ?? current.price, current.price)
    }

    private var low24: Double {
        min(candles.map(\.low).min() ?? current.price, current.price)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            topBar
            priceHeader
            chartCard
            statsRow
            Spacer(minLength: 0)
            bottomButtons
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            load()
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
            load()
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 10) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 28, height: 32)
            }
            .buttonStyle(.plain)

            HStack(spacing: 6) {
                Text(titleText)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text(current.kindLabel)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.sub)
                    .padding(.horizontal, 4)
                    .frame(height: 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )
            }
            Spacer()
            Button {
                store.toggleFavorite(current.symbol)
            } label: {
                Image(systemName: current.favorite ? "star.fill" : "star")
                    .font(.system(size: 17))
                    .foregroundStyle(current.favorite ? Theme.text : Theme.sub)
            }
            .buttonStyle(.plain)
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 17))
                .foregroundStyle(Theme.text)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var priceHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(priceString)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(Fmt.percent(current.change))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(height: 24)
                    .background(
                        current.change >= 0 ? Theme.up : Theme.down,
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                    )
            }
            Text("\(current.name) · \(current.kindLabel)")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    // MARK: - Chart

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                ForEach(granularities, id: \.self) { item in
                    Button {
                        granularity = item
                        load()
                    } label: {
                        Text(item)
                            .font(.system(size: 13, weight: granularity == item ? .semibold : .regular))
                            .foregroundStyle(granularity == item ? Theme.text : Theme.sub)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            CandleChartView(candles: candles, lineMode: granularity == "分时")
                .frame(height: 230)
                .padding(.top, 4)
        }
        .padding(14)
        .background(Theme.tile.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var statsRow: some View {
        HStack(alignment: .top, spacing: 0) {
            statItem("24h 最高", priceText(high24))
            statItem("24h 最低", priceText(low24))
            statItem("24h 涨跌", Fmt.percent(current.change))
            statItem("24h 成交额", volumeText)
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private func statItem(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Theme.sub)
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func priceText(_ value: Double) -> String {
        Fmt.price(value, maxDigits: value < 1 ? 5 : 2)
    }

    private var volumeText: String {
        let v = max(abs(current.price * max(current.amount, 1) * 135.0), current.price > 100 ? 1_214_000_000 : 38_500_000)
        if v >= 1e8 {
            return String(format: "$%.2f亿", v / 1e8)
        }
        return String(format: "$%.2f万", v / 1e4)
    }

    // MARK: - Bottom

    private var bottomButtons: some View {
        HStack(spacing: 10) {
            Button(action: onTrade) {
                Text(current.kind == "crypto" ? "买入 \(current.symbol)" : "买入")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(Theme.cyanButton, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)

            Button(action: onTrade) {
                Text(current.kind == "crypto" ? "卖出 \(current.symbol)" : "卖出")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(Theme.pinkButton, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 10)
    }

    private func load() {
        let symbol = asset.symbol
        let price = current.price
        let change = current.change
        let title = granularity
        KlineService.shared.fetch(
            symbol: symbol,
            granularityTitle: title,
            fallbackPrice: price,
            fallbackChange: change
        ) { result in
            candles = result
        }
    }
}

/// Candlestick / line chart drawn with Canvas (no third-party charting dependency).
struct CandleChartView: View {
    let candles: [Candle]
    let lineMode: Bool

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                guard !candles.isEmpty else { return }
                let highs = candles.map(\.high)
                let lows = candles.map(\.low)
                let maxP = highs.max() ?? 1
                let minP = lows.min() ?? 0
                let range = max(maxP - minP, 0.000001)
                let topPad: CGFloat = 0.08
                let usable = size.height * (1 - topPad * 2)

                func y(_ value: Double) -> CGFloat {
                    let ratio = CGFloat((value - minP) / range)
                    return size.height * (1 - topPad) - ratio * usable
                }

                // horizontal grid
                for i in 0..<5 {
                    let gy = size.height * CGFloat(i) / 4
                    var p = Path()
                    p.move(to: CGPoint(x: 0, y: gy))
                    p.addLine(to: CGPoint(x: size.width, y: gy))
                    context.stroke(p, with: .color(Color(hex: 0xE9EBEE)), lineWidth: 0.6)
                }

                if lineMode {
                    var path = Path()
                    for (i, c) in candles.enumerated() {
                        let x = size.width * CGFloat(i) / CGFloat(max(candles.count - 1, 1))
                        let point = CGPoint(x: x, y: y(c.close))
                        if i == 0 {
                            path.move(to: point)
                        } else {
                            path.addLine(to: point)
                        }
                    }
                    context.stroke(path, with: .color(Theme.cyanButton), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
                } else {
                    let step = size.width / CGFloat(max(candles.count, 1))
                    let bodyWidth = max(step * 0.62, 1.4)
                    for (i, c) in candles.enumerated() {
                        let x = step * CGFloat(i) + step / 2
                        let up = c.close >= c.open
                        let color = up ? Theme.up : Theme.down
                        var wick = Path()
                        wick.move(to: CGPoint(x: x, y: y(c.high)))
                        wick.addLine(to: CGPoint(x: x, y: y(c.low)))
                        context.stroke(wick, with: .color(color), lineWidth: 0.8)
                        let yOpen = y(c.open)
                        let yClose = y(c.close)
                        let top = min(yOpen, yClose)
                        let height = max(abs(yOpen - yClose), 1.0)
                        let rect = CGRect(x: x - bodyWidth / 2, y: top, width: bodyWidth, height: height)
                        context.fill(Path(roundedRect: rect, cornerRadius: 0.5), with: .color(color))
                    }
                }
            }
        }
    }
}
