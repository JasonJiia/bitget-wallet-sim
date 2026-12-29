import SwiftUI
import UIKit

struct WalletAssetsView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenDeposit: () -> Void
    let onOpenSearch: () -> Void
    let onCopyAddress: () -> Void
    let onOpenConsole: () -> Void
    let onOpenAmountEditor: () -> Void

    @AppStorage("wallet_seen_stablecoin_tip") private var seenStablecoinTip = false
    @State private var cashRowFrame: CGRect = .zero

    private var showStablecoinCoachmark: Bool {
        store.cashBalanceUSD > 0.0001 && !seenStablecoinTip
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Fixed top bar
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

                        ScanLineIcon(color: WalletTheme.text, size: 20)
                            .frame(width: 32, height: 32)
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
                        accountSummary
                            .padding(.horizontal, 16)
                            .padding(.top, 14)

                        circleActionsRow
                            .padding(.horizontal, 16)
                            .padding(.top, 26)

                        cashSection
                            .padding(.horizontal, 16)
                            .padding(.top, 30)

                        cryptoSection
                            .padding(.horizontal, 16)
                            .padding(.top, 26)
                    }
                    .padding(.bottom, 108)
                }
            }
            .coordinateSpace(name: "walletAssetsRoot")
            .background(WalletTheme.bg.ignoresSafeArea())

            if showStablecoinCoachmark {
                stablecoinCoachmarkOverlay
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
    }

    private var accountSummary: some View {
        let split = WalletFmt.splitUSD(store.totalBalanceUSD)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Button(action: onOpenDrawer) {
                    HStack(spacing: 3) {
                        Text("\(store.data.emailMasked) (\(store.data.shortAddress))")
                            .font(.system(size: 14, weight: .regular))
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
            }

            HStack(alignment: .center, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(split.integer)
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(WalletTheme.text)
                    Text(split.fraction)
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(WalletTheme.muted)
                }
                .monospacedDigit()
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.45) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onOpenAmountEditor()
                }

                Spacer()

                if store.isSyncing {
                    ProgressView()
                        .scaleEffect(0.75)
                        .tint(WalletTheme.muted)
                }
            }

            if !store.hasAssets {
                Text("暂无资产，充值即可开始体验")
                    .font(.system(size: 13))
                    .foregroundStyle(WalletTheme.sub)
                    .padding(.top, 2)
            }
        }
    }

    private var circleActionsRow: some View {
        HStack(spacing: 0) {
            circleAction(icon: "arrow.down", title: "充值", emphasized: !store.hasAssets, action: onOpenDeposit)
            Spacer()
            circleAction(icon: "arrow.up", title: "发送", emphasized: false, action: {})
            Spacer()
            circleAction(icon: "clock", title: "历史记录", emphasized: false, action: {})
            Spacer()
            circleAction(icon: "ellipsis", title: "更多", emphasized: false, action: onOpenAmountEditor)
        }
        .padding(.horizontal, 6)
    }

    private func circleAction(icon: String, title: String, emphasized: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(emphasized ? Color(hex: 0xF2FAFB) : WalletTheme.card)
                        .frame(width: 52, height: 52)
                    if emphasized {
                        Circle()
                            .stroke(WalletTheme.cyan, lineWidth: 1.6)
                            .frame(width: 52, height: 52)
                            .shadow(color: WalletTheme.cyan.opacity(0.40), radius: 7, y: 2)
                    }
                    Image(systemName: icon)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                }
                Text(title)
                    .font(.system(size: 12.5, weight: .regular))
                    .foregroundStyle(WalletTheme.text)
            }
            .frame(width: 68)
        }
        .buttonStyle(.plain)
    }

    private var cashSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 4) {
                Text("现金")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(WalletTheme.text)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(WalletTheme.muted)
            }

            HStack(spacing: 12) {
                StackedUSDIcon()
                VStack(alignment: .leading, spacing: 3) {
                    Text("USD")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                    Text("开启 \(store.data.cashAPY) APY")
                        .font(.system(size: 12))
                        .foregroundStyle(WalletTheme.sub)
                }
                Spacer()
                Text(WalletFmt.cashBalance(store.cashBalanceUSD))
                    .font(.system(size: 16, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.text)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0.45) {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onOpenAmountEditor()
            }
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear {
                            cashRowFrame = geo.frame(in: .named("walletAssetsRoot"))
                        }
                        .onChange(of: geo.frame(in: .named("walletAssetsRoot"))) { _, rect in
                            cashRowFrame = rect
                        }
                }
            )
        }
    }

    private var cryptoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 4) {
                Text("加密货币")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(WalletTheme.text)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(WalletTheme.muted)
            }

            VStack(spacing: 0) {
                ForEach(store.data.holdings) { h in
                    HStack(spacing: 12) {
                        WalletTokenIcon(symbol: h.symbol, chain: h.chain, size: 40, globeForETH: true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(h.symbol)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(WalletTheme.text)
                            HStack(spacing: 5) {
                                FlashPriceText(
                                    text: WalletFmt.usdPrice(h.price),
                                    flash: store.flashTick[h.symbol],
                                    font: .system(size: 12),
                                    defaultColor: WalletTheme.sub
                                )
                                Text(WalletFmt.percent(h.change))
                                    .font(.system(size: 12.5, weight: .regular))
                                    .monospacedDigit()
                                    .foregroundStyle(h.change >= 0 ? WalletTheme.up : WalletTheme.down)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            Text(WalletFmt.holdingValue(h.amount * h.price))
                                .font(.system(size: 16, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(WalletTheme.text)
                            Text(WalletFmt.amount(h.amount))
                                .font(.system(size: 12))
                                .monospacedDigit()
                                .foregroundStyle(WalletTheme.sub)
                        }
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 0.45) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onOpenAmountEditor()
                    }
                }
            }

            Button {
                onOpenAmountEditor()
            } label: {
                Text("查看更多")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(WalletTheme.sub)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - First-time Stablecoin Coachmark (matches uploaded video 00:17)

    private var stablecoinCoachmarkOverlay: some View {
        let targetY = cashRowFrame.height > 0 ? cashRowFrame.minY - 36 : 330
        return ZStack(alignment: .topLeading) {
            Color.black.opacity(0.56)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // Highlighted white card echoing Cash > USD
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 4) {
                        Text("现金")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(WalletTheme.text)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(WalletTheme.muted)
                    }
                    HStack(spacing: 12) {
                        StackedUSDIcon()
                        VStack(alignment: .leading, spacing: 3) {
                            Text("USD")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(WalletTheme.text)
                            Text("开启 \(store.data.cashAPY) APY")
                                .font(.system(size: 12))
                                .foregroundStyle(WalletTheme.sub)
                        }
                        Spacer()
                        Text(WalletFmt.cashBalance(store.cashBalanceUSD))
                            .font(.system(size: 16, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(WalletTheme.text)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 10)

                // Cyan dot + dashed curved arrow + bubble
                HStack(alignment: .top, spacing: 6) {
                    ZStack(alignment: .topLeading) {
                        Path { p in
                            p.move(to: CGPoint(x: 16, y: 0))
                            p.addQuadCurve(to: CGPoint(x: 42, y: 40), control: CGPoint(x: 14, y: 34))
                        }
                        .stroke(WalletTheme.cyan, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))

                        Circle()
                            .fill(WalletTheme.cyan)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                            .offset(x: 10, y: -6)
                    }
                    .frame(width: 46, height: 48)
                    .padding(.leading, 22)

                    Text("你的所有稳定币资产都在这里")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.top, 24)
                }
            }
            .offset(y: max(180, targetY))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeOut(duration: 0.22)) {
                seenStablecoinTip = true
            }
        }
    }
}
