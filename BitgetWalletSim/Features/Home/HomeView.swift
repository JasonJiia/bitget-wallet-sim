import SwiftUI

struct HomeView: View {
    enum HomeSheet: String, Identifiable {
        case addWatchlist
        case deposit
        case search
        var id: String { rawValue }
    }

    var onNavigate: (AppTab, String) -> Void = { _, _ in }
    @EnvironmentObject private var store: AppStore
    @State private var selectedCategory = "自选"
    @State private var selectedFeed = "活动"
    @State private var homeSheet: HomeSheet?
    @State private var showProfile = false
    @State private var feedCategory = "全部"
    @StateObject private var refreshState = PullToRefreshState()

    private let categories = ["自选", "现货", "合约", "股票", "大宗商品", "指数", "外汇"]
    private let feedTabs = ["社区", "直播", "公告", "要闻", "活动", "快讯", "学院"]
    private let tileSymbols = ["BTC", "NVDA", "ANT", "XAU"]
    private let watchCryptoSymbols = ["BTC", "XRP", "SOL", "USDGO"]
    private let watchStockSymbols = ["QQQ", "MU", "NVDA", "ANT"]
    private let quickEntries: [(String, String)] = [
        ("理财狂欢季", "chart.line.uptrend.xyaxis"),
        ("福利中心", "gift.fill"),
        ("邀请好友", "person.badge.plus"),
        ("合约活动", "doc.text.fill"),
        ("C2C买币", "person.2.fill"),
        ("更多", "square.grid.2x2.fill")
    ]

