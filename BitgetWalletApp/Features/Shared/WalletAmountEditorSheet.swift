import SwiftUI
import UIKit

/// Dedicated custom balance editor sheet for Bitget Wallet:
/// accessible via long-press on Home/Wallet balance, Wallet "更多 (...)" button, or Drawer "钱包管理".
struct WalletAmountEditorSheet: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    var onOpenAdvanced: () -> Void = {}

    private enum InputMode: String, CaseIterable {
        case usd = "按美元金额 ($)"
        case quantity = "按币种数量"
    }

    @State private var cashText: String = ""
    @State private var holdingInputs: [String: String] = [:]
    @State private var inputMode: InputMode = .usd
    @State private var showAddCoin = false
    @State private var newSymbol = ""
    @State private var newChain = "ETH"
    @State private var newPriceText = "1"
    @State private var newValueText = ""
    @State private var isHydrating = false
    @FocusState private var isInputFocused: Bool

    private let cashPresets: [(label: String, value: Double)] = [
        ("清零 $0", 0),
        ("$2", 2),
        ("$100", 100),
        ("$1,000", 1000),
        ("$10,000", 10000),
        ("$50,000", 50000)
    ]

    var body: some View {
        NavigationStack {
            List {
                previewSection
                cashSection
                holdingsSection
                addCoinSection
                dangerSection
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("设置钱包金额")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("高级设置") {
                        store.saveNow()
                        onOpenAdvanced()
                    }
                    .font(.system(size: 15))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        store.saveNow()
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("收起键盘") {
                        isInputFocused = false
                    }
                    .font(.system(size: 15, weight: .medium))
                }
            }
            .onAppear {
                hydrateFields()
            }
            .onDisappear {
                store.saveNow()
            }
        }
    }

    // MARK: - Live Preview

    private var previewSection: some View {
        let split = WalletFmt.splitUSD(store.totalBalanceUSD)
        return Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("实时总资产预览")
                    .font(.system(size: 12))
                    .foregroundStyle(WalletTheme.sub)
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(split.integer)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(WalletTheme.text)
                    Text(split.fraction)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(WalletTheme.muted)
                }
                .monospacedDigit()

                HStack(spacing: 16) {
                    previewPill(label: "首页显示", value: WalletFmt.homeBalance(store.totalBalanceUSD))
                    previewPill(label: "现金 USD", value: WalletFmt.cashBalance(store.cashBalanceUSD))
                    previewPill(label: "加密货币", value: WalletFmt.holdingValue(store.cryptoBalanceUSD))
                }
            }
            .padding(.vertical, 6)
        }
    }

    private func previewPill(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(WalletTheme.sub)
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(WalletTheme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    // MARK: - Cash USD

    private var cashSection: some View {
        Section {
            HStack(spacing: 10) {
                StackedUSDIcon()
                VStack(alignment: .leading, spacing: 2) {
                    Text("现金 (USD / 稳定币)")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(WalletTheme.text)
                    Text("改完实时生效并自动保存")
                        .font(.system(size: 11.5))
                        .foregroundStyle(WalletTheme.sub)
                }
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Text("$")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(WalletTheme.sub)
                    TextField("0", text: $cashText)
                        .keyboardType(.decimalPad)
                        .focused($isInputFocused)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .frame(minWidth: 72, maxWidth: 118)
                        .onChange(of: cashText) { _, newValue in
                            guard !isHydrating else { return }
                            let sanitized = cleanDecimal(newValue)
                            if sanitized != newValue {
                                cashText = sanitized
                                return
                            }
                            let parsed = Double(sanitized) ?? 0
                            store.setCashUSD(parsed)
                        }
                    if !cashText.isEmpty && cashText != "0" {
                        Button {
                            setCashPreset(0)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(WalletTheme.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.vertical, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(cashPresets, id: \.label) { preset in
                        Button {
                            setCashPreset(preset.value)
                        } label: {
                            Text(preset.label)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(WalletTheme.text)
                                .padding(.horizontal, 11)
                                .frame(height: 30)
                                .background(WalletTheme.card, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        setCashPreset(store.cashBalanceUSD + 100)
                    } label: {
                        Text("+$100")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(WalletTheme.chipCyanText)
                            .padding(.horizontal, 11)
                            .frame(height: 30)
                            .background(WalletTheme.chipCyanBg, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    Button {
                        setCashPreset(store.cashBalanceUSD + 1000)
                    } label: {
                        Text("+$1,000")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(WalletTheme.chipCyanText)
                            .padding(.horizontal, 11)
                            .frame(height: 30)
                            .background(WalletTheme.chipCyanBg, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("现金余额")
        }
    }

    // MARK: - Crypto Holdings

    private var holdingsSection: some View {
        Section {
            Picker("输入模式", selection: $inputMode) {
                ForEach(InputMode.allCases, id: \.self) { m in
                    Text(m.rawValue).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .padding(.vertical, 2)
            .onChange(of: inputMode) { _, _ in
                hydrateHoldings()
            }

            ForEach(store.data.holdings) { h in
                holdingRow(h)
            }
        } header: {
            Text("加密货币持仓")
        } footer: {
            Text("切换到“按美元金额”时，输入 5000 会自动按当前实时单价换算成对应币种数量。")
                .font(.system(size: 11.5))
        }
    }

    private func holdingRow(_ h: WalletHolding) -> some View {
        let binding = Binding<String>(
            get: { holdingInputs[h.symbol] ?? "" },
            set: { raw in
                let clean = cleanDecimal(raw)
                holdingInputs[h.symbol] = clean
                guard !isHydrating else { return }
                let val = Double(clean) ?? 0
                if inputMode == .usd {
                    store.setHoldingUSD(symbol: h.symbol, targetUSD: val)
                } else {
                    store.setHoldingAmount(symbol: h.symbol, amount: val)
                }
            }
        )
        let complement: String = {
            if inputMode == .usd {
                return "≈ \(WalletFmt.amount(h.amount)) \(h.symbol)"
            } else {
                return "≈ \(WalletFmt.holdingValue(h.amount * h.price))"
            }
        }()

        return HStack(spacing: 10) {
            WalletTokenIcon(symbol: h.symbol, chain: h.chain, size: 34, globeForETH: true)
            VStack(alignment: .leading, spacing: 2) {
                Text(h.symbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(WalletTheme.text)
                Text("单价 \(WalletFmt.usdPrice(h.price))")
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.sub)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 3) {
                HStack(spacing: 3) {
                    if inputMode == .usd {
                        Text("$")
                            .font(.system(size: 13))
                            .foregroundStyle(WalletTheme.sub)
                    }
                    TextField("0", text: binding)
                        .keyboardType(.decimalPad)
                        .focused($isInputFocused)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 15, weight: .medium))
                        .monospacedDigit()
                        .frame(width: 96)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    if (Double(holdingInputs[h.symbol] ?? "") ?? 0) > 0 {
                        Button {
                            holdingInputs[h.symbol] = ""
                            store.setHoldingAmount(symbol: h.symbol, amount: 0)
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(WalletTheme.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(complement)
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(WalletTheme.sub)
            }
        }
        .padding(.vertical, 3)
    }

    // MARK: - Add Custom Coin

    private var addCoinSection: some View {
        Section {
            if showAddCoin {
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        TextField("币种代码 (如 SOL)", text: $newSymbol)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        TextField("链 (如 SOL)", text: $newChain)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .frame(width: 90)
                    }
                    HStack(spacing: 10) {
                        HStack(spacing: 4) {
                            Text("单价$").font(.system(size: 12)).foregroundStyle(WalletTheme.sub)
                            TextField("1", text: $newPriceText)
                                .keyboardType(.decimalPad)
                                .focused($isInputFocused)
                        }
                        HStack(spacing: 4) {
                            Text(inputMode == .usd ? "金额$" : "数量")
                                .font(.system(size: 12))
                                .foregroundStyle(WalletTheme.sub)
                            TextField("0", text: $newValueText)
                                .keyboardType(.decimalPad)
                                .focused($isInputFocused)
                        }
                    }
                    HStack {
                        Button("取消", role: .cancel) {
                            withAnimation { showAddCoin = false }
                        }
                        Spacer()
                        Button("确认添加") {
                            let sym = newSymbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                            guard !sym.isEmpty else { return }
                            let price = max(Double(cleanDecimal(newPriceText)) ?? 1, 0.000001)
                            let entered = max(Double(cleanDecimal(newValueText)) ?? 0, 0)
                            let amt = inputMode == .usd ? (entered / price) : entered
                            store.addHolding(symbol: sym, name: sym, chain: newChain, amount: amt, price: price)
                            hydrateHoldings()
                            newSymbol = ""
                            newValueText = ""
                            withAnimation { showAddCoin = false }
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(WalletTheme.chipCyanText)
                    }
                }
                .padding(.vertical, 4)
            } else {
                Button {
                    withAnimation { showAddCoin = true }
                } label: {
                    Label("添加自定义币种", systemImage: "plus.circle")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(WalletTheme.chipCyanText)
                }
            }
        }
    }

    // MARK: - Danger

    private var dangerSection: some View {
        Section {
            Button("一键清零全部资产（回到空钱包态）", role: .destructive) {
                store.clearAllBalances()
                hydrateFields()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        }
    }

    // MARK: - Helpers

    private func setCashPreset(_ val: Double) {
        isHydrating = true
        cashText = formatEditable(val)
        isHydrating = false
        store.setCashUSD(val)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func hydrateFields() {
        isHydrating = true
        cashText = formatEditable(store.cashBalanceUSD)
        isHydrating = false
        hydrateHoldings()
    }

    private func hydrateHoldings() {
        isHydrating = true
        var map: [String: String] = [:]
        for h in store.data.holdings {
            let val = inputMode == .usd ? (h.amount * h.price) : h.amount
            map[h.symbol] = formatEditable(val)
        }
        holdingInputs = map
        isHydrating = false
    }

    private func formatEditable(_ v: Double) -> String {
        if v <= 0.0000001 { return "" }
        if abs(v - v.rounded()) < 0.0001 {
            return String(format: "%.0f", v.rounded())
        }
        let s = inputMode == .usd ? String(format: "%.2f", v) : String(format: "%.6f", v)
        return s.replacingOccurrences(of: #"0+$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\.$"#, with: "", options: .regularExpression)
    }

    private func cleanDecimal(_ raw: String) -> String {
        var result = ""
        var seenDot = false
        for ch in raw {
            if ch.isNumber {
                result.append(ch)
            } else if ch == "." && !seenDot {
                seenDot = true
                result.append(ch)
            }
        }
        return result
    }
}
