import SwiftUI

/// Search sheet (home & market search bars): filters the editable asset list and opens the coin detail page.
struct SearchView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var selected: DemoAsset?

    private var results: [DemoAsset] {
        let allowed: Set<String> = ["crypto", "stock", "etf", "metal", "related", "index", "fx", "commodity"]
        let all = store.data.assets.filter { allowed.contains($0.kind) }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty {
            return Array(all.prefix(14))
        }
        return all.filter {
            $0.symbol.lowercased().contains(q) || $0.name.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.sub)
                    TextField("搜索币种 / 股票", text: $query)
                        .font(.system(size: 16))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textFieldStyle(.plain)
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Theme.muted)
                        }
                        .buttonStyle(.plain)
                    }
                    Button("取消") {
                        dismiss()
                    }
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.sub)
                }
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 8)

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        if results.isEmpty {
                            Text("未找到相关币种或股票")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.sub)
                                .frame(maxWidth: .infinity)
                                .padding(.top, 60)
                        }
                        ForEach(results) { asset in
                            Button {
                                selected = asset
                            } label: {
                                row(asset)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Divider().overlay(Theme.line)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("搜索")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .fullScreenCover(item: $selected) { asset in
            CoinDetailView(
                asset: asset,
                onBack: { selected = nil },
                onTrade: {
                    selected = nil
                    dismiss()
                }
            )
            .environmentObject(store)
        }
    }

    private func row(_ asset: DemoAsset) -> some View {
        HStack(spacing: 10) {
            CoinIcon(symbol: asset.symbol, size: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(asset.kind == "crypto" ? "\(asset.symbol)/USDT" : asset.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                Text("\(asset.symbol) · \(asset.kindLabel)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.price(asset.price, maxDigits: asset.price < 1 ? 5 : 2))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(Fmt.percent(asset.change))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
            }
        }
        .padding(.vertical, 10)
    }
}
