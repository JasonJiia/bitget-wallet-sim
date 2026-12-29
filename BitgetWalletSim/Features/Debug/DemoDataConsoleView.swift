import SwiftUI

/// In-app editor for every piece of simulated data (all values are USDT-denominated).
/// Hidden entry points: assets page (long-press "资产估值" / tap the history icon) or the floating mascot menu.
struct DemoDataConsoleView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var jsonText = ""
    @State private var message: String?
    @State private var showJSON = false

    var body: some View {
        Form {
            Section {
                Text("演示数据全部保存在本机，以 USDT 计价。修改后各页面实时生效（联网行情会自动刷新价格）。")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sub)
            }

            Section("行情数据源") {
                LabeledContent("当前数据源", value: store.liveSource)
                LabeledContent("最近一次联网结果", value: store.lastLiveInfo)
                if let updated = store.liveUpdated {
                    LabeledContent("最近联网更新", value: updated.formatted(date: .omitted, time: .standard))
                }
                Toggle("联网/模拟行情自动刷新", isOn: $store.liveUpdatesEnabled)
                Text("优先联网获取实时行情（Bitget / 新浪财经 / Yahoo Finance / DexScreener，无需 API Key）；断网时使用内置真实历史快照并围绕真实价格做有界模拟波动。关闭自动刷新后会保留你在下方手动修改的数值。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
            }

            Section("账户与估值") {
                numberRow("总资产估值 (USDT)", value: $store.data.totalValuationUSDT)
                numberRow("CNY 汇率", value: $store.data.cnyRate)
                numberRow("交易账户余额 (USDT)", value: $store.data.tradingAccountUSDT)
                numberRow("理财账户余额 (USDT)", value: $store.data.earnAccountUSDT)
                numberRow("今日盈亏 (USDT)", value: $store.data.todayPnLUSDT, signed: true)
            }

            Section("合约交易页") {
                textRow("合约对", text: $store.data.contractSymbol)
                numberRow("合约价格", value: $store.data.contractPrice)
                numberRow("涨跌幅 (%)", value: $store.data.contractChange, signed: true)
                Stepper("杠杆 \(store.data.contractLeverage)x", value: $store.data.contractLeverage, in: 1...125)
                textRow("资金费率", text: $store.data.fundingRateText)
                textRow("资金费率倒计时", text: $store.data.fundingCountdownText)
            }

            Section("现货 / 链上交易 / 闪兑") {
                textRow("现货对（如 TRX/USDT）", text: $store.data.spotSymbol)
                textRow("现货名称（如 TRON）", text: $store.data.spotName)
                textRow("现货代币（如 TRX）", text: $store.data.spotToken)
                numberRow("现货价格", value: $store.data.spotPrice)
                numberRow("现货涨跌 (%)", value: $store.data.spotChange, signed: true)
                textRow("链上代币（如 UGR）", text: $store.data.chainSymbol)
                textRow("链上标签一（如 $1.57亿）", text: $store.data.chainMarketCapText)
                textRow("链上标签二（如 78.7%）", text: $store.data.chainExtraText)
                numberRow("链上价格", value: $store.data.chainPrice)
                numberRow("链上涨跌 (%)", value: $store.data.chainChange, signed: true)
            }

            Section("文案") {
                textRow("活动文案前缀", text: $store.data.promoLeadText)
                textRow("活动门槛金额", text: $store.data.promoThresholdText)
                textRow("活动文案中缀", text: $store.data.promoMiddleText)
                textRow("活动奖励金额", text: $store.data.promoRewardText)
                textRow("活动文案后缀", text: $store.data.promoTrailText)
                Toggle("显示首页活动横幅", isOn: $store.data.showPromoBanner)
                textRow("活动倒计时", text: $store.data.promoCountdownText)
                textRow("搜索框占位", text: $store.data.searchHint)
                textRow("简报日期", text: $store.data.marketBriefDate)
                VStack(alignment: .leading, spacing: 4) {
                    Text("市场简报标题")
                        .font(.system(size: 15))
                    TextField("市场简报标题", text: $store.data.marketBriefTitle, axis: .vertical)
                        .lineLimit(2...5)
                        .font(.system(size: 14))
                }
            }

            Section("行情与持仓（USDT 计价）") {
                ForEach($store.data.assets) { $asset in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(asset.symbol)
                                .font(.system(size: 14, weight: .semibold))
                            Text(asset.name)
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.sub)
                            Spacer()
                            Text(asset.kindLabel)
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.sub)
                        }
                        HStack(spacing: 8) {
                            fieldBox(title: "数量") {
                                TextField("0", value: $asset.amount, format: .number)
                                    .keyboardType(.decimalPad)
                            }
                            fieldBox(title: "价格") {
                                TextField("0", value: $asset.price, format: .number)
                                    .keyboardType(.decimalPad)
                            }
                            fieldBox(title: "涨跌%") {
                                TextField("0", value: $asset.change, format: .number)
                                    .keyboardType(.numbersAndPunctuation)
                            }
                        }
                        Toggle("首页自选", isOn: $asset.favorite)
                            .font(.system(size: 12))
                    }
                    .padding(.vertical, 2)
                }
                .onDelete { offsets in
                    store.data.assets.remove(atOffsets: offsets)
                }
                Button("添加资产") {
                    store.data.assets.append(
                        DemoAsset(
                            symbol: "NEW",
                            name: "New Token",
                            kind: "crypto",
                            kindLabel: "加密货币",
                            amount: 0,
                            price: 1,
                            change: 0
                        )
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
                        DemoTransaction(title: "新记录", detail: "", amountUSDT: 0, dateText: "12-29 00:00"),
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
                    message = "已重置为默认数据"
                }
            }
        }
        .navigationTitle("演示数据")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("完成") { dismiss() }
            }
        }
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

    private func numberRow(_ title: String, value: Binding<Double>, signed: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 15))
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(signed ? .numbersAndPunctuation : .decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 15))
                .frame(maxWidth: 160)
        }
    }

    private func textRow(_ title: String, text: Binding<String>) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 15))
            Spacer()
            TextField("", text: text)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 15))
                .frame(maxWidth: 190)
        }
    }

    private func fieldBox<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(Theme.sub)
            content()
                .font(.system(size: 13))
                .textFieldStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}
