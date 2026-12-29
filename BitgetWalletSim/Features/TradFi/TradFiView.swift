import SwiftUI

/// TradFi tab, rebuilt from the short "交易美股，首选 Bitget" frames in the reference recording.
struct TradFiView: View {
    var onStart: () -> Void = {}
    @EnvironmentObject private var store: AppStore

    private let topTabs = ["发现", "自选", "加密货币", "股票", "大宗商品", "指数", "外汇", "链上交易"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                topBar
                tabsBar
                TradFiIllustration()
                    .frame(maxWidth: .infinity)
                    .frame(height: 210)
                    .padding(.top, 14)

                Text("交易美股，首选 Bitget")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .padding(.horizontal, 16)

                Text("股票现货、股票合约5×24小时不打烊，仅需5美元开启投资之旅")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.sub)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)

                Button {
                    onStart()
                } label: {
                    Text("开始使用")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Theme.blackButton, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.top, 24)
            }
            .padding(.top, 6)
            .padding(.bottom, 100)
        }
        .background(Theme.bg)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.sub)
                Text(store.data.searchHint)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.muted)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Theme.text).frame(width: 3.5, height: 3.5)
                }
            }
            .frame(width: 26, height: 26)
            .overlay(alignment: .topTrailing) {
                Circle().fill(Theme.brand).frame(width: 4, height: 4).offset(x: 4, y: -6)
            }
        }
        .padding(.horizontal, 16)
    }

    private var tabsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(topTabs, id: \.self) { tab in
                    HStack(spacing: 2) {
                        Text(tab)
                            .font(.system(size: 16, weight: tab == "股票" ? .bold : .regular))
                            .foregroundStyle(tab == "股票" ? Theme.text : Theme.sub)
                        if tab == "股票" {
                            Circle()
                                .fill(Theme.brand)
                                .frame(width: 4, height: 4)
                                .offset(y: -7)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 12)
        .padding(.bottom, 4)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.line).frame(height: 0.6)
        }
    }
}

/// Abstract 3D-candlestick style illustration placeholder for the TradFi hero.
struct TradFiIllustration: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xDFF4FA), Color(hex: 0xF3F4F6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 140, height: 140)
                .offset(x: 56, y: 8)

            HStack(alignment: .bottom, spacing: 12) {
                candle(body: 78, upper: 22, lower: 14, width: 16)
                candle(body: 52, upper: 16, lower: 12, width: 16)
                candle(body: 66, upper: 26, lower: 16, width: 18)
                candle(body: 92, upper: 20, lower: 12, width: 18)
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xE8ECEF), Color(hex: 0x9DA6AD)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 58, height: 58)
                        .shadow(color: Color.black.opacity(0.12), radius: 8, y: 4)
                    Image(systemName: "bitcoinsign")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.9))
                }
                .offset(y: -8)
            }
            .offset(y: 6)
        }
    }

    private func candle(body: CGFloat, upper: CGFloat, lower: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color(hex: 0xB7BEC4))
                .frame(width: 2.5, height: upper)
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xE8ECEF), Color(hex: 0x8D969D)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: width, height: body)
                .shadow(color: Color.black.opacity(0.10), radius: 4, y: 2)
            Capsule()
                .fill(Color(hex: 0xB7BEC4))
                .frame(width: 2.5, height: lower)
        }
    }
}
