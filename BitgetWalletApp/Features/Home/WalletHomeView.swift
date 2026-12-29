import SwiftUI
import Combine

struct WalletHomeView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenDeposit: () -> Void
    let onOpenSearch: () -> Void
    let onOpenConsole: () -> Void
    let onSwitchTab: (WalletTab) -> Void

    @State private var bannerIndex = 2
    @State private var newsFilter = "全部"
    @State private var sparklePulse = false

    private let bannerTimer = Timer.publish(every: 5.0, on: .main, in: .common).autoconnect()
    private let newsCategories = ["全部", "Crypto", "观点", "行情异动"]

    private let quickGrid: [(title: String, icon: String, action: String)] = [
        ("充值", "arrow.down", "deposit"),
        ("发送", "arrow.up", "wallet"),
        ("扫一扫", "viewfinder", "wallet"),
        ("银行卡", "creditcard", "pay"),
        ("理财", "bag.badge.plus", "wallet"),
        ("合约", "scale.3d", "trade"),
        ("DApp", "hexagon", "market"),
        ("全部", "grid_special", "market")
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top header bar (never scrolls on pull-to-refresh)
            VStack(spacing: 8) {
                WalletBrandHeaderMark(onLongPress: onOpenConsole)
                    .padding(.top, 2)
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

                    Button(action: onOpenDeposit) {
                        Image(systemName: "gift")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(WalletTheme.text)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 8)
            .background(WalletTheme.bg)
            .zIndex(2)

            WalletRefreshScrollView(holdHeight: 76, threshold: 78, onRefresh: {
                store.refreshNow()
            }) {
                VStack(alignment: .leading, spacing: 0) {
                    heroSection
                        .padding(.top, 20)

                    quickActionsGrid
                        .padding(.horizontal, 12)
                        .padding(.top, 28)

                    promoCarousel
                        .padding(.top, 24)

                    newsSection
                        .padding(.top, 24)
                        .padding(.horizontal, 16)
                }
                .padding(.bottom, 108)
            }
        }
        .background(WalletTheme.bg.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                sparklePulse = true
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 14) {
            if store.hasAssets {
                let split = WalletFmt.splitUSD(store.totalBalanceUSD)
                VStack(spacing: 6) {
                    Text("总资产估值")
                        .font(.system(size: 13))
                        .foregroundStyle(WalletTheme.sub)
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(split.integer)
                            .font(.system(size: 38, weight: .bold))
                            .foregroundStyle(WalletTheme.text)
                        Text(split.fraction)
                            .font(.system(size: 38, weight: .bold))
                            .foregroundStyle(WalletTheme.muted)
                    }
                    .monospacedDigit()
                }
                .padding(.top, 8)
            } else {
                heroWalletIllustration
                Text("充值现金或加密货币开始使用")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(WalletTheme.text)
                    .padding(.top, 2)
            }

            Button(action: onOpenDeposit) {
                Text("去充值")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .frame(width: 242, height: 48)
                    .background(WalletTheme.ctaBg, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }

    private var heroWalletIllustration: some View {
        ZStack {
            // Soft radial glow behind wallet
            Ellipse()
                .fill(Color(hex: 0xCFF6FA).opacity(0.65))
                .frame(width: 120, height: 22)
                .offset(y: 44)

            // Peeking tokens: SHIB (left), BTC (center top), NVDA (right)
            WalletTokenIcon(symbol: "SHIB", size: 32)
                .rotationEffect(.degrees(-14))
                .offset(x: -24, y: -18)
            WalletTokenIcon(symbol: "NVDA", size: 30)
                .rotationEffect(.degrees(16))
                .offset(x: 26, y: -16)
            WalletTokenIcon(symbol: "BTC", size: 38)
                .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
                .offset(x: 0, y: -28)

            // Wallet body
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xB8F3FA), Color(hex: 0x7CE3F2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 96, height: 68)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.75), lineWidth: 1.5)
                )
                .shadow(color: Color(hex: 0x14E0F0).opacity(0.24), radius: 12, y: 6)
                .overlay {
                    WalletChevronShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x1CE3F5), Color(hex: 0x05BBD1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 24, height: 30)
                        .offset(x: 2, y: 2)
                }
                .offset(y: 8)
        }
        .frame(height: 102)
    }

    // MARK: - 4x2 Quick Grid

    private var quickActionsGrid: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 4)
        return LazyVGrid(columns: cols, spacing: 20) {
            ForEach(quickGrid, id: \.title) { item in
                Button {
                    switch item.action {
                    case "deposit": onOpenDeposit()
                    case "pay": onSwitchTab(.pay)
                    case "trade": onSwitchTab(.trade)
                    case "market": onSwitchTab(.market)
                    default: onSwitchTab(.wallet)
                    }
                } label: {
                    VStack(spacing: 8) {
                        if item.icon == "grid_special" {
                            specialAllIcon
                        } else {
                            Image(systemName: item.icon)
                                .font(.system(size: 21, weight: .regular))
                                .foregroundStyle(WalletTheme.text)
                                .frame(height: 24)
                        }
                        Text(item.title)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(WalletTheme.text)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var specialAllIcon: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.6).frame(width: 8, height: 8)
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.6).frame(width: 7.5, height: 7.5).rotationEffect(.degrees(45))
            }
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.6).frame(width: 8, height: 8)
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.6).frame(width: 8, height: 8)
            }
        }
        .frame(height: 24)
    }

    // MARK: - 5-Card Promo Carousel

    private var promoCarousel: some View {
        VStack(spacing: 10) {
            TabView(selection: $bannerIndex) {
                bannerPreIPO.tag(0)
                bannerCashback.tag(1)
                bannerOneStop.tag(2)
                bannerIdleEarn.tag(3)
                bannerFestival.tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 104)
            .onReceive(bannerTimer) { _ in
                withAnimation(.easeInOut(duration: 0.35)) {
                    bannerIndex = (bannerIndex + 1) % 5
                }
            }

            HStack(spacing: 5) {
                ForEach(0..<5, id: \.self) { i in
                    Capsule()
                        .fill(i == bannerIndex ? WalletTheme.text : WalletTheme.muted.opacity(0.45))
                        .frame(width: i == bannerIndex ? 14 : 6, height: 3.5)
                        .animation(.easeOut(duration: 0.2), value: bannerIndex)
                }
            }
        }
    }

    private func bannerShell<Content: View>(bg: Color = WalletTheme.card, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(bg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 16)
    }

    private var bannerPreIPO: some View {
        bannerShell {
            HStack {
                Text("Kraken、Polymarket 等热门 pre-IPO 合约现已上线")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .lineSpacing(3)
                    .frame(maxWidth: 190, alignment: .leading)
                Spacer()
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Text("Long")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(WalletTheme.cyan, in: RoundedRectangle(cornerRadius: 6))
                        Text("Short")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color(hex: 0xF25F8C), in: RoundedRectangle(cornerRadius: 6))
                    }
                    .rotationEffect(.degrees(-6))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(WalletTheme.cyan.opacity(0.65))
                        .frame(width: 78, height: 5)
                }
            }
        }
    }

    private var bannerCashback: some View {
        bannerShell(bg: Color(hex: 0xE7F1FA)) {
            HStack {
                Text("领取 10% 额外返现 & 免费节日限定卡面")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .lineSpacing(3)
                    .frame(maxWidth: 195, alignment: .leading)
                Spacer()
                ZStack {
                    Image(systemName: "star.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(Color(hex: 0x4E8AE6))
                        .offset(x: -16, y: 12)
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(
                            LinearGradient(colors: [Color(hex: 0x56F2FF), Color(hex: 0x05BBD1)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 52, height: 34)
                        .rotationEffect(.degrees(-10))
                        .overlay(alignment: .trailing) {
                            WalletChevronShape().fill(.black).frame(width: 9, height: 11).padding(.trailing, 8)
                        }
                        .offset(x: 12, y: -6)
                }
            }
        }
    }

    private var bannerOneStop: some View {
        bannerShell {
            HStack {
                Text("所有资产，一站交易")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Spacer()
                ZStack {
                    WalletTokenIcon(symbol: "BTC", size: 22).offset(x: -24, y: -18)
                    WalletTokenIcon(symbol: "NVDA", size: 20).offset(x: 24, y: -18)
                    WalletTokenIcon(symbol: "SHIB", size: 18).offset(x: 28, y: 18)
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(WalletTheme.cyan)
                        .frame(width: 50, height: 40)
                        .overlay {
                            WalletChevronShape().fill(.black).frame(width: 14, height: 17)
                        }
                }
                .frame(width: 82, height: 68)
            }
        }
    }

    private var bannerIdleEarn: some View {
        bannerShell {
            HStack {
                Text("让闲钱每天多一点")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Spacer()
                ZStack {
                    Circle()
                        .fill(WalletTheme.cyan)
                        .frame(width: 50, height: 50)
                        .overlay {
                            Text("$")
                                .font(.system(size: 26, weight: .black))
                                .foregroundStyle(.black)
                        }
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(WalletTheme.lime)
                        .scaleEffect(sparklePulse ? 1.25 : 0.72)
                        .offset(x: -30, y: -18)
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(WalletTheme.lime)
                        .scaleEffect(sparklePulse ? 0.7 : 1.25)
                        .offset(x: 28, y: -14)
                    Image(systemName: "sparkle")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(WalletTheme.lime)
                        .scaleEffect(sparklePulse ? 1.18 : 0.75)
                        .offset(x: 28, y: 20)
                }
                .frame(width: 80, height: 68)
            }
        }
    }

    private var bannerFestival: some View {
        bannerShell {
            HStack {
                Text("节日购物狂欢，精选商品低至 2 折")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .lineSpacing(3)
                    .frame(maxWidth: 185, alignment: .leading)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(WalletTheme.cyan)
                        .frame(width: 78, height: 48)
                        .overlay {
                            VStack(spacing: 1) {
                                Text("UP TO")
                                    .font(.system(size: 8, weight: .bold))
                                Text("80% OFF")
                                    .font(.system(size: 11, weight: .black))
                            }
                            .foregroundStyle(.black)
                        }
                        .rotationEffect(.degrees(-8))
                    Image(systemName: "gift.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color(hex: 0x05808E))
                        .offset(x: -26, y: -22)
                }
            }
        }
    }

    // MARK: - "此刻发生" Feed

    private var filteredNews: [WalletNewsItem] {
        guard newsFilter != "全部" else { return store.data.news }
        return store.data.news.filter { $0.category == newsFilter }
    }

    private var newsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("此刻发生")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(WalletTheme.sub)
                Spacer()
                Menu {
                    ForEach(newsCategories, id: \.self) { cat in
                        Button(cat) { newsFilter = cat }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(newsFilter)
                            .font(.system(size: 13))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .regular))
                    }
                    .foregroundStyle(WalletTheme.sub)
                }
            }

            VStack(spacing: 20) {
                ForEach(filteredNews) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(item.title)
                            .font(.system(size: 15.5, weight: .medium))
                            .foregroundStyle(WalletTheme.text)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(item.tickers) { ticker in
                                    HStack(spacing: 6) {
                                        WalletTokenIcon(symbol: ticker.symbol, size: 18)
                                        Text(ticker.symbol)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(WalletTheme.text)
                                        Text(WalletFmt.usdPrice(ticker.price))
                                            .font(.system(size: 12))
                                            .monospacedDigit()
                                            .foregroundStyle(WalletTheme.text)
                                        Text(WalletFmt.percent(ticker.change))
                                            .font(.system(size: 12, weight: .regular))
                                            .monospacedDigit()
                                            .foregroundStyle(ticker.change >= 0 ? WalletTheme.up : WalletTheme.down)
                                    }
                                    .padding(.horizontal, 10)
                                    .frame(height: 28)
                                    .background(WalletTheme.card, in: Capsule())
                                }
                            }
                        }

                        HStack(spacing: 10) {
                            Text(item.timeText)
                            Text(item.category)
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(WalletTheme.sub)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
