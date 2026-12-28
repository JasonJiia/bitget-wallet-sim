import SwiftUI

/// In-app editor for every piece of simulated data (everything is priced in USDT).
struct DemoDataConsoleView: View {
    @EnvironmentObject private var store: AppStore
    @State private var jsonText: String = ""
    @State private var message: String?
    @State private var showJSON = false

    var body: some View {
        Form {
            Section("钱包") {
                TextField("钱包名称", text: $store.data.walletName)
                TextField("钱包地址", text: $store.data.walletAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("今日盈亏 (USDT)", value: $store.data.todayPnL, format: .number)
                    .keyboardType(.numbersAndPunctuation)
                TextField("Card 余额 (USDT)", value: $store.data.cardBalance, format: .number)
                    .keyboardType(.decimalPad)
                TextField("Rewards 余额 (USDT)", value: $store.data.rewardsBalance, format: .number)
                    .keyboardType(.decimalPad)
            }

            Section("币种（USDT 计价）") {
                ForEach($store.data.tokens) { $token in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            TextField("符号", text: $token.symbol)
                                .textInputAutocapitalization(.characters)
                                .frame(width: 76)
                            TextField("名称", text: $token.name)
                        }
                        HStack {
                            Text("数量")
                            TextField("0", value: $token.amount, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("价格 (USDT)")
                            TextField("0", value: $token.priceUSDT, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("24h 涨跌 (%)")
                            TextField("0", value: $token.change24h, format: .number)
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    .font(.system(size: 14))
                }
                .onDelete { offsets in
                    store.data.tokens.remove(atOffsets: offsets)
                }
                Button("添加币种") {
                    store.data.tokens.append(
                        TokenHolding(symbol: "NEW", name: "New Token", amount: 0, priceUSDT: 1, change24h: 0)
                    )
                }
            }

            Section("交易记录") {
                ForEach($store.data.transactions) { $tx in
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("标题", text: $tx.title)
                        TextField("详情", text: $tx.detail)
                        HStack {
                            Text("金额 (USDT)")
                            TextField("-100", value: $tx.amountUSDT, format: .number)
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                        }
                        TextField("时间", text: $tx.dateText)
                    }
                    .font(.system(size: 14))
                }
                .onDelete { offsets in
                    store.data.transactions.remove(atOffsets: offsets)
                }
                Button("添加交易记录") {
                    store.data.transactions.insert(
                        DemoTransaction(title: "新记录", detail: "", amountUSDT: 0, dateText: "12-28 22:00"),
                        at: 0
                    )
                }
            }

            Section("其他") {
                Toggle("价格模拟波动（仅演示）", isOn: $store.priceTickEnabled)

                Button("导出 JSON 到下方文本框") {
                    jsonText = store.exportJSON()
                    showJSON = true
                }

                Button("从下方文本框导入 JSON") {
                    message = store.importJSON(jsonText) ? "导入成功" : "导入失败：JSON 格式不合法"
                }

                if showJSON {
                    TextEditor(text: $jsonText)
                        .font(.system(size: 12, design: .monospaced))
                        .frame(minHeight: 220)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Button("重置为默认演示数据", role: .destructive) {
                    store.reset()
                }
            }
        }
        .navigationTitle("演示数据")
        .navigationBarTitleDisplayMode(.inline)
        .alert("提示", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("好", role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
        .onAppear {
            if jsonText.isEmpty { jsonText = store.exportJSON() }
        }
    }
}
