import SwiftUI

/// Hidden demo data console for Bitget Wallet:
/// long-press "Bitget Wallet" header mark, long-press wallet balance, or tap "设置" in drawer.
struct WalletConsoleView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("wallet_seen_stablecoin_tip") private var seenStablecoinTip = false
    @State private var jsonText = ""
    @State private var showJSON = false
    @State private var toastMsg: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("快捷金额设置") {
                    LabeledContent("当前总资产", value: WalletFmt.homeBalance(store.totalBalanceUSD))
                    HStack {
                        Text("现金 USD")
                        Spacer()
                        TextField("0", value: $store.data.cashUSD, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack(spacing: 8) {
                        ForEach([0.0, 2.0, 100.0, 1000.0, 10000.0], id: \.self) { val in
                            Button(val == 0 ? "$0" : "$\(Int(val))") {
                                store.setCashUSD(val)
                            }
                            .buttonStyle(.bordered)
                            .font(.system(size: 12))
                        }
                    }
                    Button("一键清零全部资产", role: .destructive) {
                        store.clearAllBalances()
                        toastMsg = "已清零全部资产"
                    }
                }

                Section("数据源状态") {
                    LabeledContent("当前数据源", value: store.liveSource)
                    Toggle("自动联网/跳价刷新", isOn: $store.liveUpdatesEnabled)
                }

                Section("账号信息") {
                    TextField("脱敏邮箱", text: $store.data.emailMasked)
                    TextField("短后缀", text: $store.data.shortAddress)
                    TextField("完整 EVM 地址", text: $store.data.evmAddressFull)
                    Stepper("安全中心角标: \(store.data.securityBadgeCount)", value: $store.data.securityBadgeCount, in: 0...99)
                }

                Section("资产与情绪") {
                    HStack {
                        Text("现金 USD")
                        Spacer()
                        TextField("0", value: $store.data.cashUSD, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("现金 APY")
                        Spacer()
                        TextField("3.31%", text: $store.data.cashAPY)
                            .multilineTextAlignment(.trailing)
                    }
                    Stepper("恐慌贪婪指数: \(store.data.fearGreedValue)", value: $store.data.fearGreedValue, in: 0...100)
                    TextField("情绪标签", text: $store.data.fearGreedLabel)
                }

                Section("钱包持仓") {
                    ForEach($store.data.holdings) { $h in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(h.symbol) · \(h.chain)")
                                .font(.system(size: 14, weight: .semibold))
                            HStack(spacing: 10) {
                                miniField("数量", value: $h.amount)
                                miniField("单价", value: $h.price)
                                miniField("涨跌%", value: $h.change)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("导入 / 导出 / 重置") {
                    Button("导出 JSON") {
                        jsonText = store.exportJSON()
                        showJSON = true
                    }
                    Button("导入 JSON") {
                        toastMsg = store.importJSON(jsonText) ? "导入成功" : "JSON 格式错误"
                    }
                    if showJSON {
                        TextEditor(text: $jsonText)
                            .font(.system(size: 12, design: .monospaced))
                            .frame(minHeight: 180)
                    }
                    Button("重置首次稳定币引导提示") {
                        seenStablecoinTip = false
                        toastMsg = "下次切回钱包页（现金>0）将重新显示引导气泡"
                    }
                    Button("恢复默认演示数据", role: .destructive) {
                        store.reset()
                        toastMsg = "已重置"
                    }
                }
            }
            .navigationTitle("Bitget Wallet 设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        store.saveNow()
                        dismiss()
                    }
                }
            }
            .onDisappear {
                store.saveNow()
            }
            .alert("提示", isPresented: Binding(
                get: { toastMsg != nil },
                set: { if !$0 { toastMsg = nil } }
            )) {
                Button("好", role: .cancel) { toastMsg = nil }
            } message: {
                Text(toastMsg ?? "")
            }
        }
    }

    private func miniField(_ title: String, value: Binding<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 10)).foregroundStyle(WalletTheme.sub)
            TextField("0", value: value, format: .number)
                .keyboardType(.numbersAndPunctuation)
                .font(.system(size: 13))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(WalletTheme.card, in: RoundedRectangle(cornerRadius: 6))
        }
    }
}