    var body: some View {
        ZStack {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        ScrollOffsetMarker(space: "homeScroll")
                        topBar
                        VStack(alignment: .leading, spacing: 0) {
                            valuationBlock
                            if store.data.showPromoBanner {
                                promoBox
                            }
                            quickEntriesRow
                            tileGrid
                            adBanner
                            categoryTabs
                            categoryContent
                        }
                        .offset(y: refreshState.isRefreshing ? 110 : 0)
                        .animation(.easeOut(duration: 0.22), value: refreshState.isRefreshing)
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 100)
                }
                .coordinateSpace(name: "homeScroll")
                .background(Theme.bg)
                .overlay(alignment: .top) {
                    BitgetRefreshIndicator(
                        progress: refreshState.indicatorProgress,
                        isRefreshing: refreshState.isRefreshing
                    )
                    .padding(.top, 58)
                }
                .onPreferenceChange(ScrollOffsetPreferenceKey.self) { minY in
                    refreshState.handle(minY: minY) {
                        store.refreshNow()
                    }
                }
                .onAppear {
                    if let feed = UserDefaults.standard.string(forKey: "homeFeed"),
                       feedTabs.contains(feed) {
                        selectedFeed = feed
                    }
                    if UserDefaults.standard.bool(forKey: "homeScrollToFeed") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            withAnimation {
                                proxy.scrollTo("feedSection", anchor: .top)
                            }
                        }
                    }
                    if homeSheet == nil, let sheet = UserDefaults.standard.string(forKey: "initialSheet") {
                        if sheet == "search" {
                            homeSheet = .search
                        } else if sheet == "deposit" {
                            homeSheet = .deposit
                        }
                    }
                }
            }
            .offset(x: showProfile ? -72 : 0)
            .animation(.easeInOut(duration: 0.32), value: showProfile)

            if showProfile {
                ProfileView(
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.32)) {
                            showProfile = false
                        }
                    },
                    onNavigate: { tab, segment in
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showProfile = false
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            onNavigate(tab, segment)
                        }
                    }
                )
                .environmentObject(store)
                .transition(.move(edge: .trailing))
                .zIndex(2)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 30)
                        .onEnded { value in
                            if value.translation.width > 80 {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    showProfile = false
                                }
                            }
                        }
                )
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.32), value: showProfile)
        .sheet(item: $homeSheet) { sheet in
            switch sheet {
            case .addWatchlist:
                AddWatchlistSheet()
                    .environmentObject(store)
            case .deposit:
                FundsSheet(action: .deposit)
                    .environmentObject(store)
            case .search:
                SearchView()
                    .environmentObject(store)
            }
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                showProfile = true
            } label: {
                BitgetLogoMark(size: 26)
            }
            .buttonStyle(.plain)
            Button {
                homeSheet = .search
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.sub)
                    Text(store.data.searchHint)
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.muted)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)

            HStack(spacing: 5) {
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 12, weight: .semibold))
                Text("美股")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(Theme.tile, in: Capsule())

            Image(systemName: "bell.fill")
                .font(.system(size: 18))
                .foregroundStyle(Theme.text)
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(Theme.brand)
                        .frame(width: 6, height: 6)
                        .offset(x: 1, y: -1)
                }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Valuation

    private var valuationBlock: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text("总资产估值")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.sub)
                    Image(systemName: "eye")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.sub)
                }
                Button {
                    store.valuationInUSDT.toggle()
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(store.valuationInUSDT
                             ? Fmt.price(store.data.totalValuationUSDT, maxDigits: 2)
                             : Fmt.grouped(store.data.totalValuationBTC, digits: 5))
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(Theme.text)
                            .minimumScaleFactor(0.55)
                            .lineLimit(1)
                        Text(store.valuationInUSDT ? "USDT" : "BTC")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        Image(systemName: "arrowtriangle.down.fill")
                            .font(.system(size: 7))
                            .foregroundStyle(Theme.text)
                    }
                }
                .buttonStyle(.plain)
                Text("≈ \(Fmt.grouped(store.data.totalValuationCNY)) CNY")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
            }
            Spacer(minLength: 6)
            Button {
                homeSheet = .deposit
            } label: {
                Text("充值/C2C")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 86, height: 32)
                    .background(Theme.blackButton, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.top, 22)
        }
        .padding(.horizontal, 16)
        .padding(.top, 30)
    }

    // MARK: - Promo

    private var promoBox: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 0) {
                Text(store.data.promoLeadText).foregroundStyle(Theme.text)
                Text(store.data.promoThresholdText).foregroundStyle(Theme.brand)
                Text(store.data.promoMiddleText).foregroundStyle(Theme.text)
                Text(store.data.promoRewardText).foregroundStyle(Theme.brand)
                Text(store.data.promoTrailText).foregroundStyle(Theme.text)
            }
            .font(.system(size: 13, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            PromoCountdownText(store.data.promoCountdownText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .frame(height: 45)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color(hex: 0xECECEC), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    // MARK: - Quick entries

    private var quickEntriesRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 9) {
                ForEach(quickEntries.indices, id: \.self) { index in
                    let item = quickEntries[index]
                    Button {
                        handleQuickEntry(item.0)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: item.1)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(Theme.text)
                                .frame(height: 20)
                            Text(item.0)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.text)
                                .fixedSize()
                        }
                        .frame(width: 60)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 38)
    }

    private func handleQuickEntry(_ title: String) {
        switch title {
        case "理财狂欢季":
            onNavigate(.assets, "")
        case "合约活动":
            onNavigate(.trade, "合约")
        case "C2C买币":
            onNavigate(.trade, "闪兑")
        case "更多":
            showProfile = true
        default:
            break
        }
    }

    // MARK: - Tiles

    private var tileGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10)
            ],
            spacing: 10
        ) {
            ForEach(tileSymbols, id: \.self) { symbol in
                if let asset = store.data.asset(symbol) {
                    HomeTileView(asset: asset, spark: store.sparkline(for: symbol))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }

    // MARK: - Ad banner

    private var adBanner: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.tile)
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 27))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: 0xC9CDD3), Color(hex: 0x7C828B)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 4) {
                Text("美股投资家 | $200,000 英伟达空投")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.sub)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("买美股得$10免费股票，邀请好友最高抽$500")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing) {
                Text("4/8")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Spacer()
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 90)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
        )
        .overlay(alignment: .bottomTrailing) {
            MascotBadge(size: 22)
                .offset(x: -8, y: -4)
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
    }

    // MARK: - Category tabs

    private var categoryTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .bottom, spacing: 16) {
                ForEach(categories, id: \.self) { cat in
                    Button {
                        selectedCategory = cat
                    } label: {
                        VStack(spacing: 6) {
                            HStack(spacing: 2) {
                                Text(cat)
                                    .font(.system(size: 17, weight: selectedCategory == cat ? .bold : .regular))
                                    .foregroundStyle(selectedCategory == cat ? Theme.text : Theme.sub)
                                if cat == "股票" {
                                    Circle()
                                        .fill(Theme.brand)
                                        .frame(width: 4, height: 4)
                                        .offset(y: -7)
                                }
                            }
                            Rectangle()
                                .fill(selectedCategory == cat ? Theme.text : Color.clear)
                                .frame(width: 18, height: 2.5)
                                .clipShape(Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 35)
    }

    // MARK: - Category content

    @ViewBuilder
    private var categoryContent: some View {
        switch selectedCategory {
        case "自选":
            watchlistSection
        case "现货":
            simpleList(kind: "crypto", title: "加密货币 · 现货")
        case "合约":
            simpleList(kind: "crypto", title: "加密货币 · 合约")
        case "股票":
            simpleList(kinds: ["stock", "etf"], title: "股票")
        case "大宗商品":
            simpleList(kinds: ["metal", "related"], title: "大宗商品")
        case "指数":
            simpleList(kind: "index", title: "指数")
        default:
            simpleList(kind: "fx", title: "外汇")
        }
    }

    private var watchlistSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader("加密货币", trailing: "最热门")
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(watchAssets(watchCryptoSymbols)) { asset in
                    WatchCryptoCard(asset: asset) { toggleFavorite(asset.symbol) }
                }
            }
            .padding(.top, 10)

            sectionHeader("股票", trailing: "最热门")
                .padding(.top, 20)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(watchAssets(watchStockSymbols)) { asset in
                    WatchStockCard(asset: asset) { toggleFavorite(asset.symbol) }
                }
            }
            .padding(.top, 10)

            Button {
                homeSheet = .addWatchlist
            } label: {
                Text("加入自选")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(Theme.blackButton, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.top, 16)

            Button {
                homeSheet = .addWatchlist
            } label: {
                Text("自主添加")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.top, 8)

            feedTabBar
                .padding(.top, 22)
                .id("feedSection")

            feedContent
                .padding(.top, 12)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    @ViewBuilder
    private var feedContent: some View {
        if selectedFeed == "活动" {
            VStack(spacing: 10) {
                FeedPromoCard(
                    icon: "gift.fill",
                    title: "您有福利金奖励还未领取，可以直接兑换 USDT>>",
                    chip: "福利中心"
                )
                FeedPromoCard(
                    icon: "cpu",
                    title: "AI Playbook：入金享100%大额券返现",
                    chip: "点击领10,000U大额券"
                )
                FeedPromoCard(
                    icon: "dollarsign.circle.fill",
                    title: "美债增强套利产品 8%-15% APR",
                    chip: "5万起投 | 美债打底 | 坐享机构级稳健理财"
                )
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["全部", "加密货币", "股票", "商品外汇", "宏观"], id: \.self) { chip in
                            Button {
                                feedCategory = chip
                            } label: {
                                Text(chip)
                                    .font(.system(size: 12, weight: feedCategory == chip ? .semibold : .regular))
                                    .foregroundStyle(feedCategory == chip ? Theme.text : Theme.sub)
                                    .padding(.horizontal, 8)
                                    .frame(height: 26)
                                    .background(
                                        feedCategory == chip ? Theme.tile : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                ForEach(feedNews.indices, id: \.self) { index in
                    let item = feedNews[index]
                    FeedNewsCard(title: item.0, source: item.1, time: item.2, icon: item.3, imageName: item.4)
                }
            }
        }
    }

    private var feedNews: [(String, String, String, String, String)] {
        [
            ("🔥 Bitget 美股热点狙击 | 2026.12.29 主线：芯片出口管制落地 | 中美博弈·稀土反制·设备股反弹·古巴打击", "Bitget", "1小时前", "chart.line.uptrend.xyaxis", "NewsThumb1"),
            ("Bitget UEX 日报 | 美军空袭古巴，黄金跌破3,600美元，Mt. Gox关联钱包转出逾3万枚BTC", "Bitget", "1小时前", "bitcoinsign.circle.fill", "NewsThumb2"),
            ("《全球市场》亚股上涨，市场寄望古巴紧张局势不会持续太久", "路透社", "2小时前", "airplane", "NewsThumb3"),
            ("估值逼近重置成本，CoreWeave成并购资本口中的“肥肉”", "华尔街见闻", "2小时前", "chart.bar.fill", ""),
            ("避险买盘撞上「最拥挤交易」，美元再度拉升，八周连涨后再获新推力", "行业观察", "2小时前", "airplane", "NewsThumb4"),
            ("美股牛市还能走多远？资深投资者警告：真正“杀手”不是高利率，而是盈利失速", "智通财经", "2小时前", "chart.line.uptrend.xyaxis", "")
        ]
    }

    private var feedTabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(feedTabs, id: \.self) { tab in
                    Button {
                        selectedFeed = tab
                    } label: {
                        VStack(spacing: 5) {
                            Text(tab)
                                .font(.system(size: 15, weight: selectedFeed == tab ? .bold : .regular))
                                .foregroundStyle(selectedFeed == tab ? Theme.text : Theme.sub)
                            Rectangle()
                                .fill(selectedFeed == tab ? Theme.text : Color.clear)
                                .frame(width: 16, height: 2.5)
                                .clipShape(Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func sectionHeader(_ title: String, trailing: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.text)
            Spacer()
            HStack(spacing: 4) {
                Text(trailing)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
        }
    }

    private func simpleList(kind: String? = nil, kinds: [String]? = nil, title: String) -> some View {
        let list = store.data.assets.filter { a in
            if let k = kind { return a.kind == k }
            if let ks = kinds { return ks.contains(a.kind) }
            return false
        }
        return VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.text)
            VStack(spacing: 0) {
                ForEach(list) { asset in
                    HStack(spacing: 10) {
                        CoinIcon(symbol: asset.symbol, size: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(asset.kind == "crypto" ? "\(asset.symbol)/USDT" : asset.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.text)
                                .lineLimit(1)
                            Text(asset.kindLabel)
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.sub)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(Fmt.price(asset.price, maxDigits: 4))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Text(Fmt.percent(asset.change))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private func watchAssets(_ symbols: [String]) -> [DemoAsset] {
        symbols.compactMap { store.data.asset($0) }
    }

    private func toggleFavorite(_ symbol: String) {
        if let idx = store.data.assets.firstIndex(where: { $0.symbol == symbol }) {
            store.data.assets[idx].favorite.toggle()
        }
    }
}

// MARK: - Home subviews

struct HomeTileView: View {
    let asset: DemoAsset
    var spark: [CGFloat]? = nil

    private var title: String {
        asset.kind == "crypto" ? asset.symbol : asset.name
    }

    private var priceText: String {
        Fmt.grouped(asset.price, digits: asset.price >= 10000 ? 1 : 2)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                    Text(asset.kindLabel)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                        .lineLimit(1)
                }
                .padding(.trailing, 44)
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(priceText)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                    Text(Fmt.percent(asset.change))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                        .lineLimit(1)
                }
            }
            Sparkline(
                values: spark ?? sparkSeries(seed: asset.symbol, up: asset.change >= 0),
                color: asset.change >= 0 ? Theme.up : Theme.down,
                lineWidth: 1.4
            )
            .frame(width: 42, height: 20)
            .padding(.top, 5)
            .padding(.trailing, 2)
        }
        .padding(.horizontal, 12)
        .frame(height: 72)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct WatchCryptoCard: View {
    let asset: DemoAsset
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text(asset.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text("/USDT")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
                Text(Fmt.percent(asset.change))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
            }
            Spacer(minLength: 2)
            Button(action: onToggle) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(asset.favorite ? Theme.blackButton : Color.clear)
                    if asset.favorite {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(Theme.muted, lineWidth: 1.2)
                    }
                }
                .frame(width: 18, height: 18)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 52)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct WatchStockCard: View {
    let asset: DemoAsset
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(asset.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                Text(asset.symbol)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Text(Fmt.percent(asset.change))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
            }
            Spacer(minLength: 2)
            Button(action: onToggle) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(asset.favorite ? Theme.blackButton : Color.clear)
                    if asset.favorite {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(Theme.muted, lineWidth: 1.2)
                    }
                }
                .frame(width: 18, height: 18)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 66)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct FeedPromoCard: View {    let icon: String
    let title: String
    let chip: String

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.tile)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.text)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineSpacing(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(chip)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.up)
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(Theme.up.opacity(0.7), lineWidth: 0.8)
                    )
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
        )
    }
}

