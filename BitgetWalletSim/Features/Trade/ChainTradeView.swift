import SwiftUI
import Combine

/// 链上交易页（UGR 为默认模拟代币，参照录屏 0:59 画面）与首次进入的免责声明弹层。
struct ChainTradeView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("hasAgreedChainDisclaimer") private var hasAgreed = false
    @State private var showDisclaimer = false
    @State private var side = "买入"
    @State private var priceText = ""
    @State private var qtyText = ""
    @State private var showTPSL = false

    private let askDepths: [CGFloat] = [0.55, 0.9, 0.35, 0.5, 0.75]
    private let bidDepths: [CGFloat] = [0.9, 0.35, 0.55, 0.4, 0.7]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            priceRow
            HStack(alignment: .top, spacing: 10) {
                orderForm
                orderBook
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            bottomArea
        }
        .onAppear {
            if priceText.isEmpty {
                priceText = String(format: "%.3f", store.data.chainPrice)
            }
            if !hasAgreed {
                showDisclaimer = true
            }
        }
        .sheet(isPresented: $showDisclaimer) {
            ChainDisclaimerSheet {
                hasAgreed = true
                showDisclaimer = false
            }
            .presentationDetents([.fraction(0.92)])
            .presentationDragIndicator(.hidden)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            CoinIcon(symbol: store.data.chainSymbol, size: 28)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(store.data.chainSymbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Theme.text)
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(Theme.sub)
                }
                HStack(spacing: 5) {
                    Text(store.data.chainMarketCapText)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Text(store.data.chainExtraText)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.up)
                    Text("去中心化")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
            }
            Spacer()
            HStack(spacing: 2.5) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Theme.text).frame(width: 3.5, height: 3.5)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    private var priceRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(Fmt.grouped(store.data.chainPrice, digits: 3))
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.text)
            Text(Fmt.percent(store.data.chainChange))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(store.data.chainChange >= 0 ? Theme.up : Theme.down)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var orderForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                ForEach(["买入", "卖出"], id: \.self) { item in
                    Button {
                        side = item
                    } label: {
                        Text(item)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(side == item ? Color.white : Theme.sub)
                            .frame(maxWidth: .infinity)
                            .frame(height: 28)
                            .background(
                                side == item
                                    ? (item == "买入" ? Theme.cyanButton : Theme.pinkButton)
                                    : Color.clear,
                                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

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
                VStack(alignment: .leading, spacing: 1) {
                    Text("价格 (USDT)")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.sub)
                    TextField("0.000", text: $priceText)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.text)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.plain)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .frame(height: 40)
                .frame(maxWidth: .infinity, alignment: .leading)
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
                Text(store.data.chainSymbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            OrderSlider()
                .padding(.vertical, 2)

            HStack(spacing: 6) {
                Text("交易额")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Text("USDT")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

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
                    Text("止盈止损")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.text)
                    Spacer()
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 3) {
                Text("可用")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Text("0.00 USDT")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
                Image(systemName: "plus.square.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
            }

            Button {
            } label: {
                Text("\(side) \(store.data.chainSymbol)")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(
                        side == "买入" ? Theme.cyanButton : Theme.pinkButton,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var orderBook: some View {
        let asks = bookRows(ask: true)
        let bids = bookRows(ask: false)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .top) {
                Text("价格\n(USDT)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Text("数量\n(\(store.data.chainSymbol))")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 2) {
                ForEach(asks.indices, id: \.self) { index in
                    row(price: asks[index].0, amount: asks[index].1, ask: true, depth: askDepths[index % askDepths.count])
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(Fmt.grouped(store.data.chainPrice, digits: 3))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text(Fmt.percent(store.data.chainChange))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(store.data.chainChange >= 0 ? Theme.up : Theme.down)
            }
            .padding(.vertical, 2)
            VStack(spacing: 2) {
                ForEach(bids.indices, id: \.self) { index in
                    row(price: bids[index].0, amount: bids[index].1, ask: false, depth: bidDepths[index % bidDepths.count])
                }
            }
            HStack(spacing: 4) {
                Text("B 42%")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.up)
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.up)
                            .frame(width: max((geo.size.width - 2) * 0.42, 0))
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.down)
                    }
                }
                .frame(height: 3)
                Text("58% S")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.down)
            }
            .padding(.top, 2)

            HStack(spacing: 4) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.sub)
                Text("0.001")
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

    private func bookRows(ask: Bool) -> [(String, String)] {
        let base = store.data.chainPrice
        let amounts = ask
            ? ["1.25K", "8.31K", "2.07K", "512.40", "1.98K"]
            : ["3.10K", "640.20", "1.27K", "4.80K", "820.50"]
        var out: [(String, String)] = []
        for (index, amount) in amounts.enumerated() {
            let offset = ask ? Double(5 - index) * 0.001 : -Double(index + 1) * 0.001
            out.append((String(format: "%.3f", base + offset), amount))
        }
        return out
    }

    private func row(price: String, amount: String, ask: Bool, depth: CGFloat) -> some View {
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

    private var bottomArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider().overlay(Theme.line).padding(.top, 14)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    Text("持仓(0)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.text)
                    HStack(spacing: 3) {
                        Text("委托(0)")
                        Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7))
                    }
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.sub)
                    Text("资产")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.sub)
                    Text("交易机器人(0)")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.sub)
                    Text("跟单")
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
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            HStack {
                Text("\(store.data.chainSymbol)USDT 图表")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)
        }
    }
}

