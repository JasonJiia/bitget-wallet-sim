import SwiftUI

/// Half-screen deposit sheet matching the refer video:
/// cyan top entrance glow that fades out, immediate text with ~0.24s muted `>` icon placeholders,
/// then crossfades into real deposit icons.
struct WalletDepositSheet: View {
    @EnvironmentObject private var store: WalletStore
    let onCopyAddress: () -> Void

    @State private var isLoadingIcons = true
    @State private var showReceiveQR = false
    @State private var glowOpacity: Double = 0.0

    var body: some View {
        ZStack(alignment: .top) {
            // Soft cyan top edge entrance glow fading smoothly on settle
            RadialGradient(
                colors: [WalletTheme.cyan.opacity(0.32), WalletTheme.cyan.opacity(0.08), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 210
            )
            .frame(height: 180)
            .opacity(glowOpacity)
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 0) {
                if showReceiveQR {
                    receiveDetailView
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    contentView
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(WalletTheme.bg)
        .onAppear {
            glowOpacity = 1.0
            withAnimation(.easeOut(duration: 0.52)) {
                glowOpacity = 0.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                withAnimation(.easeOut(duration: 0.22)) {
                    isLoadingIcons = false
                }
            }
        }
    }

    private var contentView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("充值")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(WalletTheme.text)
                .padding(.top, 6)

            Text("加密货币")
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(WalletTheme.sub)
                .padding(.top, 18)
                .padding(.bottom, 10)

            Button {
                withAnimation(.easeOut(duration: 0.24)) {
                    showReceiveQR = true
                }
            } label: {
                depositCard(
                    iconKind: .receive,
                    title: "接收加密货币",
                    subtitle: "从其他钱包/交易所转入",
                    badge: nil
                )
            }
            .buttonStyle(.plain)

            Text("现金")
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(WalletTheme.sub)
                .padding(.top, 20)
                .padding(.bottom, 10)

            VStack(spacing: 12) {
                depositCard(
                    iconKind: .card,
                    title: "快捷买币",
                    subtitle: "到账快，适合小额快速买入",
                    badge: "即时"
                )
                depositCard(
                    iconKind: .bank,
                    title: "银行入金",
                    subtitle: "通过 ACH/SEPA 充值 USD/EUR 并获取稳定币",
                    badge: "0-3天 低手续费"
                )
            }
        }
    }

    private enum DepositIconKind {
        case receive, card, bank
    }

    private func depositCard(iconKind: DepositIconKind, title: String, subtitle: String, badge: String?) -> some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                if isLoadingIcons {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(WalletTheme.cardSoft)
                        .frame(width: 28, height: 28)
                        .overlay {
                            WalletChevronShape()
                                .fill(WalletTheme.muted.opacity(0.65))
                                .frame(width: 10, height: 13)
                        }
                        .transition(.opacity)
                } else {
                    depositIcon(iconKind)
                        .transition(.opacity)
                }
            }
            .frame(width: 30, height: 30, alignment: .center)

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(WalletTheme.sub)
                    .lineLimit(2)
                if let badge {
                    Text(badge)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(WalletTheme.chipCyanText)
                        .padding(.horizontal, 8)
                        .frame(height: 21)
                        .background(WalletTheme.chipCyanBg, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(WalletTheme.muted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder
    private func depositIcon(_ kind: DepositIconKind) -> some View {
        switch kind {
        case .receive:
            Image(systemName: "arrow.down.left.circle")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(WalletTheme.text)
        case .card:
            Image(systemName: "creditcard")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(WalletTheme.text)
        case .bank:
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "building.columns")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Circle()
                    .fill(WalletTheme.card)
                    .frame(width: 11, height: 11)
                    .overlay {
                        Image(systemName: "arrow.down.left")
                            .font(.system(size: 6.5, weight: .bold))
                            .foregroundStyle(WalletTheme.text)
                    }
                    .offset(x: 3, y: 2)
            }
        }
    }

    private var receiveDetailView: some View {
        VStack(spacing: 16) {
            HStack {
                Button {
                    withAnimation(.easeOut(duration: 0.22)) {
                        showReceiveQR = false
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(WalletTheme.text)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                Spacer()
                Text("接收 EVM 资产")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Spacer()
                Color.clear.frame(width: 32, height: 32)
            }

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(WalletTheme.card)
                    .frame(width: 176, height: 176)
                Image(systemName: "qrcode")
                    .font(.system(size: 128, weight: .regular))
                    .foregroundStyle(WalletTheme.text)
            }
            .padding(.top, 6)

            VStack(spacing: 6) {
                Text("EVM 通用收款地址")
                    .font(.system(size: 13))
                    .foregroundStyle(WalletTheme.sub)
                Text(store.data.evmAddressFull)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(WalletTheme.text)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
            }

            Button {
                onCopyAddress()
            } label: {
                Text("复制地址")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(WalletTheme.ctaBg, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
    }
}