/// Ticking countdown for the home promo banner. Parses "6D : 11 : 17 : 31" and counts down every second.
struct PromoCountdownText: View {
    let raw: String
    private let baseDate = Date()
    private let baseSeconds: Int?

    init(_ raw: String) {
        self.raw = raw
        self.baseSeconds = Self.parse(raw)
    }

    @ViewBuilder
    var body: some View {
        if let base = baseSeconds {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let elapsed = max(0, Int(context.date.timeIntervalSince(baseDate)))
                Text(Self.format(max(base - elapsed, 0)))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                    .monospacedDigit()
            }
        } else {
            Text(raw)
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
                .monospacedDigit()
        }
    }

    static func parse(_ text: String) -> Int? {
        let parts = text.components(separatedBy: ":").map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 4 else { return nil }
        let dayText = parts[0].replacingOccurrences(of: "D", with: "").trimmingCharacters(in: .whitespaces)
        guard let days = Int(dayText), let hours = Int(parts[1]), let minutes = Int(parts[2]), let seconds = Int(parts[3]) else {
            return nil
        }
        return days * 86400 + hours * 3600 + minutes * 60 + seconds
    }

    static func format(_ total: Int) -> String {
        let d = total / 86400
        let h = (total % 86400) / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return String(format: "%dD : %02d : %02d : %02d", d, h, m, s)
    }
}

/// Community / news feed card (title + source/time + thumbnail).
struct FeedNewsCard: View {
    let title: String
    let source: String
    let time: String
    let icon: String
    var imageName: String = ""

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineSpacing(2)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 5) {
                    Text(source)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                        .lineLimit(1)
                    Text(time)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
            }
            Spacer(minLength: 2)
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xE8F3F8), Color(hex: 0xD9DEE4)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                if imageName.isEmpty {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.text.opacity(0.55))
                } else {
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(width: 80, height: 59)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
        )
    }
}
