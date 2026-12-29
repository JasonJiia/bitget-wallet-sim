import SwiftUI
import UIKit

struct WalletTradeView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenConsole: () -> Void

    @State private var mode = "闪兑"
    @State private var amountText = ""
    @State private var limitPriceText = ""
    @State private var payToken = "选择币种"
    @State private var receiveToken = "ETH"
    @State private var showPullHint = false
    @State private var showCrossChainLabel = false
    @State private var showPills = false
    @State private var klineExpanded = false
    @State private var chevronFlow = false
    @State private var lastPullToggleAt: TimeInterval = 0
    @State private var legacyTradeBaseY: CGFloat?

    private var numericAmount: Double {
        Double(amountText.trimmingCharacters(in: .whitespaces)) ?? 0
    }

    private var canTrade: Bool {
        numericAmount > 0 && payToken != "选择币种"
    }

    private var receivePrice: Double {
        store.holding(symbol: receiveToken)?.price ?? store.coin(symbol: receiveToken)?.price ?? 1547.78
    }

    private var payBalanceText: String {
        guard payToken != "选择币种" else { return "0.00" }
        if payToken == "USDT" || payToken == "USDC" {
            return WalletFmt.amount(store.cashBalanceUSD)
        }
        return WalletFmt.amount(store.holding(symbol: payToken)?.amount ?? 0)
    }

    private var estimatedReceive: String {
        guard canTrade, receivePrice > 0 else { return "--" }
        let payPrice: Double = (payToken == "USDT" || payToken == "USDC") ? 1.0 : (store.holding(symbol: payToken)?.price ?? 1.0)
        let out = (numericAmount * payPrice) / receivePrice
        return String(format: "%.5f", out)
    }

    private var estimatedUSD: String {
        guard numericAmount > 0, payToken != "选择币种" else { return "$0.00" }
        let payPrice: Double = (payToken == "USDT" || payToken == "USDC") ? 1.0 : (store.holding(symbol: payToken)?.price ?? 1.0)
        return WalletFmt.holdingValue(numericAmount * payPrice)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar
            VStack(spacing: 6) {
                WalletBrandHeaderMark(onLongPress: onOpenConsole)
                    .padding(.top, 0)
                HStack(spacing: 12) {
                    Button(action: onOpenDrawer) {
                        RobotAvatarView(size: 36)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    HStack(spacing: 20) {
                        ForEach(["闪兑", "限价"], id: \.self) { item in
                            Button {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    mode = item
                                    if item == "限价" && limitPriceText.isEmpty {
                                        limitPriceText = String(format: "%.2f", receivePrice)
                                    }
                                }
                            } label: {
                                Text(item)
                                    .font(.system(size: 17, weight: mode == item ? .semibold : .regular))
                                    .foregroundStyle(mode == item ? WalletTheme.text : WalletTheme.sub)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer()

                    HStack(spacing: 14) {
                        Image(systemName: "slider.vertical.3")
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(WalletTheme.text)
                        Image(systemName: "doc.text")
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(WalletTheme.text)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 10)
            .background(WalletTheme.bg)

            tradeScrollBody

            Spacer(minLength: 0)
        }
        .overlay(alignment: .bottom) {
            if showPills {
                HStack(spacing: 10) {
                    tradeQuickPill(kind: "scale", title: "合约")
                    tradeQuickPill(kind: "stock", title: "股票")
                    tradeQuickPill(kind: "sparkle", title: "预测")
                }
                .padding(.bottom, 82)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(WalletTheme.bg.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeOut(duration: 0.28).delay(0.16)) {
                showPullHint = true
            }
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82).delay(0.30)) {
                showCrossChainLabel = true
            }
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82).delay(0.22)) {
                showPills = true
            }
            withAnimation(.easeInOut(duration: 0.72).repeatForever(autoreverses: true)) {
                chevronFlow = true
            }
        }
    }

    @ViewBuilder
    private var tradeScrollBody: some View {
        if #available(iOS 18.0, *) {
            ScrollView(showsIndicators: false) {
                tradeStackContent
            }
            .scrollBounceBehavior(.always, axes: .vertical)
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                -(geo.contentOffset.y + geo.contentInsets.top)
            } action: { _, rawOffset in
                handlePullGesture(rawOffset)
            }
        } else {
            ScrollView(showsIndicators: false) {
                tradeStackContent
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(
                                key: WalletScrollOffsetPreferenceKey.self,
                                value: geo.frame(in: .named("tradeScroll")).minY
                            )
                        }
                    )
            }
            .scrollBounceBehavior(.always, axes: .vertical)
            .coordinateSpace(name: "tradeScroll")
            .onPreferenceChange(WalletScrollOffsetPreferenceKey.self) { minY in
                DispatchQueue.main.async {
                    if let base = legacyTradeBaseY {
                        handlePullGesture(minY - base)
                    } else {
                        legacyTradeBaseY = minY
                    }
                }
            }
        }
    }

    private func handlePullGesture(_ offset: CGFloat) {
        guard offset > 44 else { return }
        let now = Date().timeIntervalSince1970
        guard now - lastPullToggleAt > 0.75 else { return }
        lastPullToggleAt = now
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            klineExpanded.toggle()
        }
    }

    private var tradeStackContent: some View {
        VStack(spacing: 0) {
            if showPullHint {
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        klineExpanded.toggle()
                    }
                } label: {
                    VStack(spacing: 3) {
                        VStack(spacing: -4) {
                            ForEach(0..<3, id: \.self) { i in
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 9.5, weight: .heavy))
                                    .foregroundStyle(
                                        WalletTheme.cyan.opacity(
                                            chevronFlow
                                                ? (0.30 + Double(i) * 0.34)
                                                : (0.98 - Double(i) * 0.28)
                                        )
                                    )
                            }
                        }
                        Text(klineExpanded ? "收起K线" : "下拉展开K线")
                            .font(.system(size: 11.5, weight: .regular))
                            .foregroundStyle(WalletTheme.sub)
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if klineExpanded {
                inlineMiniKline
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            // Swap cards stack with centered symmetric `支持跨链` pill directly on the gap seam
            VStack(spacing: 0) {
                sellCard
                swapDividerButton
                    .padding(.vertical, -13)
                    .zIndex(3)
                buyCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)

            if mode == "限价" {
                limitPriceRow
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Button {
                // Demo simulator action
            } label: {
                Text("交易")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(canTrade ? WalletTheme.text : WalletTheme.sub)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(canTrade ? WalletTheme.ctaBg : WalletTheme.ctaDisabledBg, in: Capsule())
            }
            .disabled(!canTrade)
            .padding(.horizontal, 16)
            .padding(.top, 20)
        }
        .padding(.bottom, 160)
    }

    private var sellCard: some View {
        VStack(spacing: 14) {
            HStack {
                Menu {
                    Button("USDT") { payToken = "USDT" }
                    Button("USDC") { payToken = "USDC" }
                    Button("BTC") { payToken = "BTC" }
                    Button("BNB") { payToken = "BNB" }
                } label: {
                    HStack(spacing: 6) {
                        if payToken == "选择币种" {
                            ZStack {
                                Circle().fill(WalletTheme.muted.opacity(0.35)).frame(width: 24, height: 24)
                                WalletChevronShape()
                                    .fill(WalletTheme.placeholderZero)
                                    .frame(width: 8, height: 10)
                            }
                        } else {
                            WalletTokenIcon(symbol: payToken, size: 24)
                        }
                        Text(payToken)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(WalletTheme.text)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(WalletTheme.sub)
                    }
                }
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "wallet.bifold")
                        .font(.system(size: 11))
                    Text(payBalanceText)
                        .font(.system(size: 13))
                        .monospacedDigit()
                }
                .foregroundStyle(WalletTheme.sub)
            }

            VStack(spacing: 6) {
                TextField("0", text: $amountText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 38, weight: .semibold))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(numericAmount > 0 ? WalletTheme.text : WalletTheme.placeholderZero)

                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 10))
                    Text(estimatedUSD)
                        .font(.system(size: 13))
                        .monospacedDigit()
                }
                .foregroundStyle(WalletTheme.sub)
            }
            .padding(.vertical, 6)
        }
        .padding(18)
        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var buyCard: some View {
        HStack {
            Menu {
                Button("ETH") { receiveToken = "ETH" }
                Button("BTC") { receiveToken = "BTC" }
                Button("SOL") { receiveToken = "SOL" }
                Button("BNB") { receiveToken = "BNB" }
                Button("POL") { receiveToken = "POL" }
            } label: {
                HStack(spacing: 8) {
                    WalletTokenIcon(symbol: receiveToken, chain: receiveToken, size: 32)
                    Text(receiveToken)
                        .font(.system(size: 16.5, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(WalletTheme.sub)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(estimatedReceive)
                    .font(.system(size: 18, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(canTrade ? WalletTheme.text : WalletTheme.muted)
                Text(canTrade ? WalletFmt.usdPrice(receivePrice) : "--")
                    .font(.system(size: 12))
                    .foregroundStyle(WalletTheme.muted)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 22)
        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var limitPriceRow: some View {
        HStack {
            Text("目标限价 (USD)")
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(WalletTheme.sub)
            Spacer()
            TextField("0.00", text: $limitPriceText)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 15, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(WalletTheme.text)
                .frame(width: 110)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// Always horizontally centered on the vertical seam between sell & buy cards; expands symmetrically.
    private var swapDividerButton: some View {
        HStack(spacing: showCrossChainLabel ? 6 : 0) {
            ZStack {
                Circle()
                    .fill(.white)
                    .frame(width: 32, height: 32)
                    .overlay(Circle().stroke(WalletTheme.bg, lineWidth: 2))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(WalletTheme.text)
            }
            if showCrossChainLabel {
                Text("支持跨链")
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(WalletTheme.chipCyanText)
                    .padding(.trailing, 8)
                    .transition(.opacity.combined(with: .scale(scale: 0.85, anchor: .leading)))
            }
        }
        .padding(.horizontal, showCrossChainLabel ? 4 : 0)
        .frame(height: 34)
        .background(showCrossChainLabel ? WalletTheme.chipCyanBg : Color.clear, in: Capsule())
    }

    private var inlineMiniKline: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(receiveToken) / USD")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(WalletTheme.text)
                Spacer()
                Text(WalletFmt.usdPrice(receivePrice))
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.up)
            }
            GeometryReader { geo in
                let pts: [CGFloat] = [0.28, 0.35, 0.31, 0.44, 0.40, 0.56, 0.52, 0.65, 0.60, 0.78, 0.72, 0.85]
                Path { p in
                    for (idx, val) in pts.enumerated() {
                        let x = geo.size.width * CGFloat(idx) / CGFloat(pts.count - 1)
                        let y = geo.size.height * (1.0 - val)
                        if idx == 0 { p.move(to: CGPoint(x: x, y: y)) }
                        else { p.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(WalletTheme.up, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
            .frame(height: 68)
        }
        .padding(14)
        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func tradeQuickPill(kind: String, title: String) -> some View {
        HStack(spacing: 5) {
            Group {
                if kind == "scale" {
                    ContractScaleIcon(color: WalletTheme.text, size: 13)
                } else if kind == "stock" {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.system(size: 12, weight: .medium))
                } else {
                    Image(systemName: "sparkle")
                        .font(.system(size: 12, weight: .medium))
                }
            }
            Text(title)
                .font(.system(size: 13, weight: .regular))
        }
        .foregroundStyle(WalletTheme.text)
        .padding(.horizontal, 14)
        .frame(height: 34)
        .background(.white, in: Capsule())
        .shadow(color: Color.black.opacity(0.06), radius: 8, y: 2)
    }
}
