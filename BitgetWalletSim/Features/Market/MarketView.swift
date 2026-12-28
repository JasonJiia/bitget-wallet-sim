import SwiftUI

struct MarketView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        NavigationStack {
            List {
                Section("行情（模拟数据）") {
                    ForEach(store.data.tokens) { token in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(token.symbol)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text(token.name)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(Fmt.usdt(token.priceUSDT))
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text(Fmt.percent(token.change24h))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(token.change24h >= 0 ? Theme.up : Theme.down)
                            }
                        }
                        .padding(.vertical, 4)
                        .listRowBackground(Theme.card)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("行情")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
