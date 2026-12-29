import Foundation

struct WalletHolding: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var symbol: String
    var name: String
    var chain: String
    var amount: Double
    var price: Double
    var change: Double

    init(symbol: String, name: String, chain: String, amount: Double = 0, price: Double, change: Double) {
        self.symbol = symbol
        self.name = name
        self.chain = chain
        self.amount = amount
        self.price = price
        self.change = change
    }

    enum CodingKeys: String, CodingKey {
        case id, symbol, name, chain, amount, price, change
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol) ?? "ETH"
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? symbol
        chain = try c.decodeIfPresent(String.self, forKey: .chain) ?? "ETH"
        amount = try c.decodeIfPresent(Double.self, forKey: .amount) ?? 0
        price = try c.decodeIfPresent(Double.self, forKey: .price) ?? 0
        change = try c.decodeIfPresent(Double.self, forKey: .change) ?? 0
    }
}

struct WalletMarketCoin: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var symbol: String
    var name: String
    var chain: String
    var category: String // "hot", "main", "new"
    var marketCapUSD: Double
    var price: Double
    var change: Double
    var favorite: Bool

    init(
        symbol: String,
        name: String,
        chain: String,
        category: String,
        marketCapUSD: Double,
        price: Double,
        change: Double,
        favorite: Bool = false
    ) {
        self.symbol = symbol
        self.name = name
        self.chain = chain
        self.category = category
        self.marketCapUSD = marketCapUSD
        self.price = price
        self.change = change
        self.favorite = favorite
    }

    enum CodingKeys: String, CodingKey {
        case id, symbol, name, chain, category, marketCapUSD, price, change, favorite
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol) ?? "TOKEN"
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? symbol
        chain = try c.decodeIfPresent(String.self, forKey: .chain) ?? "SOL"
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "hot"
        marketCapUSD = try c.decodeIfPresent(Double.self, forKey: .marketCapUSD) ?? 0
        price = try c.decodeIfPresent(Double.self, forKey: .price) ?? 0
        change = try c.decodeIfPresent(Double.self, forKey: .change) ?? 0
        favorite = try c.decodeIfPresent(Bool.self, forKey: .favorite) ?? false
    }
}

struct WalletStockIndex: Identifiable, Codable, Equatable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var price: Double
    var change: Double
}

struct WalletNewsTicker: Identifiable, Codable, Equatable {
    var id: String { symbol }
    var symbol: String
    var price: Double
    var change: Double
}

struct WalletNewsItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var timeText: String
    var category: String
    var tickers: [WalletNewsTicker]

    init(title: String, timeText: String, category: String, tickers: [WalletNewsTicker]) {
        self.title = title
        self.timeText = timeText
        self.category = category
        self.tickers = tickers
    }

    enum CodingKeys: String, CodingKey {
        case id, title, timeText, category, tickers
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        timeText = try c.decodeIfPresent(String.self, forKey: .timeText) ?? ""
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "Crypto"
        tickers = try c.decodeIfPresent([WalletNewsTicker].self, forKey: .tickers) ?? []
    }
}

struct WalletDemoData: Codable, Equatable {
    var emailMasked: String
    var shortAddress: String
    var evmAddressFull: String
    var securityBadgeCount: Int
    var cashUSD: Double
    var cashAPY: String
    var fearGreedValue: Int
    var fearGreedLabel: String
    var holdings: [WalletHolding]
    var marketCoins: [WalletMarketCoin]
    var stockIndices: [WalletStockIndex]
    var news: [WalletNewsItem]

    enum CodingKeys: String, CodingKey {
        case emailMasked, shortAddress, evmAddressFull, securityBadgeCount
        case cashUSD, cashAPY, fearGreedValue, fearGreedLabel
        case holdings, marketCoins, stockIndices, news
    }