/// 链上交易免责声明弹层。
struct ChainDisclaimerSheet: View {
    let onConfirm: () -> Void
    @State private var agree1 = false
    @State private var agree2 = false
    @State private var countdown = 5

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private let clauses: [String] = [
        "链上交易专为尚未在 Bitget 交易所上市的新兴数字资产设计。这些新兴数字资产一般具有创新性、特殊属性、市值较低，将某数字资产列为链上资产并不直接或者间接意味着该数字资产将成为主板资产或在 Bitget 交易所上市。",
        "由于数字资产价格可能出现波动，您在链上交易的任何数字资产价值都可能出现波动，并可能导致部分或全部投资价值亏空。",
        "您对您的投资决策承担全部责任。在任何情况下，Bitget 或我们的合伙人/董事均不对您因投资链上资产而遭受的任何损失或损害承担责任。",
        "鉴于链上交易资产的价格波动及流动性不稳定，您可能面临超出常规投资的投资亏损风险。",
        "购买链上交易资产时，您可能会遇到价格滑点，并承受区块链/网络拥堵等风险，这可能会对资产价格产生负面影响。",
        "链上交易资产无法从 Bitget 交易所提现，您只能选择在链上交易板块出售，或将其从链上交易账户划转至我们已审核通过的账户。",
        "提供链上交易资产报价并不保证成功完成任何潜在交易。",
        "链上交易资产的信息和价格由第三方提供，我们不创建此类信息，也不保证其准确性或其为第三方提供的最新信息。我们明确声明不保证任何信息和内容的准确性、充分性。"
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("免责声明")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(Theme.text)
                    Text("免责声明和用户条款")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .padding(.top, 4)
                    Text("链上交易免责声明")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    ForEach(clauses.indices, id: \.self) { index in
                        Text("\(index + 1). \(clauses[index])")
                            .font(.system(size: 14))
                            .foregroundStyle(Color(hex: 0x2A2C30))
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    checkRow(
                        isOn: $agree1,
                        text: "我已阅读并知悉并同意以上免责声明，并完全了解与 Bitget 链上交易服务相关的风险提示。",
                        highlights: ["风险提示"]
                    )
                    checkRow(
                        isOn: $agree2,
                        text: "我已阅读、知悉并同意 Bitget 链上交易服务条款和 Bitget 费用条款（Bitget 可能不定期更新）。",
                        highlights: ["Bitget 链上交易服务条款", "Bitget 费用条款"]
                    )
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 12)
            }

            VStack(spacing: 6) {
                Button {
                    if canConfirm {
                        onConfirm()
                    }
                } label: {
                    Text(countdown > 0 ? "开始交易（\(countdown)秒）" : "确认并同意")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(countdown > 0 ? Theme.sub : Color.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            countdown > 0 ? Theme.tile : Theme.blackButton,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canConfirm)

                Text(countdown > 0 ? "请阅读全文内容并同意协议" : (canConfirm ? " " : "请勾选并同意上述协议"))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 14)
            .background(Theme.bg)
        }
        .background(Theme.bg)
        .onReceive(timer) { _ in
            if countdown > 0 {
                countdown -= 1
            }
        }
    }

    private var canConfirm: Bool {
        countdown == 0 && agree1 && agree2
    }

    private func checkRow(isOn: Binding<Bool>, text: String, highlights: [String]) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button {
                isOn.wrappedValue.toggle()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(Theme.muted, lineWidth: 1.2)
                        .frame(width: 14, height: 14)
                    if isOn.wrappedValue {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Theme.text)
                    }
                }
            }
            .buttonStyle(.plain)
            Text(attributed(text: text, highlights: highlights))
                .font(.system(size: 12))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    private func attributed(text: String, highlights: [String]) -> AttributedString {
        var attr = AttributedString(text)
        attr.foregroundColor = Color(hex: 0x2A2C30)
        for highlight in highlights {
            if let range = attr.range(of: highlight) {
                attr[range].foregroundColor = Theme.up
            }
        }
        return attr
    }
}
