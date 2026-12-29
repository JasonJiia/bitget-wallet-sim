import SwiftUI

/// 跟单页（参照录屏 0:56 画面还原：总资产、欢迎礼 Banner、频道筛选与加载骨架）。
struct FollowView: View {
    @State private var tab = "合约"

    private let tabs = ["合约", "黄金/指数", "交易机器人", "现货"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            valueBlock
            banner
            tabsBar
            skeletonList
        }
        .padding(.bottom, 20)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("跟单总资产 (BTC)")
                .font(.system(size: 14))
                .foregroundStyle(Theme.sub)
            Image(systemName: "eye")
                .font(.system(size: 13))
                .foregroundStyle(Theme.sub)
            Spacer()
            Text("我的跟单")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.text)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            HStack(spacing: 2.5) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Theme.text).frame(width: 3.5, height: 3.5)
                }
            }
            .padding(.leading, 4)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    private var valueBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("0.00")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text("BTC")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(Theme.text)
            }
            Text("≈ 0.00 CNY")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            Text("预估净利润 0.00 USDT")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.text)
                .padding(.top, 2)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var banner: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Theme.tile)
                    .frame(width: 38, height: 38)
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Color(hex: 0xB3B6BC))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("带单欢迎礼")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Text("成为合约交易专家，享30%分润 +\n200 USDT")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            VStack {
                Text("1/6")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                Spacer()
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
        )
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var tabsBar: some View {
        HStack(spacing: 16) {
            ForEach(tabs, id: \.self) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 5) {
                        Text(item)
                            .font(.system(size: 16, weight: tab == item ? .bold : .regular))
                            .foregroundStyle(tab == item ? Theme.text : Theme.sub)
                        Rectangle()
                            .fill(tab == item ? Theme.text : Color.clear)
                            .frame(width: 18, height: 2.5)
                            .clipShape(Capsule())
                    }
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 2)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.text)
        }
        .padding(.horizontal, 16)
        .padding(.top, 24)
    }

    private var skeletonList: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Theme.tile)
                        .frame(width: 34, height: 12)
                }
            }
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Theme.tile)
                    .frame(width: 120, height: 12)
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Theme.tile)
                    .frame(width: 80, height: 12)
            }
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Theme.tile)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
            ForEach(0..<3, id: \.self) { _ in
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.tile)
                        .frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Theme.tile)
                            .frame(width: 120, height: 12)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Theme.tile)
                            .frame(width: 88, height: 12)
                    }
                    Spacer()
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Theme.tile)
                        .frame(width: 62, height: 26)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
    }
}