    static func makeDefault() -> WalletDemoData {
        WalletDemoData(
            emailMasked: "jia***han@163.com",
            shortAddress: "c31B",
            evmAddressFull: "0x0F6f82a4C19dE51B2A04E78cD91F0B8c31B",
            securityBadgeCount: 3,
            cashUSD: 0.0,
            cashAPY: "3.31%",
            fearGreedValue: 12,
            fearGreedLabel: "极度恐慌",
            holdings: [
                WalletHolding(symbol: "ETH", name: "Ethereum", chain: "ETH", amount: 0, price: 1547.78, change: 0.53),
                WalletHolding(symbol: "BGB", name: "Bitget Token", chain: "MORPH", amount: 0, price: 1.20, change: 0.30),
                WalletHolding(symbol: "BNB", name: "BNB", chain: "BNB", amount: 0, price: 459.59, change: 0.61),
                WalletHolding(symbol: "BTC", name: "Bitcoin", chain: "BTC", amount: 0, price: 48255.60, change: 0.20),
                WalletHolding(symbol: "POL", name: "Polygon", chain: "ETH", amount: 0, price: 0.382, change: 1.24)
            ],
            marketCoins: [
                // Hot meme / trending coins (matched verbatim to refer video)
                WalletMarketCoin(symbol: "GMC", name: "GMC", chain: "BNB", category: "hot", marketCapUSD: 1_194_000, price: 0.001194, change: 109.57, favorite: true),
                WalletMarketCoin(symbol: "2027", name: "2027", chain: "SOL", category: "hot", marketCapUSD: 1_646_400, price: 0.001712, change: 312.36),
                WalletMarketCoin(symbol: "QUANT", name: "QUANT", chain: "SOL", category: "hot", marketCapUSD: 396_800, price: 0.0004018, change: 23166.47),
                WalletMarketCoin(symbol: "PCT", name: "PCT", chain: "SOL", category: "hot", marketCapUSD: 281_000, price: 0.0002806, change: 18.42),
                WalletMarketCoin(symbol: "MAGMA", name: "MAGMA", chain: "ETH", category: "hot", marketCapUSD: 138_000_000, price: 1.38, change: 12.64),
                // Mainstream
                WalletMarketCoin(symbol: "BTC", name: "Bitcoin", chain: "BTC", category: "main", marketCapUSD: 954_000_000_000, price: 48267.77, change: 0.23, favorite: true),
                WalletMarketCoin(symbol: "ETH", name: "Ethereum", chain: "ETH", category: "main", marketCapUSD: 186_000_000_000, price: 1547.58, change: 0.52, favorite: true),
                WalletMarketCoin(symbol: "BNB", name: "BNB", chain: "BNB", category: "main", marketCapUSD: 68_000_000_000, price: 459.59, change: 0.61),
                WalletMarketCoin(symbol: "SOL", name: "Solana", chain: "SOL", category: "main", marketCapUSD: 28_600_000_000, price: 59.36, change: 1.06),
                WalletMarketCoin(symbol: "BGB", name: "Bitget Token", chain: "MORPH", category: "main", marketCapUSD: 1_440_000_000, price: 1.20, change: 0.30),
                // New picks
                WalletMarketCoin(symbol: "量子猫", name: "量子猫", chain: "SOL", category: "new", marketCapUSD: 5_500_000, price: 0.005299, change: 30.60),
                WalletMarketCoin(symbol: "VVV", name: "Venice AI", chain: "ETH", category: "new", marketCapUSD: 980_000_000, price: 37.94, change: 15.77),
                WalletMarketCoin(symbol: "TRX", name: "TRON", chain: "ETH", category: "new", marketCapUSD: 24_800_000_000, price: 0.2861, change: 0.48)
            ],
            stockIndices: [
                WalletStockIndex(symbol: "DJI", name: "道琼斯", price: 50481.92, change: -0.11),
                WalletStockIndex(symbol: "NDX", name: "纳斯达克", price: 25090.63, change: -0.38),
                WalletStockIndex(symbol: "SPX", name: "标普500", price: 7418.97, change: -0.16)
            ],
            news: [
                WalletNewsItem(
                    title: "以太坊核心开发者推进 Glamsterdam 升级讨论，聚焦区块效率与 Gas 机制优化",
                    timeText: "18分钟前",
                    category: "Crypto",
                    tickers: [
                        WalletNewsTicker(symbol: "ETH", price: 1547.31, change: -0.12)
                    ]
                ),
                WalletNewsItem(
                    title: "Evercore ISI 预计：SpaceX 明年资本开支 2374 亿美元，增 255%",
                    timeText: "37分钟前",
                    category: "观点",
                    tickers: [
                        WalletNewsTicker(symbol: "GOOGL", price: 289.39, change: 0.52),
                        WalletNewsTicker(symbol: "META", price: 725.03, change: 1.18)
                    ]
                ),
                WalletNewsItem(
                    title: "慢雾监测：巴西平台 Brasil Bitcoin 热钱包出现约 183 万美元可疑流出",
                    timeText: "2小时前",
                    category: "Crypto",
                    tickers: [
                        WalletNewsTicker(symbol: "TRX", price: 0.2861, change: 0.48),
                        WalletNewsTicker(symbol: "SOL", price: 59.36, change: 1.06)
                    ]
                ),
                WalletNewsItem(
                    title: "中国公安部刑侦局提示：多家支付机构银企直连端口遭 AI 攻击，企业账户资金被盗",
                    timeText: "2小时前",
                    category: "Crypto",
                    tickers: [
                        WalletNewsTicker(symbol: "CIBR", price: 120.0, change: 1.52),
                        WalletNewsTicker(symbol: "PFG", price: 99.38, change: -0.57)
                    ]
                ),
                WalletNewsItem(
                    title: "Venice 隐私 AI 平台代币 VVV 最高触及 38.08 美元，创上市以来新高",
                    timeText: "3小时前",
                    category: "行情异动",
                    tickers: [
                        WalletNewsTicker(symbol: "VVV", price: 37.94, change: 15.77)
                    ]
                ),
                WalletNewsItem(
                    title: "$量子猫 24 小时涨 63%，市值一度触及约 550 万美元",
                    timeText: "3小时前",
                    category: "Meme",
                    tickers: [
                        WalletNewsTicker(symbol: "量子猫", price: 0.005299, change: 30.60)
                    ]
                )
            ]
        )
    }

