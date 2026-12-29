import SwiftUI

struct WalletAssetsView: View {
    @EnvironmentObject private var store: WalletStore
    let onOpenDrawer: () -> Void
    let onOpenDeposit: () -> Void
    let onOpenSearch: () -> Void
    let onCopyAddress: () -> Void
    let onOpenConsole: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar
            VStack(spacing: 8) {
                WalletBrandHeaderMark(onLongPress: onOpenConsole)
                    .padding(.top, 2)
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

                    Image(systemName: "viewfinder")
                        .font(.system(size: 20, weight: .regular))
                        .foregroundStyle(WalletTheme.text)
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
        .background(WalletTheme.bg.ignoresSafeArea())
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
                .onLongPressGesture(minimumDuration: 0.6) {
                    onOpenConsole()
                }

                if store.isSyncing {
                    ProgressView()
                        .scaleEffect(0.75)
                        .tint(WalletTheme.muted)
                }
                Spacer()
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
            circleAction(icon: "arrow.down", title: "充值", emphasized: true, action: onOpenDeposit)
            Spacer()
            circleAction(icon: "arrow.up", title: "发送", emphasized: false, action: {})
            Spacer()
            circleAction(icon: "clock", title: "历史记录", emphasized: false, action: {})
            Spacer()
            circleAction(icon: "ellipsis", title: "更多", emphasized: false, action: onOpenConsole)
        }
        .padding(.horizontal, 6)
    }

    private func circleAction(icon: String, title: String, emphasized: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(emphasized ? Color.white : WalletTheme.card)
                        .frame(width: 52, height: 52)
                    if emphasized {
                        Circle()
                            .stroke(WalletTheme.cyan, lineWidth: 1.6)
                            .frame(width: 52, height: 52)
                            .shadow(color: WalletTheme.cyan.opacity(0.45), radius: 7, y: 2)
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
                Text(WalletFmt.usdPrice(store.data.cashUSD))
                    .font(.system(size: 16, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.text)
            }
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
                        WalletTokenIcon(symbol: h.symbol, chain: h.chain, size: 40)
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
                            Text(WalletFmt.usdPrice(h.amount * h.price))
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
                }
            }
        }
    }
}
