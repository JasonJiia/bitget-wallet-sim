import SwiftUI
import Combine

struct WalletPayView: View {
    let onOpenDrawer: () -> Void
    let onOpenDeposit: () -> Void
    let onOpenConsole: () -> Void

    @State private var showBTCBadge = false
    @State private var promoIndex = 0
    private let flipTimer = Timer.publish(every: 2.2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar
            VStack(spacing: 6) {
                WalletBrandHeaderMark(onLongPress: onOpenConsole)
                    .padding(.top, 0)
                HStack {
                    Button(action: onOpenDrawer) {
                        RobotAvatarView(size: 36)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    // Official circular-clipped region badge + chevron
                    HStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: 0xDE2910))
                                .frame(width: 22, height: 22)
                            Image(systemName: "star.fill")
                                .font(.system(size: 7.5))
                                .foregroundStyle(Color(hex: 0xFFDE00))
                                .offset(x: -4, y: -3)
                            Image(systemName: "star.fill")
                                .font(.system(size: 3.5))
                                .foregroundStyle(Color(hex: 0xFFDE00))
                                .offset(x: 2.5, y: -5.5)
                            Image(systemName: "star.fill")
                                .font(.system(size: 3.5))
                                .foregroundStyle(Color(hex: 0xFFDE00))
                                .offset(x: 4, y: -2)
                            Image(systemName: "star.fill")
                                .font(.system(size: 3.5))
                                .foregroundStyle(Color(hex: 0xFFDE00))
                                .offset(x: 2.5, y: 1.5)
                        }
                        .clipShape(Circle())
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(WalletTheme.text)
                    }
                    .padding(.leading, 5)
                    .padding(.trailing, 9)
                    .frame(height: 32)
                    .background(WalletTheme.card, in: Capsule())
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 10)
            .background(WalletTheme.bg)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // 3 quick action pills
                    HStack(spacing: 10) {
                        payPill(icon: "building.columns", title: "虚拟账户")
                        payPill(icon: "iphone", title: "手机充值")
                        payPill(icon: "qrcode.viewfinder", title: "扫码支付")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)

                    // Bitget Wallet Card Hero (standard ~1.58:1 proportion)
                    walletCardHero
                        .padding(.top, 24)
                        .padding(.horizontal, 34)

                    Text("笔笔消费赚资产")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(WalletTheme.text)
                        .padding(.top, 22)

                    Text("最高享3%返现，返现资产包括比特币、黄金、股票、\nUSDC 等")
                        .font(.system(size: 13))
                        .foregroundStyle(WalletTheme.sub)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .padding(.horizontal, 28)
                        .padding(.top, 8)

                    // CTA button + floating lime reward bubble
                    ZStack(alignment: .topTrailing) {
                        Button(action: onOpenDeposit) {
                            Text("立即申请")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(WalletTheme.text)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(WalletTheme.ctaBg, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 12)

                        VStack(spacing: 0) {
                            Text("赢取高达 $20 奖励")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(WalletTheme.text)
                                .padding(.horizontal, 10)
                                .frame(height: 24)
                                .background(WalletTheme.lime, in: Capsule())
                            Path { p in
                                p.move(to: CGPoint(x: 0, y: 0))
                                p.addLine(to: CGPoint(x: 8, y: 0))
                                p.addLine(to: CGPoint(x: 4, y: 5))
                                p.closeSubpath()
                            }
                            .fill(WalletTheme.lime)
                            .frame(width: 8, height: 5)
                        }
                        .offset(x: -14, y: -4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)

                    shoppingPromoBanner
                        .padding(.top, 26)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("购物")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(WalletTheme.text)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(WalletTheme.muted)
                        }

                        HStack(spacing: 10) {
                            shopTile(icon: "gift.fill", title: "礼品卡", color: Color(hex: 0x0AA8B8))
                            shopTile(icon: "gamecontroller.fill", title: "游戏充值", color: Color(hex: 0x6D5CE6))
                            shopTile(icon: "simcard.fill", title: "eSIM", color: Color(hex: 0x16B979))
                            shopTile(icon: "airplane", title: "机酒预订", color: Color(hex: 0x3D8BF5))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                }
                .padding(.bottom, 108)
            }
            .scrollBounceBehavior(.always, axes: .vertical)
        }
        .background(WalletTheme.bg.ignoresSafeArea())
        .onReceive(flipTimer) { _ in
            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                showBTCBadge.toggle()
            }
        }
    }

    private func payPill(icon: String, title: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 13))
            Text(title)
                .font(.system(size: 13, weight: .regular))
                .lineLimit(1)
        }
        .foregroundStyle(WalletTheme.text)
        .frame(maxWidth: .infinity)
        .frame(height: 36)
        .background(WalletTheme.card, in: Capsule())
    }

    private var walletCardHero: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x062530), WalletTheme.darkCard],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                ForEach([110.0, 155.0, 200.0, 245.0], id: \.self) { size in
                    Circle()
                        .stroke(WalletTheme.cyan.opacity(0.08), lineWidth: 1)
                        .frame(width: size, height: size)
                        .offset(x: 40, y: 10)
                }

                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xD8DCE2), Color(hex: 0x99A1AD)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 34, height: 24)
                    Image(systemName: "wave.3.right")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.65))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(.leading, 22)
                .offset(y: -4)

                WalletChevronShape()
                    .fill(WalletTheme.chevronGradient)
                    .frame(width: 46, height: 58)

                // Bottom-left `[>] Bitget Wallet` mark inside cyan rounded square
                HStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                            .fill(WalletTheme.cyan)
                            .frame(width: 15, height: 15)
                        WalletChevronShape()
                            .fill(WalletTheme.darkCard)
                            .frame(width: 7.5, height: 9.5)
                    }
                    Text("Bitget Wallet")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.90))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.leading, 20)
                .padding(.bottom, 16)
            }
            .frame(height: 192)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.18), radius: 18, y: 10)

            // Rotating cashback reward badge (NO white border; switches warm gold <-> BTC orange)
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: showBTCBadge
                                ? [Color(hex: 0xF7A942), Color(hex: 0xE88225)]
                                : [Color(hex: 0xFFE382), Color(hex: 0xE6A82E)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                    .shadow(color: Color.black.opacity(0.16), radius: 8, y: 4)

                if showBTCBadge {
                    Text("₿")
                        .font(.system(size: 25, weight: .black))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    VStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 1.5).fill(Color(hex: 0xFFF7CE)).frame(width: 16, height: 5)
                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 1.5).fill(Color(hex: 0xFFF0AD)).frame(width: 12, height: 5)
                            RoundedRectangle(cornerRadius: 1.5).fill(Color(hex: 0xFFF0AD)).frame(width: 12, height: 5)
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .rotation3DEffect(.degrees(showBTCBadge ? 360 : 0), axis: (x: 0, y: 1, z: 0))
            .offset(x: 12, y: 12)
        }
    }

    private var shoppingPromoBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("购物狂欢，低至 2 折")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Text("礼品卡、游戏充值、eSIM、AI点数、机票和酒店")
                    .font(.system(size: 11))
                    .foregroundStyle(WalletTheme.sub)
                    .lineLimit(2)
                HStack(spacing: 4) {
                    Capsule().fill(promoIndex == 0 ? WalletTheme.text : WalletTheme.muted.opacity(0.45)).frame(width: 12, height: 2.5)
                    Capsule().fill(promoIndex == 1 ? WalletTheme.text : WalletTheme.muted.opacity(0.45)).frame(width: 6, height: 2.5)
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 8)
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(WalletTheme.cyan)
                .frame(width: 82, height: 52)
                .overlay {
                    VStack(spacing: 1) {
                        Text("UP TO")
                            .font(.system(size: 8, weight: .bold))
                        Text("80% OFF")
                            .font(.system(size: 12, weight: .black))
                    }
                    .foregroundStyle(.black)
                }
                .rotationEffect(.degrees(-7))
        }
        .padding(16)
        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 16)
        .onTapGesture {
            withAnimation { promoIndex = (promoIndex + 1) % 2 }
        }
    }

    private func shopTile(icon: String, title: String, color: Color) -> some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(WalletTheme.card)
                    .frame(height: 54)
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(color)
            }
            Text(title)
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(WalletTheme.text)
        }
        .frame(maxWidth: .infinity)
    }
}
