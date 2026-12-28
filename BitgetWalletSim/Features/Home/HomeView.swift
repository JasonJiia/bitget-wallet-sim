import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                topBar
                balanceSection
                quickActions
                statCards
                tokensSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 110)
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Theme.accent.opacity(0.2))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: "person.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.accent)
                )
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                Text("Search")
                Spacer()
                Image(systemName: "qrcode.viewfinder")
            }
            .font(.system(size: 15))
            .foregroundStyle(Theme.textSecondary)
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(Theme.field, in: Capsule())
            Image(systemName: "globe")
                .font(.system(size: 22))
                .foregroundStyle(Theme.textPrimary)
        }
    }

    private var balanceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(store.data.walletName)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            }
            Text(Fmt.usdt(store.data.totalAssetsUSDT))
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            HStack(spacing: 6) {
                Text(Fmt.pnl(store.data.todayPnL))
                Text("Today's PnL")
                    .foregroundStyle(Theme.textSecondary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9))
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.up)
        }
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            quickAction(title: "Send", icon: "arrow.up.right")
            quickAction(title: "Receive", icon: "arrow.down.left")
            quickAction(title: "History", icon: "clock.arrow.circlepath")
            quickAction(title: "More", icon: "ellipsis")
        }
    }

    private func quickAction(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Theme.textPrimary)
                .frame(width: 24, height: 24)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                )
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.horizontal, 10)
        .frame(height: 42)
        .background(Theme.card, in: Capsule())
    }

    private var statCards: some View {
        HStack(spacing: 10) {
            statCard(title: "Card", value: Fmt.usdt(store.data.cardBalance), icon: "creditcard.fill")
            statCard(title: "Rewards", value: Fmt.usdt(store.data.rewardsBalance), icon: "gift.fill")
        }
    }

    private func statCard(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 26) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(Theme.accent)
                .frame(width: 34, height: 34)
                .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
                Text(value)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var tokensSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Tokens")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                Text(Fmt.usdt(store.data.totalAssetsUSDT))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(Theme.textPrimary)
            }
            .padding(.bottom, 6)

            ForEach(store.data.tokens) { token in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Theme.accent.opacity(0.18))
                        .frame(width: 38, height: 38)
                        .overlay(
                            Text(String(token.symbol.prefix(1)))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(token.symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        HStack(spacing: 6) {
                            Text(Fmt.usdt(token.priceUSDT))
                            Text(Fmt.percent(token.change24h))
                                .foregroundStyle(token.change24h >= 0 ? Theme.up : Theme.down)
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Fmt.amount(token.amount))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(Fmt.usdt(token.valueUSDT))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }
}
