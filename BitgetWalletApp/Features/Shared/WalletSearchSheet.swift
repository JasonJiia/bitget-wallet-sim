import SwiftUI

struct WalletSearchSheet: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var isFocused: Bool

    private var filteredCoins: [WalletMarketCoin] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return store.data.marketCoins }
        return store.data.marketCoins.filter {
            $0.symbol.lowercased().contains(q) || $0.name.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(WalletTheme.sub)
                        TextField("搜索币种、合约或地址", text: $query)
                            .font(.system(size: 15))
                            .focused($isFocused)
                        if !query.isEmpty {
                            Button {
                                query = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(WalletTheme.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(WalletTheme.card, in: Capsule())

                    Button("取消") { dismiss() }
                        .font(.system(size: 15))
                        .foregroundStyle(WalletTheme.text)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filteredCoins) { coin in
                            HStack(spacing: 12) {
                                WalletTokenIcon(symbol: coin.symbol, chain: coin.chain, size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(coin.symbol)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(WalletTheme.text)
                                    Text(WalletFmt.marketCapCN(coin.marketCapUSD))
                                        .font(.system(size: 12))
                                        .foregroundStyle(WalletTheme.sub)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(WalletFmt.usdPrice(coin.price))
                                        .font(.system(size: 15, weight: .semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(WalletTheme.text)
                                    Text(WalletFmt.percent(coin.change))
                                        .font(.system(size: 12, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(coin.change >= 0 ? WalletTheme.up : WalletTheme.down)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                        }
                    }
                }
            }
            .background(WalletTheme.bg)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear { isFocused = true }
        }
    }
}
