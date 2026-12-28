import Foundation

struct TokenHolding: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var symbol: String
    var name: String
    var amount: Double
    var priceUSDT: Double
    var change24h: Double

    var valueUSDT: Double { amount * priceUSDT }
}

struct DemoTransaction: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var detail: String
    var amountUSDT: Double
    var dateText: String
}

/// All editable simulator data. Everything is denominated in USDT.
struct DemoData: Codable, Equatable {
    var walletName: String
    var walletAddress: String
    var todayPnL: Double
    var cardBalance: Double
    var rewardsBalance: Double
    var tokens: [TokenHolding]
    var transactions: [DemoTransaction]

    var totalAssetsUSDT: Double {
        tokens.reduce(0) { $0 + $1.valueUSDT }
    }

    static func makeDefault() -> DemoData {
        DemoData(
            walletName: "Wallet 01",
            walletAddress: "0x7A3c4F9d2B8e6C1a5D0f3E7b9C2d4A6e8F0b1C3d",
            todayPnL: 652.8,
            cardBalance: 1024.12,
            rewardsBalance: 406.27,
            tokens: [
                TokenHolding(symbol: "USDT", name: "Tether USD", amount: 2150.00, priceUSDT: 1.00, change24h: 0.01),
                TokenHolding(symbol: "USDC", name: "USD Coin", amount: 1580.50, priceUSDT: 1.00, change24h: 0.02),
                TokenHolding(symbol: "BTC", name: "Bitcoin", amount: 0.7231, priceUSDT: 64160.5, change24h: 2.35),
                TokenHolding(symbol: "ETH", name: "Ethereum", amount: 1.25, priceUSDT: 3150.20, change24h: 0.79),
                TokenHolding(symbol: "SOL", name: "Solana", amount: 12.368, priceUSDT: 76.23, change24h: -1.45)
            ],
            transactions: [
                DemoTransaction(title: "收到 USDT", detail: "从 0x9F2...c41a", amountUSDT: 500, dateText: "12-28 21:16"),
                DemoTransaction(title: "兑换 BTC → USDT", detail: "汇率 1 BTC = 64,160.5 USDT", amountUSDT: -1200, dateText: "12-27 10:42"),
                DemoTransaction(title: "转出 USDC", detail: "至 0x3B7...e90d", amountUSDT: -250, dateText: "12-26 18:05")
            ]
        )
    }
}
