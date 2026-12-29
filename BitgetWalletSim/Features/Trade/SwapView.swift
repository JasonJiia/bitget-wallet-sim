import SwiftUI

/// 闪兑页（参照录屏 1:18–1:22 画面还原），USDT ⇄ USDGO 可输入数量并演示兑换。
struct SwapView: View {
    @EnvironmentObject private var store: AppStore
    @State private var fromSymbol = "USDT"
    @State private var toSymbol = "USDGO"
    @State private var amountText = ""

    private var fromAsset: DemoAsset? { store.data.asset(fromSymbol) }
    private var toAsset: DemoAsset? { store.data.asset(toSymbol) }
    private var amount: Double { Double(amountText) ?? 0 }
    private var fromPrice: Double { fromAsset?.price ?? 1 }
    private var toPrice: Double { toAsset?.price ?? 1 }
    private var receiveAmount: Double { amount * fromPrice / max(toPrice, 0.0000001) }
    private var canSwap: Bool { amount > 0 && amount <= (fromAsset?.amount ?? 0) + 1e-9 }
    private var rateText: String {
        if amountText.isEmpty {
            return "--"
        }
        return String(format: "%.4f", toPrice / max(fromPrice, 0.0000001))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            notice
            header
            consumeCard.padding(.top, 14)
            switchButton
            receiveCard
            rateRow
            confirmButton
        }
        .padding(.bottom, 20)
    }

    private var notice: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 13))
            Text("BTC、USDT 等加密资产可直接兑换热门股票代币，双向互换，秒级成交。")
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 2)
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(Theme.text)
        .padding(12)
        .background(Color(hex: 0xEAF4F9), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var header: some View {
        HStack {
            Text("闪兑")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.text)
            Spacer()
            HStack(spacing: 14) {
                Image(systemName: "questionmark.square.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.text)
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.text)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var consumeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 4) {
                Text("消耗")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Spacer()
                Text("可用 (3个来源)：\(Fmt.price(fromAsset?.amount ?? 0, maxDigits: 2))")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
                Image(systemName: "plus.square.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
            }
            HStack(spacing: 6) {
                CoinIcon(symbol: fromSymbol, size: 24)
                Text(fromSymbol)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(Theme.sub)
                Spacer(minLength: 6)
                TextField("2.1~2,970,000", text: $amountText)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.plain)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Spacer()
                Button("最大") {
                    amountText = Fmt.price(fromAsset?.amount ?? 0, maxDigits: 2)
                }
                .font(.system(size: 11))
                .foregroundStyle(Theme.sub)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
    }

    private var switchButton: some View {
        Button {
            let old = fromSymbol
            fromSymbol = toSymbol
            toSymbol = old
            amountText = ""
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.text)
                .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 2)
    }

    private var receiveCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("获得")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            HStack(spacing: 6) {
                CoinIcon(symbol: toSymbol, size: 24)
                Text(toSymbol)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.text)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(Theme.sub)
                Spacer(minLength: 6)
                Text(amountText.isEmpty ? "2.0982~2,967,329.4035" : Fmt.grouped(receiveAmount, digits: 4))
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(amountText.isEmpty ? Theme.muted : Theme.text)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
        }
        .padding(14)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16)
    }

    private var rateRow: some View {
        HStack(spacing: 6) {
            Text("兑换率")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub)
            Spacer()
            Text("1 \(toSymbol) ≈ \(rateText) \(fromSymbol)")
                .font(.system(size: 12))
                .foregroundStyle(Theme.text)
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.sub)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var confirmButton: some View {
        Button {
            executeSwap()
        } label: {
            Text("兑换")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(canSwap ? Color.white : Theme.sub)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    canSwap ? Theme.blackButton : Theme.tile,
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .disabled(!canSwap)
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private func executeSwap() {
        guard let fromIndex = store.data.assets.firstIndex(where: { $0.symbol == fromSymbol }),
              let toIndex = store.data.assets.firstIndex(where: { $0.symbol == toSymbol }) else {
            return
        }
        store.data.assets[fromIndex].amount -= amount
        store.data.assets[toIndex].amount += receiveAmount
        amountText = ""
    }
}
