import SwiftUI

enum FundsAction: String, CaseIterable, Identifiable {
    case deposit = "充值"
    case withdraw = "提现"
    case transfer = "划转"

    var id: String { rawValue }
}

/// Simulated deposit / withdraw / transfer sheet driven by the editable demo data (USDT).
struct FundsSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let action: FundsAction

    @State private var amountText = ""
    @State private var message: String?

    private var amount: Double { Double(amountText) ?? 0 }

    private var maxAmount: Double {
        switch action {
        case .deposit: return 1_000_000
        case .withdraw: return store.data.tradingAccountUSDT
        case .transfer: return store.data.tradingAccountUSDT
        }
    }

    private var canConfirm: Bool { amount > 0 && amount <= maxAmount + 1e-9 }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("金额 (USDT)")
                            .font(.system(size: 15))
                        Spacer()
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 18, weight: .semibold))
                            .frame(maxWidth: 160)
                    }
                    if action != .deposit {
                        Button("全部（\(Fmt.price(maxAmount, maxDigits: 2))）") {
                            amountText = Fmt.price(maxAmount, maxDigits: 2)
                        }
                        .font(.system(size: 13))
                    }
                } header: {
                    Text("\(action.rawValue)金额")
                } footer: {
                    Text(footerText)
                        .font(.system(size: 11))
                }

                Section("说明") {
                    Text(explainText)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.sub)
                    if let message {
                        Text(message)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Theme.up)
                    }
                }

                Section {
                    Button {
                        confirm()
                    } label: {
                        Text("确认\(action.rawValue)")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(canConfirm ? Color.white : Theme.sub)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                canConfirm ? Theme.blackButton : Theme.tile,
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canConfirm)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
            .navigationTitle(action.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var footerText: String {
        switch action {
        case .deposit: return "当前总资产 \(Fmt.grouped(store.data.totalValuationUSDT)) USDT · 交易账户 \(Fmt.grouped(store.data.tradingAccountUSDT)) USDT"
        case .withdraw: return "当前交易账户可用 \(Fmt.grouped(store.data.tradingAccountUSDT)) USDT"
        case .transfer: return "交易账户 → 理财账户 · 可用 \(Fmt.grouped(store.data.tradingAccountUSDT)) USDT"
        }
    }

    private var explainText: String {
        switch action {
        case .deposit: return "充值会同时增加总资产与交易账户余额，并写入一条交易记录。"
        case .withdraw: return "提现会从总资产与交易账户中扣除，并写入一条交易记录。"
        case .transfer: return "划转把资金从交易账户挪到理财账户，总资产不变。"
        }
    }

    private func confirm() {
        var d = store.data
        switch action {
        case .deposit:
            d.totalValuationUSDT += amount
            d.tradingAccountUSDT += amount
            // "首笔交易" promo banner disappears once the user has deposited.
            d.showPromoBanner = false
            d.transactions.insert(
                DemoTransaction(title: "充值 USDT", detail: "充值入账", amountUSDT: amount, dateText: nowText()),
                at: 0
            )
        case .withdraw:
            d.totalValuationUSDT = max(d.totalValuationUSDT - amount, 0)
            d.tradingAccountUSDT = max(d.tradingAccountUSDT - amount, 0)
            d.transactions.insert(
                DemoTransaction(title: "提现 USDT", detail: "提现到账", amountUSDT: -amount, dateText: nowText()),
                at: 0
            )
        case .transfer:
            d.tradingAccountUSDT = max(d.tradingAccountUSDT - amount, 0)
            d.earnAccountUSDT += amount
            d.transactions.insert(
                DemoTransaction(title: "划转 USDT", detail: "交易账户 → 理财账户", amountUSDT: amount, dateText: nowText()),
                at: 0
            )
        }
        store.data = d
        message = "\(action.rawValue) \(Fmt.price(amount, maxDigits: 2)) USDT 成功"
        amountText = ""
    }

    private func nowText() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: Date())
    }
}
