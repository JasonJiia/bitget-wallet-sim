import SwiftUI
import Combine
import UIKit

struct WalletHomeView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenDeposit: () -> Void
    let onOpenSearch: () -> Void
    let onOpenConsole: () -> Void
    let onOpenAmountEditor: () -> Void
    let onCopyAddress: () -> Void
    let onSwitchTab: (WalletTab) -> Void
    @Binding var isScrolledDown: Bool
    let scrollToTopToken: Int

    @State private var pagedIndex = 1
    @State private var newsFilter = "全部"
    @State private var sparklePulse = false

    private let bannerTimer = Timer.publish(every: 4.2, on: .main, in: .common).autoconnect()
    private let newsCategories = ["全部", "Crypto", "Meme", "观点", "行情异动"]

    private let quickGrid: [(title: String, kind: String, action: String)] = [
        ("充值", "arrow.down", "deposit"),
        ("发送", "arrow.up", "wallet"),
        ("扫一扫", "scan_custom", "wallet"),
        ("银行卡", "creditcard", "pay"),
        ("理财", "bag_custom", "wallet"),
        ("合约", "scale_custom", "trade"),
        ("DApp", "dapp_custom", "market"),
        ("全部", "grid_special", "market")
    ]

    /// Official videos: non-empty wallet shows 3 promo cards; empty wallet shows 5 onboarding cards.
    private var carouselCardIDs: [Int] {
        store.hasAssets ? [1, 4, 0] : [0, 1, 2, 3, 4]
    }

    private var bufferedCardIDs: [Int] {
        let cards = carouselCardIDs
        guard let first = cards.first, let last = cards.last else { return cards }
        return [last] + cards + [first]
    }

    private var logicalBannerIndex: Int {
        let count = carouselCardIDs.count
        guard count > 0 else { return 0 }
        return ((pagedIndex - 1) % count + count) % count
    }

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top header bar (compact alignment close to status bar)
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

            WalletRefreshScrollView(
                holdHeight: 76,
                threshold: 78,
                scrollToTopTrigger: scrollToTopToken,
                onScrollOffsetChange: { offset in
                    let down = offset < -260
                    if down != isScrolledDown {
                        isScrolledDown = down
                    }
                },
                onRefresh: {
                    store.refreshNow()
                }
            ) {
                VStack(alignment: .leading, spacing: 0) {
                    heroSection
                        .padding(.top, store.hasAssets ? 12 : 18)

                    quickActionsGrid
                        .padding(.horizontal, 12)
                        .padding(.top, store.hasAssets ? 24 : 26)

                    promoCarousel
                        .padding(.top, 22)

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
        .onChange(of: store.hasAssets) { _, _ in
            pagedIndex = 1
        }
    }

    // MARK: - Hero (Official non-empty left-aligned `$2` vs empty onboarding)

    @ViewBuilder
    private var heroSection: some View {
        if store.hasAssets {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Button(action: onOpenDrawer) {
                        HStack(spacing: 3) {
                            Text("\(store.data.emailMasked) (\(store.data.shortAddress))")
                                .font(.system(size: 13.5, weight: .regular))
                                .foregroundStyle(WalletTheme.sub)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .regular))
                                .foregroundStyle(WalletTheme.sub)
                        }
                    }
                    .buttonStyle(.plain)

                    Button(action: onCopyAddress) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 12))
                            .foregroundStyle(WalletTheme.sub)
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }

                Text(WalletFmt.homeBalance(store.totalBalanceUSD))
                    .font(.system(size: 34, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.text)
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 0.45) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onOpenAmountEditor()
                    }
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(spacing: 14) {
                heroWalletIllustration
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 0.45) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onOpenAmountEditor()
                    }
                Text("充值现金或加密货币开始使用")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(WalletTheme.text)
                    .padding(.top, 2)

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
    }

    private var heroWalletIllustration: some View {
        ZStack {
            // Subtle frosted shadow underneath wallet
            Ellipse()
                .fill(Color(hex: 0xD8F2F5).opacity(0.65))
                .frame(width: 112, height: 18)
                .offset(y: 43)

            // Peeking tokens: SHIB (left), NVDA (right), BTC (center top)
            WalletTokenIcon(symbol: "SHIB", size: 32)
                .rotationEffect(.degrees(-14))
                .offset(x: -24, y: -18)
            WalletTokenIcon(symbol: "NVDA", size: 30)
                .rotationEffect(.degrees(16))
                .offset(x: 26, y: -16)
            WalletTokenIcon(symbol: "BTC", size: 38)
                .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
                .offset(x: 0, y: -28)

            // Frosted ice-blue wallet body with subtle right vertical fold seam
            ZStack(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xC6F2F7), Color(hex: 0x90E2EE)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.white.opacity(0.80), lineWidth: 1.5)
                    )
                    .shadow(color: Color.black.opacity(0.07), radius: 10, y: 5)

                Rectangle()
                    .fill(Color.white.opacity(0.45))
                    .frame(width: 1.2)
                    .padding(.vertical, 12)
                    .padding(.trailing, 18)

                WalletChevronShape()
                    .fill(WalletTheme.chevronGradient)
                    .frame(width: 24, height: 30)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .offset(x: -2, y: 2)
            }
            .frame(width: 96, height: 68)
            .offset(y: 8)
        }
        .frame(height: 102)
    }

    // MARK: - 4x2 Quick Grid (official light-gray circular bases + custom icons)

    private var quickActionsGrid: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 4)
        return LazyVGrid(columns: cols, spacing: 18) {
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
                    VStack(spacing: 7) {
                        ZStack {
                            Circle()
                                .fill(WalletTheme.card)
                                .frame(width: 48, height: 48)
                            quickGridIcon(item.kind)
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

    @ViewBuilder
    private func quickGridIcon(_ kind: String) -> some View {
        switch kind {
        case "scan_custom":
            ScanLineIcon(color: WalletTheme.text, size: 20)
        case "bag_custom":
            WalletBagPlusIcon(color: WalletTheme.text, size: 20)
        case "scale_custom":
            ContractScaleIcon(color: WalletTheme.text, size: 20)
        case "dapp_custom":
            DAppHexIcon(color: WalletTheme.text, size: 20)
        case "grid_special":
            specialAllIcon
        default:
            Image(systemName: kind)
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(WalletTheme.text)
        }
    }

    private var specialAllIcon: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.5).frame(width: 7.5, height: 7.5)
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.5).frame(width: 7, height: 7).rotationEffect(.degrees(45))
            }
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.5).frame(width: 7.5, height: 7.5)
                RoundedRectangle(cornerRadius: 2).stroke(WalletTheme.text, lineWidth: 1.5).frame(width: 7.5, height: 7.5)
            }
        }
    }

    // MARK: - Seamless Infinite Promo Carousel

    private var promoCarousel: some View {
        let count = carouselCardIDs.count
        let items = bufferedCardIDs

        return VStack(spacing: 10) {
            TabView(selection: $pagedIndex) {
                ForEach(Array(items.enumerated()), id: \.offset) { offset, cardID in
                    bannerCard(id: cardID)
                        .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 102)
            .onReceive(bannerTimer) { _ in
                guard count > 1 else { return }
                withAnimation(.easeInOut(duration: 0.32)) {
                    pagedIndex += 1
                }
            }
            .onChange(of: pagedIndex) { _, newValue in
                guard count > 1 else { return }
                if newValue == 0 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                        var txn = Transaction()
                        txn.disablesAnimations = true
                        withTransaction(txn) {
                            if pagedIndex == 0 { pagedIndex = count }
                        }
                    }
                } else if newValue == count + 1 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                        var txn = Transaction()
                        txn.disablesAnimations = true
                        withTransaction(txn) {
                            if pagedIndex == count + 1 { pagedIndex = 1 }
                        }
                    }
                }
            }

            HStack(spacing: 5) {
                ForEach(0..<count, id: \.self) { i in
                    Capsule()
                        .fill(i == logicalBannerIndex ? WalletTheme.text : WalletTheme.muted.opacity(0.45))
                        .frame(width: i == logicalBannerIndex ? 14 : 7, height: 2.5)
                        .animation(.easeOut(duration: 0.2), value: logicalBannerIndex)
                }
            }
        }
    }

    @ViewBuilder
    private func bannerCard(id: Int) -> some View {
        switch id {
        case 0: bannerPreIPO
        case 1: bannerCashback
        case 2: bannerOneStop
        case 3: bannerIdleEarn
        default: bannerFestival
        }
    }

    private func bannerShell<Content: View>(bg: Color = WalletTheme.card, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(bg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 16)
    }

    /// Seamless unified split Long/Short capsule balanced on a cyan triangle fulcrum.
    private var bannerPreIPO: some View {
        bannerShell {
            HStack {
                Text("Kraken、Polymarket 等热门 pre-IPO 合约现已上线")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .lineSpacing(3)
                    .frame(maxWidth: 188, alignment: .leading)
                Spacer()
                VStack(spacing: 4) {
                    HStack(spacing: 0) {
                        Text("Long")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(width: 48, height: 26)
                            .background(WalletTheme.cyan)
                        Text("Short")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 26)
                            .background(Color(hex: 0xF25F8C))
                    }
                    .clipShape(Capsule())
                    .rotationEffect(.degrees(-4))

                    Path { p in
                        p.move(to: CGPoint(x: 10, y: 0))
                        p.addLine(to: CGPoint(x: 20, y: 12))
                        p.addLine(to: CGPoint(x: 0, y: 12))
                        p.closeSubpath()
                    }
                    .fill(WalletTheme.cyan)
                    .frame(width: 20, height: 12)
                }
            }
        }
    }

    private var bannerCashback: some View {
        bannerShell(bg: Color(hex: 0xE7F1FA)) {
            HStack {
                Text("领取 10% 额外返现 & 免费节日限定卡面")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .lineSpacing(3)
                    .frame(maxWidth: 195, alignment: .leading)
                Spacer()
                ZStack {
                    Image(systemName: "star.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(Color(hex: 0x4E8AE6))
                        .offset(x: -16, y: 12)
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(WalletTheme.chevronGradient)
                        .frame(width: 54, height: 34)
                        .rotationEffect(.degrees(-10))
                        .overlay(alignment: .trailing) {
                            WalletChevronShape().fill(.black).frame(width: 9, height: 11).padding(.trailing, 8)
                        }
                        .offset(x: 10, y: -5)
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

    /// Clean cyan gift card with white ribbon bow on the left side and UP TO 80% OFF on the right.
    private var bannerFestival: some View {
        bannerShell {
            HStack {
                Text("节日购物狂欢，精选商品低至 2 折")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .lineSpacing(3)
                    .frame(maxWidth: 185, alignment: .leading)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(WalletTheme.cyan)
                        .frame(width: 86, height: 50)
                        .overlay(alignment: .leading) {
                            ZStack {
                                Rectangle()
                                    .fill(Color.white.opacity(0.92))
                                    .frame(width: 7, height: 50)
                                    .offset(x: 18)
                                HStack(spacing: 1) {
                                    Ellipse()
                                        .stroke(Color.white, lineWidth: 2.2)
                                        .frame(width: 12, height: 8)
                                        .rotationEffect(.degrees(-25))
                                    Ellipse()
                                        .stroke(Color.white, lineWidth: 2.2)
                                        .frame(width: 12, height: 8)
                                        .rotationEffect(.degrees(25))
                                }
                                .offset(x: 11, y: -25)
                            }
                        }
                        .overlay(alignment: .trailing) {
                            VStack(alignment: .trailing, spacing: 1) {
                                Text("UP TO")
                                    .font(.system(size: 7.5, weight: .bold))
                                Text("80% OFF")
                                    .font(.system(size: 11, weight: .black))
                            }
                            .foregroundStyle(.black)
                            .padding(.trailing, 9)
                        }
                        .rotationEffect(.degrees(-6))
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
                                            .foregroundStyle(WalletTheme.sub)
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
