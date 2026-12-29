import SwiftUI

struct TradeView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var segment: String
    @State private var positionMode = "开仓"
    @State private var priceText = ""
    @State private var qtyText = ""
    @State private var showTPSL = false

    private let segments = ["合约", "现货", "链上交易", "交易机器人", "跟单", "闪兑"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                topSegments
                switch segment {
                case "合约":
                    contractPage
                case "现货":
                    SpotTradeView()
                case "链上交易":
                    ChainTradeView()
                case "闪兑":
                    SwapView()
                case "跟单":
                    FollowView()
                default:
                    robotPage
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 100)
        }
        .background(Theme.bg)
        .onAppear {
            if priceText.isEmpty {
                priceText = String(format: "%.1f", store.data.contractPrice)
            }
        }
    }

    // MARK: - Top segments

    private var topSegments: some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(segments, id: \.self) { seg in
                        Button {
                            segment = seg
                        } label: {
                            Text(seg)
                                .font(.system(size: 18, weight: segment == seg ? .bold : .regular))
                                .foregroundStyle(segment == seg ? Theme.text : Theme.sub)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            VStack(spacing: 2.5) {
                ForEach(0..<2, id: \.self) { row in
                    HStack(spacing: 2.5) {
                        ForEach(0..<3, id: \.self) { col in
                            Circle()
                                .fill(row == 0 && col == 2 ? Theme.brand : Theme.text)
                                .frame(width: 3.5, height: 3.5)
                        }
                    }
                }
            }
            .frame(width: 22)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    // MARK: - Contract page

    private var contractPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            announcementRow
            pairRow
            HStack(alignment: .top, spacing: 12) {
                orderForm
                VStack(alignment: .trailing, spacing: 4) {
                    fundingInfo
                    orderBook
                }
                .frame(width: 132)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            positionsArea
        }
    }

    private var announcementRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "megaphone.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            Text("跨年合约狂欢赛！交易全币种瓜分 110,000 USDT，抽 2,02...")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
                .lineLimit(1)
            Spacer(minLength: 2)
            Image(systemName: "xmark")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.sub)
        }
        .padding(.horizontal, 16)
        .padding(.top, 21)
    }

    private var pairRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(store.data.contractSymbol)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.text)
                    Text("永续")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.sub)
                        .padding(.horizontal, 4)
                        .frame(height: 16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(Theme.line, lineWidth: 1)
                        )
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(Theme.sub)
                }
                Text("Bitcoin")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text("MMR")
                    .font(.system(size: 9))
                    .foregroundStyle(Theme.sub)
                Text("0.00%")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.trailing, 8)
            .padding(.top, 2)
            HStack(spacing: 0) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.sub)
                    .frame(width: 30, height: 28)
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 30, height: 28)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .padding(2)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var orderForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("全仓")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 74, height: 30)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Text("\(store.data.contractLeverage)x")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 74, height: 30)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Spacer(minLength: 2)
            }

            HStack(spacing: 0) {
                ForEach(["开仓", "平仓"], id: \.self) { mode in
                    Button {
                        positionMode = mode
                    } label: {
                        Text(mode)
                            .font(.system(size: 15, weight: positionMode == mode ? .semibold : .regular))
                            .foregroundStyle(positionMode == mode ? Theme.text : Theme.sub)
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .background(
                                positionMode == mode ? Color.white : Color.clear,
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            Button {
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                    Text("限价单")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Spacer()
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(Theme.sub)
                }
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)

            HStack(spacing: 6) {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("价格")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.sub)
                        TextField("0.0", text: $priceText)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.text)
                            .keyboardType(.numbersAndPunctuation)
                            .textFieldStyle(.plain)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Button {
                        adjustPrice(-0.1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.text)
                            .frame(width: 18, height: 30)
                    }
                    .buttonStyle(.plain)
                    Rectangle()
                        .fill(Theme.line)
                        .frame(width: 0.8, height: 18)
                    Button {
                        adjustPrice(0.1)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.text)
                            .frame(width: 18, height: 30)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .frame(height: 40)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                Text("BBO")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 40, height: 40)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 6) {
                TextField("数量", text: $qtyText)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.text)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.plain)
                Text("BTC")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            OrderSlider()
                .padding(.vertical, 2)

            Button {
                showTPSL.toggle()
            } label: {
                HStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .stroke(Theme.muted, lineWidth: 1.2)
                            .frame(width: 13, height: 13)
                        if showTPSL {
                            Image(systemName: "checkmark")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(Theme.text)
                        }
                    }
                    Text("止盈/止损")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.text)
                    Spacer()
                }
            }
            .buttonStyle(.plain)

            VStack(spacing: 4) {
                HStack(spacing: 3) {
                    Text("可用")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sub)
                    Spacer()
                    Text("\(Fmt.grouped(store.data.tradingAccountUSDT)) USDT")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                    Image(systemName: "plus.square.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.text)
                }
                HStack {
                    Text("可开")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sub)
                    Spacer()
                    Text("0.00 BTC")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                }
            }

            tradeButton(title: "买入开多", background: Theme.cyanButton)

            HStack {
                Text("可开")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Text("0.00 BTC")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
            }

            tradeButton(title: "卖出开空", background: Theme.pinkButton)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var fundingInfo: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text("资金费率 / 倒计时")
                .font(.system(size: 10))
                .foregroundStyle(Theme.sub)
            Text("\(store.data.fundingRateText) / \(store.data.fundingCountdownText)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func tradeButton(title: String, background: Color) -> some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
            Text("0.00 USDT")
                .font(.system(size: 11))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 42)
        .background(background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func adjustPrice(_ delta: Double) {
        let current = Double(priceText) ?? store.data.contractPrice
        let next = max(current + delta, 0.1)
        priceText = String(format: "%.1f", next)
    }

    // MARK: - Order book

    private var orderBook: some View {
        let asks = bookRows(ask: true)
        let bids = bookRows(ask: false)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .top) {
                Text("价格\n(USDT)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .multilineTextAlignment(.leading)
                Spacer()
                Text("数量\n(BTC)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .multilineTextAlignment(.trailing)
            }
            VStack(spacing: 2) {
                ForEach(asks.indices, id: \.self) { index in
                    bookRow(
                        price: asks[index].0,
                        amount: asks[index].1,
                        ask: true,
                        depth: askDepths[index % askDepths.count]
                    )
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(Fmt.grouped(store.data.contractPrice, digits: 1))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 4) {
                    Text(Fmt.grouped(store.data.contractPrice, digits: 1))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Text(Fmt.percent(store.data.contractChange))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(store.data.contractChange >= 0 ? Theme.up : Theme.down)
                }
            }
            .padding(.vertical, 2)

            VStack(spacing: 2) {
                ForEach(bids.indices, id: \.self) { index in
                    bookRow(
                        price: bids[index].0,
                        amount: bids[index].1,
                        ask: false,
                        depth: bidDepths[index % bidDepths.count]
                    )
                }
            }

            HStack(spacing: 4) {
                Text("B 49%")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.up)
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.up)
                            .frame(width: max((geo.size.width - 2) * 0.49, 0))
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.down)
                    }
                }
                .frame(height: 3)
                Text("51% S")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.down)
            }
            .padding(.top, 2)

            HStack(spacing: 4) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.sub)
                Text("0.1")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.text)
                Spacer()
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 6)
            .frame(height: 26)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .frame(width: 132)
    }

    private let askDepths: [CGFloat] = [0.55, 0.95, 0.35, 0.5, 0.75, 0.4]
    private let bidDepths: [CGFloat] = [0.95, 0.3, 0.55, 0.4, 0.8, 0.35]

    private func bookRows(ask: Bool) -> [(String, String)] {
        let base = store.data.contractPrice
        let amounts = ask
            ? ["0.0041", "0.2409", "0.0002", "0.0093", "0.0091", "0.0043"]
            : ["2.9204", "0.0002", "0.1035", "0.0011", "0.0525", "0.0004"]
        var out: [(String, String)] = []
        for (index, amount) in amounts.enumerated() {
            let offset = ask ? Double(6 - index) * 0.1 : -Double(index + 1) * 0.1
            out.append((String(format: "%.1f", base + offset), amount))
        }
        return out
    }

    private func bookRow(price: String, amount: String, ask: Bool, depth: CGFloat) -> some View {
        ZStack {
            GeometryReader { geo in
                Rectangle()
                    .fill((ask ? Theme.down : Theme.up).opacity(0.09))
                    .frame(width: geo.size.width * depth)
                    .frame(maxWidth: .infinity, alignment: ask ? .trailing : .leading)
            }
            HStack(spacing: 2) {
                Text(price)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ask ? Theme.down : Theme.up)
                Spacer(minLength: 2)
                Text(amount)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 3)
        }
        .frame(height: 18)
    }

    // MARK: - Positions area

    private var positionsArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider().overlay(Theme.line).padding(.top, 12)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    Text("持仓(0)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.text)
                    HStack(spacing: 3) {
                        Text("委托(0)")
                        Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7))
                    }
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.sub)
                    Text("交易机器人(0)")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.sub)
                    Text("跟单")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.sub)
                    Text("资产")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.sub)
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.sub)
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 12)

            HStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(Theme.muted, lineWidth: 1.2)
                        .frame(width: 13, height: 13)
                }
                Text("只看当前")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
                Spacer(minLength: 4)
                HStack(spacing: 3) {
                    Text("全部类别")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                    Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7)).foregroundStyle(Theme.sub)
                }
                Spacer(minLength: 4)
                Text("全部平仓")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
                    .padding(.horizontal, 8)
                    .frame(height: 26)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            HStack {
                Text("\(store.data.contractSymbol) 图表")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
        }
    }

    // MARK: - Other segments

    private var robotPage: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("交易机器人")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Theme.text)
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
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }
}

struct OrderSlider: View {
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Theme.line)
                    .frame(height: 2)
                HStack(spacing: 0) {
                    ForEach(0..<5, id: \.self) { index in
                        Rectangle()
                            .fill(index == 0 ? Theme.text : Color(hex: 0xCFD2D6))
                            .frame(width: 7, height: 7)
                            .rotationEffect(.degrees(45))
                        if index < 4 {
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
            .frame(height: 12)
        }
        .frame(height: 12)
    }
}
