import SwiftUI

struct AssetsView: View {
    @EnvironmentObject private var store: AppStore
    let onOpenConsole: () -> Void
    @State private var filter = "全部"
    @State private var fundsAction: FundsAction?
    @StateObject private var refreshState = PullToRefreshState()

    private let filters = ["全部", "加密货币", "股票"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ScrollOffsetMarker(space: "assetsScroll")
                header
                valueBlock
                hintRow
                actionButtons
                accountsSection
                holdingsSection
            }
            .padding(.bottom, 100)
            .offset(y: refreshState.isRefreshing ? 64 : 0)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: refreshState.isRefreshing)
        }
        .coordinateSpace(name: "assetsScroll")
        .overlay(alignment: .top) {
            BitgetRefreshIndicator(
                pull: refreshState.pull,
                isRefreshing: refreshState.isRefreshing
            )
            .padding(.top, 58)
        }
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { minY in
            refreshState.handle(minY: minY) {
                store.refreshNow()
            }
        }
        .background(Theme.bg)
        .sheet(item: $fundsAction) { action in
            FundsSheet(action: action)
                .environmentObject(store)
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 5) {
                Text("资产估值")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.sub)
                Image(systemName: "eye")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.sub)
                Image(systemName: "shield.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color(hex: 0xF26B7A))
            }
            .onLongPressGesture { onOpenConsole() }
            Spacer()
            Button {
                onOpenConsole()
            } label: {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.text)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
    }

    private var valueBlock: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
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
            MiniChartView()
                .frame(width: 90, height: 44)
                .padding(.top, 8)
                .mask(
                    LinearGradient(
                        colors: [Color.black, Color.black.opacity(0.15)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var hintRow: some View {
        HStack(spacing: 4) {
            Image(systemName: "sparkles")
                .font(.system(size: 11))
                .foregroundStyle(Theme.sub)
            Text("还没睡？把仓位对一眼就收工吧")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var actionButtons: some View {
        HStack(spacing: 8) {
            ForEach(["充值", "提现", "划转"], id: \.self) { title in
                Button {
                    fundsAction = FundsAction(rawValue: title)
                } label: {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(title == "充值" ? Color.white : Theme.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            title == "充值" ? Theme.blackButton : Theme.tile,
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 24)
    }

    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("账户")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    tradingAccountCard
                    earnAccountCard
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.top, 24)
    }

    private var tradingAccountCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Theme.blackButton)
                        .frame(width: 22, height: 22)
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white)
                }
                Text("交易账户")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            Text("\(accountAmount(store.data.tradingAccountUSDT))")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.text)
            Text("今日盈亏 \(Fmt.grouped(store.data.todayPnLUSDT * store.data.cnyRate)) CNY")
                .font(.system(size: 13))
                .foregroundStyle(Theme.sub)
            Divider().overlay(Theme.line).padding(.vertical, 2)
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), alignment: .leading),
                    GridItem(.flexible(), alignment: .leading)
                ],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(["可用保证金", "未实现盈亏", "有效保证金", "占用保证金"], id: \.self) { label in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(label)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.sub)
                        Text(store.valuationInUSDT ? "0.00 USDT" : "0.00 BTC")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Theme.text)
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 273, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var earnAccountCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Theme.blackButton)
                        .frame(width: 22, height: 22)
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 11))
                        .foregroundStyle(.white)
                }
                Text("理财")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            Text("\(accountAmount(store.data.earnAccountUSDT))")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.text)
            Text("昨日收益 \(Fmt.grouped(0)) CNY")
                .font(.system(size: 13))
                .foregroundStyle(Theme.sub)
            Divider().overlay(Theme.line).padding(.vertical, 2)
            Text("纳指定投")
                .font(.system(size: 13))
                .foregroundStyle(Theme.sub)
            Text("一键定投 (QQQ)，把握美股科技龙头")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.text)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(width: 273, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var holdingsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("资产")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Theme.text)
                .padding(.horizontal, 16)

            HStack(spacing: 18) {
                ForEach(filters, id: \.self) { item in
                    Button {
                        filter = item
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Text(item)
                                .font(.system(size: 14, weight: filter == item ? .semibold : .regular))
                                .foregroundStyle(filter == item ? Theme.text : Theme.sub)
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .background(
                                    filter == item ? Theme.tile : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                            if item == "股票" {
                                Text("New")
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 3)
                                    .frame(height: 12)
                                    .background(Theme.brand, in: Capsule())
                                    .offset(x: 2, y: -6)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)

            VStack(spacing: 0) {
                ForEach(filteredHoldings) { asset in
                    HStack(spacing: 10) {
                        CoinIcon(symbol: asset.symbol, size: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(asset.symbol)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Text(asset.name)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.sub)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(Fmt.price(asset.amount, maxDigits: 6))
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Text("≈ \(Fmt.grouped(asset.amount * asset.price * store.data.cnyRate)) CNY")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.sub)
                        }
                        Image(systemName: "arrowtriangle.down.fill")
                            .font(.system(size: 6))
                            .foregroundStyle(Theme.muted)
                    }
                    .padding(.vertical, 10)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .padding(.top, 25)
    }

    private var filteredHoldings: [DemoAsset] {
        store.data.assets.filter { asset in
            guard asset.amount != 0 else { return false }
            switch filter {
            case "加密货币":
                return asset.kind == "crypto"
            case "股票":
                return asset.kind == "stock" || asset.kind == "etf"
            default:
                return true
            }
        }
    }

    private func btcValue(_ usdt: Double) -> Double {
        usdt / max(store.data.btcPrice, 0.0001)
    }

    private func accountAmount(_ usdt: Double) -> String {
        if store.valuationInUSDT {
            return "\(Fmt.grouped(usdt)) USDT"
        }
        return "\(Fmt.grouped(btcValue(usdt), digits: 2)) BTC"
    }
}

struct MiniChartView: View {
    var body: some View {
        VStack(spacing: 4) {
            Rectangle()
                .fill(Theme.brand)
                .frame(height: 2.5)
            ForEach(0..<4, id: \.self) { _ in
                Rectangle()
                    .fill(Theme.line)
                    .frame(height: 0.6)
            }
        }
    }
}
