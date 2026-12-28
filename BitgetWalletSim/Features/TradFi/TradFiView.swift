import SwiftUI

/// TradFi tab: no user screenshot was provided for this tab yet; built from the short
/// "交易美股，首选 Bitget" frames visible in the reference screen recording.
struct TradFiView: View {
    @EnvironmentObject private var store: AppStore

    private var indexAssets: [DemoAsset] {
        store.data.assets.filter { $0.kind == "index" }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header
                heroCard
                Text("热门指数")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .padding(.horizontal, 16)
                indexList
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .background(Theme.bg)
    }

    private var header: some View {
        HStack {
            Text("TradFi")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.text)
            Spacer()
            HStack(spacing: 14) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Image(systemName: "bell.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.text)
            }
        }
        .padding(.horizontal, 16)
    }

    private var heroCard: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xDDF8FC), Color(hex: 0xF3F4F6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 160, height: 108)
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundStyle(Theme.text)
            }
            .padding(.top, 6)

            Text("交易美股，首选 Bitget")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.text)

            Text("覆盖超 7,000 只美股与 ETF，低至 0 佣金，支持零碎股交易")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("开始使用")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 156, height: 38)
                .background(Theme.blackButton, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 16)
    }

    private var indexList: some View {
        VStack(spacing: 0) {
            ForEach(indexAssets) { asset in
                HStack(spacing: 10) {
                    CoinIcon(symbol: asset.symbol, size: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(asset.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        Text(asset.kindLabel)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.sub)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Fmt.grouped(asset.price, digits: 2))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        Text(Fmt.percent(asset.change))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(asset.change >= 0 ? Theme.up : Theme.down)
                    }
                }
                .padding(.vertical, 8)
                Divider().overlay(Theme.line)
            }
        }
        .padding(.horizontal, 12)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
    }
}
