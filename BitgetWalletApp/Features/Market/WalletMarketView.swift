import SwiftUI

struct WalletMarketView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenSearch: () -> Void
    let onOpenConsole: () -> Void

    @State private var selectedCategory = "hot" // "fav", "hot", "main", "new"

    private var displayedCoins: [WalletMarketCoin] {
        switch selectedCategory {
        case "fav":
            return store.data.marketCoins.filter { $0.favorite }
        case "main":
            return store.data.marketCoins.filter { $0.category == "main" }
        case "new":
            return store.data.marketCoins.filter { $0.category == "new" }
        default:
            return store.data.marketCoins.filter { $0.category == "hot" }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar
            VStack(spacing: 6) {
                WalletBrandHeaderMark(onLongPress: onOpenConsole)
                    .padding(.top, 0)
                HStack(spacing: 10) {
                    Button(action: onOpenDrawer) {
                        RobotAvatarView(size: 36)
                    }
                    .buttonStyle(.plain)

                    Button(action: onOpenSearch) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(WalletTheme.sub)
                            Text("全局搜索")
                                .font(.system(size: 15))
                                .foregroundStyle(WalletTheme.sub)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(WalletTheme.card, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    WalletAIScanIcon(color: WalletTheme.text, size: 20)
                        .frame(width: 32, height: 32)
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 8)
            .background(WalletTheme.bg)
            .zIndex(2)

            WalletRefreshScrollView(holdHeight: 76, threshold: 78, onRefresh: {
                store.refreshNow()
            }) {
                VStack(alignment: .leading, spacing: 18) {
                    overviewCards
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                    categoryPillsRow

                    cryptoRankingSection
                        .padding(.horizontal, 16)
                }
                .padding(.bottom, 108)
            }
        }
        .background(WalletTheme.bg.ignoresSafeArea())
    }

    // MARK: - Overview Dual Cards (left-aligned chevron + 2-line left-aligned rows)

    private var overviewCards: some View {
        HStack(spacing: 12) {
            // Left: Crypto Market + Fear/Greed Gauge
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 4) {
                    Text("加密行情")
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(WalletTheme.muted)
                    Spacer()
                }

                FearGreedGaugeView(
                    value: store.data.fearGreedValue,
                    label: store.data.fearGreedLabel
                )
                .frame(height: 62)
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 9) {
                    miniCoinRow(symbol: "BTC")
                    miniCoinRow(symbol: "ETH")
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            // Right: Stock Indices
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 4) {
                    Text("股票行情")
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(WalletTheme.muted)
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 11) {
                    ForEach(store.data.stockIndices) { idx in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                WalletTokenIcon(symbol: idx.symbol, size: 18)
                                Text(idx.name)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(WalletTheme.text)
                                    .lineLimit(1)
                            }
                            HStack(spacing: 5) {
                                Text(WalletFmt.plainIndex(idx.price))
                                    .font(.system(size: 11.5))
                                    .monospacedDigit()
                                    .foregroundStyle(WalletTheme.sub)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text(WalletFmt.percent(idx.change))
                                    .font(.system(size: 11, weight: .regular))
                                    .monospacedDigit()
                                    .foregroundStyle(idx.change >= 0 ? WalletTheme.up : WalletTheme.down)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .padding(.top, 2)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func miniCoinRow(symbol: String) -> some View {
        let h = store.holding(symbol: symbol)
        let price = h?.price ?? 0
        let chg = h?.change ?? 0
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                WalletTokenIcon(symbol: symbol, size: 18)
                Text(symbol)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
            }
            HStack(spacing: 5) {
                Text(WalletFmt.usdPrice(price))
                    .font(.system(size: 11, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.sub)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(WalletFmt.percent(chg))
                    .font(.system(size: 11, weight: .regular))
                    .monospacedDigit()
                    .foregroundStyle(chg >= 0 ? WalletTheme.up : WalletTheme.down)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - 4 Horizontal Category Pills (pastel circle + dark black glyph)

    private var categoryPillsRow: some View {
        let pills: [(title: String, kind: String, bg: Color)] = [
            ("代币", "b", Color(hex: 0xEAF2FF)),
            ("股票", "bar", Color(hex: 0xFFF7E0)),
            ("合约", "scale", Color(hex: 0xE6F9FA)),
            ("预测市场", "sparkle", Color(hex: 0xF2ECFF))
        ]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(pills, id: \.title) { pill in
                    HStack(spacing: 6) {
                        ZStack {
                            Circle().fill(pill.bg).frame(width: 22, height: 22)
                            pillGlyph(pill.kind)
                        }
                        Text(pill.title)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(WalletTheme.text)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .background(WalletTheme.card, in: Capsule())
                }
            }
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func pillGlyph(_ kind: String) -> some View {
        switch kind {
        case "b":
            Text("₿")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(WalletTheme.text)
        case "bar":
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(WalletTheme.text)
        case "scale":
            ContractScaleIcon(color: WalletTheme.text, size: 12)
        default:
            Image(systemName: "sparkle")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(WalletTheme.text)
        }
    }

    // MARK: - Crypto Ranking Section

    private var cryptoRankingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                Text("加密货币")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(WalletTheme.text)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(WalletTheme.muted)
            }

            HStack(spacing: 8) {
                Button {
                    selectedCategory = "fav"
                } label: {
                    Image(systemName: "star.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(selectedCategory == "fav" ? WalletTheme.text : WalletTheme.muted)
                        .frame(width: 30, height: 28)
                        .background(selectedCategory == "fav" ? WalletTheme.card : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)

                subTab("热门", key: "hot")
                subTab("主流币", key: "main")
                subTab("新币精选", key: "new")
                Spacer()
            }

            VStack(spacing: 0) {
                ForEach(displayedCoins) { coin in
                    HStack(spacing: 12) {
                        WalletTokenIcon(symbol: coin.symbol, chain: coin.chain, size: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(coin.symbol)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(WalletTheme.text)
                            Text(WalletFmt.marketCapCN(coin.marketCapUSD))
                                .font(.system(size: 12))
                                .foregroundStyle(WalletTheme.sub)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            FlashPriceText(
                                text: WalletFmt.usdPrice(coin.price),
                                flash: store.flashTick["M_" + coin.symbol],
                                font: .system(size: 16, weight: .medium),
                                defaultColor: WalletTheme.text
                            )
                            Text(WalletFmt.percent(coin.change))
                                .font(.system(size: 12.5, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(coin.change >= 0 ? WalletTheme.up : WalletTheme.down)
                        }
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                    .onLongPressGesture {
                        store.toggleFavorite(coin.symbol)
                    }
                }
            }
        }
    }

    private func subTab(_ title: String, key: String) -> some View {
        Button {
            selectedCategory = key
        } label: {
            Text(title)
                .font(.system(size: 14, weight: selectedCategory == key ? .medium : .regular))
                .foregroundStyle(selectedCategory == key ? WalletTheme.text : WalletTheme.sub)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(selectedCategory == key ? WalletTheme.card : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 5-segment rainbow semi-circle Fear & Greed gauge matching the refer video.
struct FearGreedGaugeView: View {
    let value: Int
    let label: String

    private let colors: [Color] = [
        Color(hex: 0xEB4D5C),
        Color(hex: 0xF58A38),
        Color(hex: 0xF5C738),
        Color(hex: 0x7CE85E),
        Color(hex: 0x00B578)
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let radius = min(w * 0.44, 48.0)
            let center = CGPoint(x: w / 2, y: radius + 6)
            let clampedInt = max(0, min(100, value))
            let clamped = Double(clampedInt) / 100.0
            let segmentIdx = min(4, max(0, clampedInt / 20))
            let activeColor = colors[segmentIdx]
            let angleRad = Double.pi * (1.0 - clamped)
            let dotX = center.x + CGFloat(cos(angleRad)) * radius
            let dotY = center.y - CGFloat(sin(angleRad)) * radius

            ZStack {
                ForEach(0..<5, id: \.self) { i in
                    let start = Double(i) * 0.2 + 0.015
                    let end = Double(i + 1) * 0.2 - 0.015
                    Path { p in
                        p.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(180 + start * 180),
                            endAngle: .degrees(180 + end * 180),
                            clockwise: false
                        )
                    }
                    .stroke(colors[i], style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                }

                // Active-segment-tinted ring around white indicator dot
                Circle()
                    .fill(.white)
                    .frame(width: 11, height: 11)
                    .overlay(Circle().stroke(activeColor, lineWidth: 2.5))
                    .position(x: dotX, y: dotY)

                VStack(spacing: 1) {
                    Text("\(value)")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(WalletTheme.text)
                    Text(label)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(WalletTheme.sub)
                }
                .position(x: center.x, y: center.y - 10)
            }
        }
    }
}
