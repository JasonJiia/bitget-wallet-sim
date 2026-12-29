import SwiftUI

/// 现货交易页（TRX/USDT 为默认模拟对，参照录屏 0:57–0:58 画面还原）。
struct SpotTradeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var side = "买入"
    @State private var priceText = ""
    @State private var qtyText = ""
    @State private var showTPSL = false
    @State private var leverageOn = false
    @State private var showCoach = true

    private let askDepths: [CGFloat] = [0.6, 0.9, 0.35, 0.5, 0.8]
    private let bidDepths: [CGFloat] = [0.9, 0.35, 0.55, 0.4, 0.75]

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                pairRow
                HStack(alignment: .top, spacing: 10) {
                    orderForm
                    orderBook
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                bottomArea
            }
            if showCoach {
                coachPopup
            }
        }
        .onAppear {
            if priceText.isEmpty {
                priceText = String(format: "%.5f", store.data.spotPrice)
            }
        }
    }

    // MARK: - Pair row

    private var pairRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(store.data.spotSymbol)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.text)
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(Theme.sub)
                }
                Text(store.data.spotName)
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
        .padding(.top, 14)
    }

    // MARK: - Order form

    private var orderForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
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

                Spacer(minLength: 2)
                Text("杠杆")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
                Toggle("", isOn: $leverageOn)
                    .labelsHidden()
                    .scaleEffect(0.72)
                    .frame(width: 36)
            }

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
                    Text("价格(USDT)")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.sub)
                    TextField("0.00000", text: $priceText)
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
                Text(store.data.spotToken)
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
                Text("\(side) \(store.data.spotToken)")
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
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Text("数量\n(\(store.data.spotToken))")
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
                Text(priceString(store.data.spotPrice))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text("≈ ¥\(Fmt.grouped(store.data.spotPrice * store.data.cnyRate))")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Text(Fmt.percent(store.data.spotChange))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(store.data.spotChange >= 0 ? Theme.up : Theme.down)
                }
            }
            .padding(.vertical, 2)
            VStack(spacing: 2) {
                ForEach(bids.indices, id: \.self) { index in
                    row(price: bids[index].0, amount: bids[index].1, ask: false, depth: bidDepths[index % bidDepths.count])
                }
            }
            HStack(spacing: 4) {
                Text("B 34%")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.up)
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.up)
                            .frame(width: max((geo.size.width - 2) * 0.34, 0))
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.down)
                    }
                }
                .frame(height: 3)
                Text("66% S")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.down)
            }
            .padding(.top, 2)

            HStack(spacing: 4) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.sub)
                Text("0.00001")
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

    private func priceString(_ value: Double) -> String {
        String(format: "%.5f", value)
    }

    private func bookRows(ask: Bool) -> [(String, String)] {
        let base = store.data.spotPrice
        let amounts = ask
            ? ["5.15K", "980.4023", "9.31K", "7.24K", "7.37K"]
            : ["1.95K", "2.80K", "8.0020", "583.4159", "1.34K"]
        var out: [(String, String)] = []
        for (index, amount) in amounts.enumerated() {
            let offset: Double
            if ask {
                offset = Double(5 - index) * 0.00001
            } else {
                offset = -Double(index + 1) * 0.00001
            }
            let price: Double
            if ask && index == 4 {
                price = base
            } else {
                price = base + offset
            }
            out.append((priceString(price), amount))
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

    // MARK: - Bottom

    private var bottomArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider().overlay(Theme.line).padding(.top, 14)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    HStack(spacing: 3) {
                        Text("委托(0)")
                        Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7))
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.text)
                    Text("资产")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.sub)
                    HStack(spacing: 3) {
                        Text("活期借币")
                        Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7))
                    }
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.sub)
                    Text("交易机器人(0)")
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
                Text("全部撤单")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
                    .padding(.horizontal, 8)
                    .frame(height: 26)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            VStack(spacing: 8) {
                Image(systemName: "tray")
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(Theme.muted)
                Text("暂无委托")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 26)
            .padding(.bottom, 18)

            HStack {
                Text("\(store.data.spotSymbol) 图表")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.sub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.bg)
                    .shadow(color: Color.black.opacity(0.05), radius: 10, y: 2)
            )
        }
    }

    // MARK: - Coach popup

    private var coachPopup: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("1/4 选择交易币对")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.text)
            Text("您可以点击此处选择交易币对")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            HStack {
                Button("跳过") { showCoach = false }
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Button("下一步") { showCoach = false }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
            }
            .padding(.top, 2)
        }
        .padding(12)
        .frame(width: 210, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 16, y: 4)
        .padding(.leading, 16)
        .padding(.top, 104)
    }
}
