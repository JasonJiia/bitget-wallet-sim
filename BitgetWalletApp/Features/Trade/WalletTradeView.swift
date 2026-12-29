import SwiftUI

struct WalletTradeView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenConsole: () -> Void

    @State private var mode = "闪兑"
    @State private var amountText = ""
    @State private var payToken = "选择币种"
    @State private var receiveToken = "ETH"
    @State private var showPullHint = false
    @State private var showCrossChainLabel = false
    @State private var showPills = false
    @State private var klineExpanded = false
    @State private var chevronFlow = false

    private var numericAmount: Double {
        Double(amountText.trimmingCharacters(in: .whitespaces)) ?? 0
    }

    private var canTrade: Bool {
        numericAmount > 0 && payToken != "选择币种"
    }

    private var receivePrice: Double {
        store.holding(symbol: receiveToken)?.price ?? store.coin(symbol: receiveToken)?.price ?? 1547.78
    }

    private var estimatedReceive: String {
        guard canTrade, receivePrice > 0 else { return "--" }
        let payPrice: Double = payToken == "USDT" ? 1.0 : (store.holding(symbol: payToken)?.price ?? 1.0)
        let out = (numericAmount * payPrice) / receivePrice
        return String(format: "%.5f", out)
    }

    private var estimatedUSD: String {
        guard numericAmount > 0, payToken != "选择币种" else { return "$0.00" }
        let payPrice: Double = payToken == "USDT" ? 1.0 : (store.holding(symbol: payToken)?.price ?? 1.0)
        return WalletFmt.usdPrice(numericAmount * payPrice)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar
            VStack(spacing: 8) {
                WalletBrandHeaderMark(onLongPress: onOpenConsole)
                    .padding(.top, 2)
                HStack(spacing: 12) {
                    Button(action: onOpenDrawer) {
                        RobotAvatarView(size: 36)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    HStack(spacing: 20) {
                        ForEach(["闪兑", "限价"], id: \.self) { item in
                            Button {
                                mode = item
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
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 18))
                            .foregroundStyle(WalletTheme.text)
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 18))
                            .foregroundStyle(WalletTheme.text)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 10)
            .background(WalletTheme.bg)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Expanding pull-down K-line hint (appears ~0.3s after entering Trade tab)
                    if showPullHint {
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                klineExpanded.toggle()
                            }
                        } label: {
                            VStack(spacing: 3) {
                                VStack(spacing: -5) {
                                    ForEach(0..<3, id: \.self) { i in
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(WalletTheme.cyan.opacity(chevronFlow ? (0.35 + Double(i) * 0.32) : (0.95 - Double(i) * 0.25)))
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

                    // Swap cards stack
                    ZStack {
                        VStack(spacing: 10) {
                            sellCard
                            buyCard
                        }
                        swapDividerButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)

                    // Primary Trade CTA button (faded cyan disabled state when empty)
                    Button {
                        // Demo simulator confirmation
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

            Spacer(minLength: 0)
        }
        .overlay(alignment: .bottom) {
            // 3 floating quick pills sitting right above the floating tab bar
            if showPills {
                HStack(spacing: 10) {
                    tradeQuickPill(icon: "scale.3d", title: "合约")
                    tradeQuickPill(icon: "chart.bar", title: "股票")
                    tradeQuickPill(icon: "sparkle", title: "预测")
                }
                .padding(.bottom, 82)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(WalletTheme.bg.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeOut(duration: 0.28).delay(0.18)) {
                showPullHint = true
            }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.80).delay(0.32)) {
                showCrossChainLabel = true
            }
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82).delay(0.24)) {
                showPills = true
            }
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                chevronFlow = true
            }
        }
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
                                Circle().fill(WalletTheme.muted.opacity(0.45)).frame(width: 24, height: 24)
                                WalletChevronShape().fill(.white).frame(width: 8, height: 10)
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
                    Text("0.00")
                        .font(.system(size: 13))
                        .monospacedDigit()
                }
                .foregroundStyle(WalletTheme.sub)
            }

            VStack(spacing: 6) {
                TextField("0", text: $amountText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 36, weight: .semibold))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(numericAmount > 0 ? WalletTheme.text : WalletTheme.muted)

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

    private var swapDividerButton: some View {
        HStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(.white)
                    .frame(width: 38, height: 38)
                    .shadow(color: Color.black.opacity(0.06), radius: 6, y: 2)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(WalletTheme.text)
            }
            if showCrossChainLabel {
                Text("支持跨链交易")
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(WalletTheme.chipCyanText)
                    .padding(.leading, 6)
                    .padding(.trailing, 10)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .frame(height: 38)
        .background(showCrossChainLabel ? WalletTheme.chipCyanBg : Color.clear, in: Capsule())
        .offset(x: showCrossChainLabel ? 42 : 0, y: 36)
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

    private func tradeQuickPill(icon: String, title: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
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
