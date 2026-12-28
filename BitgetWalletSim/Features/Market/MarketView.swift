import SwiftUI

struct MarketView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedTop = "发现"
    @State private var subFilter: String? = nil
    @State private var metalTab = "黄金"
    @State private var metalMetric = "10年期 TIPS 收益率"
    @State private var cryptoPageFilter = "全部"

    private let topTabs = ["发现", "自选", "加密货币", "股票", "大宗商品", "指数", "外汇"]
    private let filterPills = ["加密货币", "股票", "商品", "链上", "工具", "财经日历"]
    private let cryptoSymbols = ["XRP", "NEAR", "VVV"]
    private let stockSymbols = ["NVDA", "ANT", "TSLA"]
    private let onchainSymbols = ["Snape", "2027", "CARDS"]
    private let relatedSymbols = ["XAUT", "XAUUSDT", "XAUUSD"]
    private let watchCryptoSymbols = ["BTC", "XRP", "SOL", "USDGO"]
    private let watchStockSymbols = ["QQQ", "MU", "NVDA", "ANT"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                topBar
                topTabsBar
                pageContent
            }
            .padding(.top, 6)
            .padding(.bottom, 100)
        }
        .background(Theme.bg)
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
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
            .frame(height: 34)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack(spacing: 2.5) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Theme.text).frame(width: 4, height: 4)
                }
            }
            .frame(width: 26, height: 26)
            .overlay(alignment: .topTrailing) {
                Circle().fill(Theme.brand).frame(width: 6, height: 6).offset(x: -1, y: 0)
            }
        }
        .padding(.horizontal, 16)
    }

    private var topTabsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(topTabs, id: \.self) { tab in
                    Button {
                        selectedTop = tab
                        subFilter = nil
                    } label: {
                        HStack(spacing: 2) {
                            Text(tab)
                                .font(.system(size: 16, weight: selectedTop == tab ? .bold : .regular))
                                .foregroundStyle(selectedTop == tab ? Theme.text : Theme.sub)
                            if tab == "股票" {
                                Circle()
                                    .fill(Theme.brand)
                                    .frame(width: 4, height: 4)
                                    .offset(y: -7)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Pages

    @ViewBuilder
    private var pageContent: some View {
        switch selectedTop {
        case "自选":
            watchlistPage
        case "加密货币":
            cryptoPage
        case "股票":
            stocksPage
        case "大宗商品":
            commodityPage
        case "指数":
            kindListPage(title: "指数", kind: "index")
        case "外汇":
            kindListPage(title: "外汇", kind: "fx")
        default:
            discoverPage
        }
    }

    private var discoverPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            if subFilter == nil {
                briefCard
            }
            filterGrid
                .padding(.top, subFilter == nil ? 14 : 0)
            if subFilter == nil || subFilter == "加密货币" {
                cryptoSection.padding(.top, 22)
            }
            if subFilter == nil || subFilter == "股票" {
                stocksSection.padding(.top, 22)
            }
            if subFilter == nil || subFilter == "股票" || subFilter == "商品" {
                commoditySection.padding(.top, 22)
            }
            if subFilter == nil || subFilter == "商品" || subFilter == "链上" {
                onchainSection.padding(.top, 22)
            }
            if subFilter == nil || subFilter == "商品" || subFilter == "链上" {
                robotSection.padding(.top, 22)
            }
            if subFilter == nil || subFilter == "链上" || subFilter == "财经日历" {
                calendarSection.padding(.top, 22)
            }
            if subFilter == "工具" {
                toolsSection.padding(.top, 22)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private var briefCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("市场简报")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text("更新于\(store.data.marketBriefDate)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Spacer(minLength: 4)
                HStack(spacing: 2) {
                    Text("更多")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(Theme.sub)
                }
            }
            Text(store.data.marketBriefTitle)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.text)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var filterGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10)
            ],
            spacing: 8
        ) {
            ForEach(filterPills, id: \.self) { pill in
                Button {
                    subFilter = (subFilter == pill) ? nil : pill
                } label: {
                    Text(pill)
                        .font(.system(size: 12, weight: subFilter == pill ? .semibold : .regular))
                        .foregroundStyle(subFilter == pill ? Color.white : Theme.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(
                            subFilter == pill ? Theme.blackButton : Theme.tile,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Discover sections

    private var cryptoSection: some View {
        let list = store.data.assets.filter { cryptoSymbols.contains($0.symbol) }
        return VStack(alignment: .leading, spacing: 10) {
            sectionHeader("加密货币")
            BreadthBar(up: 1386, down: 2174)
            VStack(spacing: 0) {
                ForEach(list) { asset in
                    MarketCryptoRow(asset: asset)
                    if asset.id != list.last?.id {
                        Divider().overlay(Theme.line).padding(.vertical, 10)
                    }
                }
            }
            .padding(12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var stocksSection: some View {
        let list = store.data.assets.filter { stockSymbols.contains($0.symbol) }
        return VStack(alignment: .leading, spacing: 10) {
            sectionHeader("股票")
            VStack(spacing: 0) {
                ForEach(list) { asset in
                    MarketStockRow(asset: asset)
                    if asset.id != list.last?.id {
                        Divider().overlay(Theme.line).padding(.vertical, 10)
                    }
                }
            }
            .padding(12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.sub)
                Text("更多股票机会")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
        }
    }

    private var commoditySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("商品")
            HStack(spacing: 10) {
                ForEach(["黄金", "白银"], id: \.self) { tab in
                    Button {
                        metalTab = tab
                    } label: {
                        Text(tab)
                            .font(.system(size: 12, weight: metalTab == tab ? .semibold : .regular))
                            .foregroundStyle(metalTab == tab ? Theme.text : Theme.sub)
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .background(
                                metalTab == tab ? Theme.tile : Color.clear,
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                CommodityChartView(metric: metalMetric)
                HStack(spacing: 0) {
                    ForEach(["10年期 TIPS 收益率", "美元指数", "通胀预期"], id: \.self) { metric in
                        Button {
                            metalMetric = metric
                        } label: {
                            Text(metric)
                                .font(.system(size: 11, weight: metalMetric == metric ? .semibold : .regular))
                                .foregroundStyle(metalMetric == metric ? Theme.text : Theme.sub)
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(
                                    metalMetric == metric ? Color.white : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(Color(hex: 0xE9EBEE), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                Text("相关标的")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                    .padding(.top, 2)

                VStack(spacing: 0) {
                    ForEach(store.data.assets.filter { relatedSymbols.contains($0.symbol) }) { asset in
                        HStack(spacing: 10) {
                            CoinIcon(symbol: asset.symbol, size: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(asset.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                Text(asset.kindLabel)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.sub)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(Fmt.grouped(asset.price, digits: 2))
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                Text(Fmt.percent(asset.change))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            .padding(12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var onchainSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("链上")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.data.assets.filter { onchainSymbols.contains($0.symbol) }) { asset in
                        OnchainCard(asset: asset)
                    }
                }
            }
        }
    }

    private var robotSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("机器人工具")
            Text("一键开启，追求超额收益")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            RobotToolCard(
                iconSymbol: "XRP",
                title: "XRPUSDT 合约网格",
                subtitle: "连续30日超越合约持仓",
                subtitleValue: "+89.03%",
                bigValue: "+69.84%",
                legendA: "合约网格",
                legendB: "合约",
                seed: "xrp-grid"
            )
            .padding(.top, 4)
            RobotToolCard(
                iconSymbol: "NVDA",
                title: "rNVDA/USDT 现货趋势追踪",
                subtitle: "连续30日超越现货持仓",
                subtitleValue: "+103.87%",
                bigValue: "+98.46%",
                legendA: "现货趋势追踪",
                legendB: "现货",
                seed: "nvda-trend"
            )
        }
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("财经日历")
            VStack(spacing: 0) {
                calendarRow(time: "21:30", title: "美国至12月26日当周初请失业金人数(万人)", detail: "前值 22.4   预期 22.0")
                Divider().overlay(Theme.line)
                calendarRow(time: "23:00", title: "美国12月密歇根大学消费者信心指数终值", detail: "前值 52.1   预期 52.5")
                Divider().overlay(Theme.line)
                calendarRow(time: "次日 00:30", title: "美国至12月25日当周EIA原油库存(万桶)", detail: "前值 -120.5")
            }
            .padding(.horizontal, 12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("工具")
            VStack(alignment: .leading, spacing: 6) {
                Text("模拟工具页")
                    .font(.system(size: 15, weight: .semibold))
                Text("对应真实 App 的「工具」频道，待补充参考截图后细化。")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Other top tabs

    private var watchlistPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("自选")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text("编辑")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.sub)
            }
            sectionHeader("加密货币")
                .padding(.top, 16)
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

            sectionHeader("股票")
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
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var cryptoPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                ForEach(["全部", "现货", "合约", "股票"], id: \.self) { pill in
                    Button {
                        cryptoPageFilter = pill
                    } label: {
                        Text(pill)
                            .font(.system(size: 12, weight: cryptoPageFilter == pill ? .semibold : .regular))
                            .foregroundStyle(cryptoPageFilter == pill ? Color.white : Theme.text)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(
                                cryptoPageFilter == pill ? Theme.blackButton : Theme.tile,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            sectionHeader("加密货币 · 最热门")
                .padding(.top, 14)
            VStack(spacing: 0) {
                ForEach(store.data.assets.filter { $0.kind == "crypto" && $0.symbol != "USDT" && $0.symbol != "USDC" }) { asset in
                    MarketAssetRow(asset: asset, showSpark: true)
                    Divider().overlay(Theme.line)
                }
            }
            .padding(.horizontal, 12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var stocksPage: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("股票 · 全部")
            VStack(spacing: 0) {
                ForEach(store.data.assets.filter { $0.kind == "stock" || $0.kind == "etf" }) { asset in
                    MarketStockRow(asset: asset)
                    Divider().overlay(Theme.line).padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var commodityPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            commoditySection
            onchainSection
                .padding(.top, 22)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private func kindListPage(title: String, kind: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(title)
            VStack(spacing: 0) {
                ForEach(store.data.assets.filter { $0.kind == kind }) { asset in
                    MarketAssetRow(asset: asset)
                    Divider().overlay(Theme.line)
                }
            }
            .padding(.horizontal, 12)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.text)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.sub)
        }
    }

    private func calendarRow(time: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(time)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.text)
                .frame(width: 62, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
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
