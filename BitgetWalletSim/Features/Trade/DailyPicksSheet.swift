import SwiftUI

/// 每日精选弹层（参照录屏中闪兑页上方的每日精选卡片）。
struct DailyPicksSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("每日精选")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    pickCard(
                        iconSymbol: "ANT",
                        name: "Claude agent",
                        tag: "AI · 24h 热门",
                        change: "+13,716.39%",
                        extra: "+$255.26",
                        bought: "已买入 $3,305.01"
                    )
                    pickCard(
                        iconSymbol: "BTC",
                        name: "GoldMind",
                        tag: "Meme · 新上线",
                        change: "+8,017.21%",
                        extra: "$255.26 · 100%",
                        bought: "已买入 $1,517.47"
                    )
                    pickCard(
                        iconSymbol: "NVDA",
                        name: "DeepSeek 81: 买盘回暖",
                        tag: "AI · 链上热门",
                        change: "+2,417.40%",
                        extra: "+$1,204.33",
                        bought: "已买入 $14,477.99"
                    )
                    Button("7天内不再提示") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.bg)
        .presentationDetents([.fraction(0.8)])
        .presentationDragIndicator(.hidden)
    }

    private func pickCard(
        iconSymbol: String,
        name: String,
        tag: String,
        change: String,
        extra: String,
        bought: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                CoinIcon(symbol: iconSymbol, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                    Text(tag)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
                Spacer(minLength: 4)
                Text(extra)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
            }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(change)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.up)
                    Text("24h 涨幅")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(bought)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                    Text("24h 成交额")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }
            }
            Button {
            } label: {
                Text("买入")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(Theme.blackButton, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }
}