    var evmAddressShort: String {
        guard evmAddressFull.count > 14 else { return evmAddressFull }
        return "\(evmAddressFull.prefix(6))...\(evmAddressFull.suffix(6))"
    }
}

extension WalletDemoData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = WalletDemoData.makeDefault()
        emailMasked = try c.decodeIfPresent(String.self, forKey: .emailMasked) ?? d.emailMasked
        shortAddress = try c.decodeIfPresent(String.self, forKey: .shortAddress) ?? d.shortAddress
        evmAddressFull = try c.decodeIfPresent(String.self, forKey: .evmAddressFull) ?? d.evmAddressFull
        securityBadgeCount = try c.decodeIfPresent(Int.self, forKey: .securityBadgeCount) ?? d.securityBadgeCount
        cashUSD = try c.decodeIfPresent(Double.self, forKey: .cashUSD) ?? d.cashUSD
        cashAPY = try c.decodeIfPresent(String.self, forKey: .cashAPY) ?? d.cashAPY
        fearGreedValue = try c.decodeIfPresent(Int.self, forKey: .fearGreedValue) ?? d.fearGreedValue
        fearGreedLabel = try c.decodeIfPresent(String.self, forKey: .fearGreedLabel) ?? d.fearGreedLabel
        holdings = try c.decodeIfPresent([WalletHolding].self, forKey: .holdings) ?? d.holdings
        marketCoins = try c.decodeIfPresent([WalletMarketCoin].self, forKey: .marketCoins) ?? d.marketCoins
        stockIndices = try c.decodeIfPresent([WalletStockIndex].self, forKey: .stockIndices) ?? d.stockIndices
        news = try c.decodeIfPresent([WalletNewsItem].self, forKey: .news) ?? d.news
    }
}
