import SwiftUI

/// 自主添加自选：搜索并勾选币种 / 股票 / 指数 / 外汇，写入 demo data 的 favorite 标记。
struct AddWatchlistSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filtered: [DemoAsset] {
        let allowed: Set<String> = ["crypto", "stock", "etf", "index", "fx"]
        let list = store.data.assets.filter { allowed.contains($0.kind) }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            return list
        }
        return list.filter {
            $0.symbol.localizedCaseInsensitiveContains(q) || $0.name.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { asset in
                    Button {
                        store.toggleFavorite(asset.symbol)
                    } label: {
                        HStack(spacing: 10) {
                            CoinIcon(symbol: asset.symbol, size: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(asset.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                Text(asset.symbol)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.sub)
                            }
                            Spacer()
                            Text(Fmt.percent(asset.change))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                            Image(systemName: asset.favorite ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 18))
                                .foregroundStyle(asset.favorite ? Theme.text : Theme.muted)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.plain)
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "搜索币种 / 股票"
            )
            .navigationTitle("自主添加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
