import SwiftUI

/// Half-screen deposit sheet matching the refer video:
/// grabber bar, ~0.32s skeleton shimmer transition, then crypto & cash deposit cards.
struct WalletDepositSheet: View {
    @EnvironmentObject private var store: WalletStore
    let onCopyAddress: () -> Void

    @State private var isLoading = true
    @State private var showReceiveQR = false
    @State private var shimmerPhase = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showReceiveQR {
                receiveDetailView
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if isLoading {
                skeletonView
                    .transition(.opacity)
            } else {
                contentView
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(WalletTheme.bg)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                shimmerPhase = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                withAnimation(.easeOut(duration: 0.22)) {
                    isLoading = false
                }
            }
        }
    }

    private var skeletonView: some View {
        VStack(alignment: .leading, spacing: 14) {
            RoundedRectangle(cornerRadius: 8)
                .fill(WalletTheme.cardSoft)
                .frame(width: 72, height: 26)
                .padding(.top, 6)

            RoundedRectangle(cornerRadius: 6)
                .fill(WalletTheme.cardSoft)
                .frame(width: 58, height: 14)
                .padding(.top, 6)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(WalletTheme.cardSoft)
                .frame(height: 76)

            RoundedRectangle(cornerRadius: 6)
                .fill(WalletTheme.cardSoft)
                .frame(width: 44, height: 14)
                .padding(.top, 8)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(WalletTheme.cardSoft)
                .frame(height: 92)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(WalletTheme.cardSoft)
                .frame(height: 98)
        }
        .opacity(shimmerPhase ? 0.55 : 1.0)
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
                    icon: "arrow.down.left.circle",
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
                    icon: "creditcard",
                    title: "快捷买币",
                    subtitle: "到账快，适合小额快速买入",
                    badge: "即时"
                )
                depositCard(
                    icon: "building.columns",
                    title: "银行入金",
                    subtitle: "通过 ACH/SEPA 充值 USD/EUR 并获取稳定币",
                    badge: "0-3天 低手续费"
                )
            }
        }
    }

    private func depositCard(icon: String, title: String, subtitle: String, badge: String?) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(WalletTheme.text)
                .frame(width: 28, alignment: .center)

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

            // Clean geometric placeholder QR matrix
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
