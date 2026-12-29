import Foundation

struct DemoAsset: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var symbol: String
    var name: String
    var kind: String
    var kindLabel: String
    var amount: Double
    var price: Double
    var change: Double
    var favorite: Bool
    var tags: [String]
    var note: String
    var unit: String

    init(
        symbol: String,
        name: String,
        kind: String,
        kindLabel: String,
        amount: Double = 0,
        price: Double,
        change: Double,
        favorite: Bool = false,
        tags: [String] = [],
        note: String = "",
        unit: String = "USDT"
    ) {
        self.symbol = symbol
        self.name = name
        self.kind = kind
        self.kindLabel = kindLabel
        self.amount = amount
        self.price = price
        self.change = change
        self.favorite = favorite
        self.tags = tags
        self.note = note
        self.unit = unit
    }

    enum CodingKeys: String, CodingKey {
        case id, symbol, name, kind, kindLabel, amount, price, change, favorite, tags, note, unit
    }

    /// Tolerant decoding: missing or newly-added fields fall back to defaults instead of resetting the user's data.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol) ?? "NEW"
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? "crypto"
        kindLabel = try c.decodeIfPresent(String.self, forKey: .kindLabel) ?? "加密货币"
        amount = try c.decodeIfPresent(Double.self, forKey: .amount) ?? 0
        price = try c.decodeIfPresent(Double.self, forKey: .price) ?? 0
        change = try c.decodeIfPresent(Double.self, forKey: .change) ?? 0
        favorite = try c.decodeIfPresent(Bool.self, forKey: .favorite) ?? false
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        unit = try c.decodeIfPresent(String.self, forKey: .unit) ?? "USDT"
    }
}

struct DemoTransaction: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var detail: String
    var amountUSDT: Double
    var dateText: String

    init(title: String, detail: String, amountUSDT: Double, dateText: String) {
        self.title = title
        self.detail = detail
        self.amountUSDT = amountUSDT
        self.dateText = dateText
    }

    enum CodingKeys: String, CodingKey {
        case id, title, detail, amountUSDT, dateText
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
        amountUSDT = try c.decodeIfPresent(Double.self, forKey: .amountUSDT) ?? 0
        dateText = try c.decodeIfPresent(String.self, forKey: .dateText) ?? ""
    }
}

/// All editable simulator data. Values are USDT-denominated unless stated otherwise.
struct DemoData: Codable, Equatable {
    // Account summary
    var totalValuationUSDT: Double
    var cnyRate: Double
    var tradingAccountUSDT: Double
    var earnAccountUSDT: Double
    var todayPnLUSDT: Double

    // Contract trade page
    var contractSymbol: String
    var contractPrice: Double
    var contractChange: Double
    var contractLeverage: Int
    var fundingRateText: String
    var fundingCountdownText: String

    // Spot trade page (TRX/USDT)
    var spotName: String
    var spotSymbol: String
    var spotToken: String
    var spotPrice: Double
    var spotChange: Double

    // Onchain trade page (UGR) and demo quote
    var chainSymbol: String
    var chainMarketCapText: String
    var chainExtraText: String
    var chainPrice: Double
    var chainChange: Double

    // Texts
    var promoLeadText: String
    var promoThresholdText: String
    var promoMiddleText: String
    var promoRewardText: String
    var promoTrailText: String
    var showPromoBanner: Bool
    var promoCountdownText: String
    var searchHint: String
    var marketBriefDate: String
    var marketBriefTitle: String

    var assets: [DemoAsset]
    var transactions: [DemoTransaction]

    var btcPrice: Double {
        assets.first(where: { $0.symbol == "BTC" })?.price ?? 48496.4
    }

    var totalValuationBTC: Double {
        totalValuationUSDT / max(btcPrice, 0.0001)
    }

    var totalValuationCNY: Double {
        totalValuationUSDT * cnyRate
    }

    func asset(_ symbol: String) -> DemoAsset? {
        assets.first(where: { $0.symbol == symbol })
    }

    enum CodingKeys: String, CodingKey {
        case totalValuationUSDT, cnyRate, tradingAccountUSDT, earnAccountUSDT, todayPnLUSDT
        case contractSymbol, contractPrice, contractChange, contractLeverage, fundingRateText, fundingCountdownText
        case spotName, spotSymbol, spotToken, spotPrice, spotChange
        case chainSymbol, chainMarketCapText, chainExtraText, chainPrice, chainChange
        case promoLeadText, promoThresholdText, promoMiddleText, promoRewardText, promoTrailText, showPromoBanner, promoCountdownText
        case searchHint, marketBriefDate, marketBriefTitle
        case assets, transactions
    }

    static func makeDefault() -> DemoData {
        DemoData(
            totalValuationUSDT: 1.0,
            cnyRate: 6.68,
            tradingAccountUSDT: 0,
            earnAccountUSDT: 0,
            todayPnLUSDT: 0,
            contractSymbol: "BTCUSDT",
            contractPrice: 48530.9,
            contractChange: -2.75,
            contractLeverage: 20,
            fundingRateText: "-0.0034%",
            fundingCountdownText: "00:01:15(8h)",
            spotName: "TRON",
            spotSymbol: "TRX/USDT",
            spotToken: "TRX",
            spotPrice: 0.28319,
            spotChange: -1.42,
            chainSymbol: "UGR",
            chainMarketCapText: "$1.57亿",
            chainExtraText: "78.7%",
            chainPrice: 1.026,
            chainChange: 3.89,
            promoLeadText: "首笔交易 ≥ ",
            promoThresholdText: "100",
            promoMiddleText: " USDT 可得",
            promoRewardText: "400",
            promoTrailText: "福利金",
            showPromoBanner: true,
            promoCountdownText: "6D : 22 : 53 : 25",
            searchHint: "XAUT",
            marketBriefDate: "2026-12-29",
            marketBriefTitle: "🔥 Bitget 美股热点狙击 | 2026.12.29 主线：芯片出口管制落地 | 中美博弈·稀土反制·设备股反弹·古巴打击",
            assets: [
                // Home tiles / watchlist / discover
                DemoAsset(symbol: "BTC", name: "Bitcoin", kind: "crypto", kindLabel: "加密货币", price: 48496.4, change: -2.79, favorite: true),
                DemoAsset(symbol: "XRP", name: "Ripple", kind: "crypto", kindLabel: "加密货币", price: 0.7597, change: -5.47, favorite: true, tags: ["短线承压", "资金流入"], note: "Scott Melker 警告，美国委员会的变动可能加剧市场波动"),
                DemoAsset(symbol: "SOL", name: "Solana", kind: "crypto", kindLabel: "加密货币", price: 76.23, change: -3.16, favorite: true),
                DemoAsset(symbol: "USDGO", name: "USDGO", kind: "crypto", kindLabel: "加密货币", price: 1.0007, change: 0.01, favorite: true),
                DemoAsset(symbol: "USDT", name: "Tether", kind: "crypto", kindLabel: "加密货币", amount: 1, price: 1.0, change: 0.01, favorite: false),
                DemoAsset(symbol: "USDC", name: "USD Coin", kind: "crypto", kindLabel: "加密货币", amount: 0, price: 1.0, change: 0.02, favorite: false),
                DemoAsset(symbol: "ETH", name: "Ethereum", kind: "crypto", kindLabel: "加密货币", amount: 0, price: 1580.64, change: 6.01, favorite: false),
                DemoAsset(symbol: "HOME", name: "HOME", kind: "crypto", kindLabel: "加密货币", price: 0.013576, change: 43.78, favorite: false, tags: ["反转做多", "趋势上行"], note: "《30岁前购房法案》拟提供购房援助，有望降低购房门槛"),
                DemoAsset(symbol: "ICP", name: "Internet Computer", kind: "crypto", kindLabel: "加密货币", price: 1.429, change: 2.44, favorite: false, tags: ["动量做多", "短线承压"], note: "Dominic Williams 警告称，加密行业正失去其作为价值储存手段的地位"),
                DemoAsset(symbol: "ZEC", name: "Zcash", kind: "crypto", kindLabel: "加密货币", price: 825.52, change: 4.29, favorite: false, tags: ["趋势上行"], note: "Zcash 隐私交易活跃度上升，链上资金持续流入"),
                DemoAsset(symbol: "NEAR", name: "NEAR", kind: "crypto", kindLabel: "加密货币", price: 2.1253, change: -3.00, favorite: false, tags: ["趋势做空", "短线承压"], note: "各交易平台表现不一，削弱了 NEAR DEX 活动..."),
                DemoAsset(symbol: "VVV", name: "VVV", kind: "crypto", kindLabel: "加密货币", price: 33.681, change: 4.99, favorite: false, tags: ["鲸鱼增持", "回购事件"], note: "0xc998 增加 VVV 敞口，释放出巨鲸买入需求..."),
                DemoAsset(symbol: "DOGE", name: "Dogecoin", kind: "crypto", kindLabel: "加密货币", price: 0.14702, change: -3.35, favorite: false),
                DemoAsset(symbol: "SKYAI", name: "SKYAI", kind: "crypto", kindLabel: "加密货币", price: 0.08871, change: -2.52, favorite: false),
                // Stocks / ETFs
                DemoAsset(symbol: "NVDA", name: "英伟达", kind: "stock", kindLabel: "股票", price: 139.57, change: -1.63, favorite: true, tags: ["增长指引上调", "短线承压"], note: "Tigress 指出英伟达重拾领导优势，AI 需求保持强劲..."),
                DemoAsset(symbol: "ANT", name: "Anthropic", kind: "stock", kindLabel: "股票", price: 154.95, change: -1.38, favorite: true, tags: ["趋势上行", "短线承压"], note: "分析师给出的目标价整体较为保守，令前景预期..."),
                DemoAsset(symbol: "TSLA", name: "特斯拉", kind: "stock", kindLabel: "股票", price: 381.98, change: -2.72, favorite: false, tags: ["短线承压", "合作进展"], note: "三星的芯片协议有助于提升特斯拉未来的 AI 算力..."),
                DemoAsset(symbol: "QQQ", name: "纳指100ETF", kind: "etf", kindLabel: "股票", price: 532.40, change: -0.74, favorite: true),
                DemoAsset(symbol: "MU", name: "美光科技", kind: "stock", kindLabel: "股票", price: 101.20, change: -2.74, favorite: true),
                DemoAsset(symbol: "AAPL", name: "苹果", kind: "stock", kindLabel: "股票", price: 325.76, change: 2.45, favorite: false),
                DemoAsset(symbol: "GOOGL", name: "Google", kind: "stock", kindLabel: "股票", price: 331.10, change: 0.08, favorite: false),
                DemoAsset(symbol: "MSFT", name: "微软", kind: "stock", kindLabel: "股票", price: 490.10, change: 0.51, favorite: false),
                DemoAsset(symbol: "AMZN", name: "Amazon", kind: "stock", kindLabel: "股票", price: 251.48, change: 1.06, favorite: false),
                DemoAsset(symbol: "HOOD", name: "Robinhood", kind: "stock", kindLabel: "股票", price: 110.43, change: 3.88, favorite: false),
                DemoAsset(symbol: "ORCL", name: "Oracle", kind: "stock", kindLabel: "股票", price: 159.25, change: 1.62, favorite: false),
                // Commodities
                DemoAsset(symbol: "XAU", name: "黄金", kind: "metal", kindLabel: "贵金属", price: 3599.64, change: -1.34, favorite: false),
                DemoAsset(symbol: "XAG", name: "白银", kind: "metal", kindLabel: "贵金属", price: 41.91, change: -2.23, favorite: false),
                DemoAsset(symbol: "XAUT", name: "XAUT/USDT", kind: "related", kindLabel: "现货", price: 3580.74, change: -1.34, favorite: false),
                DemoAsset(symbol: "XAUUSDT", name: "XAUUSDT", kind: "related", kindLabel: "永续", price: 3600.01, change: -1.33, favorite: false),
                DemoAsset(symbol: "XAUUSD", name: "黄金", kind: "related", kindLabel: "黄金/指数", price: 3595.02, change: -1.29, favorite: false),
                DemoAsset(symbol: "XAGUSD", name: "白银", kind: "commodity", kindLabel: "金属", price: 41.91, change: -2.23, favorite: false),
                DemoAsset(symbol: "CL", name: "WTI原油", kind: "commodity", kindLabel: "能源", price: 79.573, change: -1.95, favorite: false),
                DemoAsset(symbol: "USOUSD", name: "WTI原油", kind: "commodity", kindLabel: "能源", price: 79.742, change: -1.61, favorite: false),
                DemoAsset(symbol: "UKOUSD", name: "布伦特原油", kind: "commodity", kindLabel: "能源", price: 89.407, change: -0.85, favorite: false),
                DemoAsset(symbol: "R7", name: "布伦特原油", kind: "commodity", kindLabel: "能源", price: 87.490, change: -1.09, favorite: false),
                // Onchain
                DemoAsset(symbol: "Snape", name: "Snape", kind: "onchain", kindLabel: "链上", price: 0.0006637, change: 83.09, favorite: false, unit: "$"),
                DemoAsset(symbol: "2027", name: "2027", kind: "onchain", kindLabel: "链上", price: 0.0006542, change: 2443.88, favorite: false, unit: "$"),
                DemoAsset(symbol: "CARDS", name: "CARDS", kind: "onchain", kindLabel: "链上", price: 0.1456, change: -13.59, favorite: false, unit: "$"),
                // Indices
                DemoAsset(symbol: "NDX", name: "纳斯达克100", kind: "index", kindLabel: "指数", price: 23373.65, change: -3.65, favorite: false),
                DemoAsset(symbol: "SPX", name: "标普500", kind: "index", kindLabel: "指数", price: 6491.29, change: -2.77, favorite: false),
                DemoAsset(symbol: "DJI", name: "道琼斯工业平均", kind: "index", kindLabel: "指数", price: 41856.45, change: -2.29, favorite: false),
                DemoAsset(symbol: "DAX", name: "德国DAX", kind: "index", kindLabel: "指数", price: 24078.10, change: -2.03, favorite: false),
                DemoAsset(symbol: "FTSE", name: "英国富时100", kind: "index", kindLabel: "指数", price: 9878.89, change: -1.32, favorite: false),
                DemoAsset(symbol: "N225", name: "日经225", kind: "index", kindLabel: "指数", price: 55139.43, change: -2.35, favorite: false),
                DemoAsset(symbol: "HSI", name: "恒生指数", kind: "index", kindLabel: "指数", price: 25141.16, change: -1.77, favorite: false),
                // FX
                DemoAsset(symbol: "USDJPY", name: "美元/日元", kind: "fx", kindLabel: "外汇", price: 162.548, change: 0.47, favorite: false),
                DemoAsset(symbol: "EURUSD", name: "欧元/美元", kind: "fx", kindLabel: "外汇", price: 1.06752, change: -0.15, favorite: false),
                DemoAsset(symbol: "GBPAUD", name: "英镑/澳元", kind: "fx", kindLabel: "外汇", price: 1.96361, change: -0.20, favorite: false),
                DemoAsset(symbol: "GBPUSD", name: "英镑/美元", kind: "fx", kindLabel: "外汇", price: 1.27771, change: -0.08, favorite: false),
                DemoAsset(symbol: "USDCNH", name: "美元/离岸人民币", kind: "fx", kindLabel: "外汇", price: 6.68137, change: 0.03, favorite: false),
                DemoAsset(symbol: "AUDUSD", name: "澳元/美元", kind: "fx", kindLabel: "外汇", price: 0.65068, change: 0.18, favorite: false),
                DemoAsset(symbol: "GBPCHF", name: "英镑/瑞郎", kind: "fx", kindLabel: "外汇", price: 1.10436, change: 0.05, favorite: false),
                DemoAsset(symbol: "CHFJPY", name: "瑞郎/日元", kind: "fx", kindLabel: "外汇", price: 188.054, change: 0.67, favorite: false),
                DemoAsset(symbol: "USDCAD", name: "美元/加元", kind: "fx", kindLabel: "外汇", price: 1.43613, change: 0.18, favorite: false),
                DemoAsset(symbol: "USDHKD", name: "美元/港元", kind: "fx", kindLabel: "外汇", price: 7.80012, change: -0.02, favorite: false)
            ],
            transactions: [
                DemoTransaction(title: "收到 USDT", detail: "从 0x9F2...c41a", amountUSDT: 500, dateText: "12-28 21:16"),
                DemoTransaction(title: "合约开多 BTCUSDT", detail: "20x · 全仓", amountUSDT: -1200, dateText: "12-27 10:42"),
                DemoTransaction(title: "转出 USDC", detail: "至 0x3B7...e90d", amountUSDT: -250, dateText: "12-26 18:05")
            ]
        )
    }
}

extension DemoData {
    /// Tolerant decoding so older saved demo-data.json files survive schema additions.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = DemoData.makeDefault()
        totalValuationUSDT = try c.decodeIfPresent(Double.self, forKey: .totalValuationUSDT) ?? d.totalValuationUSDT
        cnyRate = try c.decodeIfPresent(Double.self, forKey: .cnyRate) ?? d.cnyRate
        tradingAccountUSDT = try c.decodeIfPresent(Double.self, forKey: .tradingAccountUSDT) ?? d.tradingAccountUSDT
        earnAccountUSDT = try c.decodeIfPresent(Double.self, forKey: .earnAccountUSDT) ?? d.earnAccountUSDT
        todayPnLUSDT = try c.decodeIfPresent(Double.self, forKey: .todayPnLUSDT) ?? d.todayPnLUSDT
        contractSymbol = try c.decodeIfPresent(String.self, forKey: .contractSymbol) ?? d.contractSymbol
        contractPrice = try c.decodeIfPresent(Double.self, forKey: .contractPrice) ?? d.contractPrice
        contractChange = try c.decodeIfPresent(Double.self, forKey: .contractChange) ?? d.contractChange
        contractLeverage = try c.decodeIfPresent(Int.self, forKey: .contractLeverage) ?? d.contractLeverage
        fundingRateText = try c.decodeIfPresent(String.self, forKey: .fundingRateText) ?? d.fundingRateText
        fundingCountdownText = try c.decodeIfPresent(String.self, forKey: .fundingCountdownText) ?? d.fundingCountdownText
        spotName = try c.decodeIfPresent(String.self, forKey: .spotName) ?? d.spotName
        spotSymbol = try c.decodeIfPresent(String.self, forKey: .spotSymbol) ?? d.spotSymbol
        spotToken = try c.decodeIfPresent(String.self, forKey: .spotToken) ?? d.spotToken
        spotPrice = try c.decodeIfPresent(Double.self, forKey: .spotPrice) ?? d.spotPrice
        spotChange = try c.decodeIfPresent(Double.self, forKey: .spotChange) ?? d.spotChange
        chainSymbol = try c.decodeIfPresent(String.self, forKey: .chainSymbol) ?? d.chainSymbol
        chainMarketCapText = try c.decodeIfPresent(String.self, forKey: .chainMarketCapText) ?? d.chainMarketCapText
        chainExtraText = try c.decodeIfPresent(String.self, forKey: .chainExtraText) ?? d.chainExtraText
        chainPrice = try c.decodeIfPresent(Double.self, forKey: .chainPrice) ?? d.chainPrice
        chainChange = try c.decodeIfPresent(Double.self, forKey: .chainChange) ?? d.chainChange
        promoLeadText = try c.decodeIfPresent(String.self, forKey: .promoLeadText) ?? d.promoLeadText
        promoThresholdText = try c.decodeIfPresent(String.self, forKey: .promoThresholdText) ?? d.promoThresholdText
        promoMiddleText = try c.decodeIfPresent(String.self, forKey: .promoMiddleText) ?? d.promoMiddleText
        promoRewardText = try c.decodeIfPresent(String.self, forKey: .promoRewardText) ?? d.promoRewardText
        promoTrailText = try c.decodeIfPresent(String.self, forKey: .promoTrailText) ?? d.promoTrailText
        showPromoBanner = try c.decodeIfPresent(Bool.self, forKey: .showPromoBanner) ?? d.showPromoBanner
        promoCountdownText = try c.decodeIfPresent(String.self, forKey: .promoCountdownText) ?? d.promoCountdownText
        searchHint = try c.decodeIfPresent(String.self, forKey: .searchHint) ?? d.searchHint
        marketBriefDate = try c.decodeIfPresent(String.self, forKey: .marketBriefDate) ?? d.marketBriefDate
        marketBriefTitle = try c.decodeIfPresent(String.self, forKey: .marketBriefTitle) ?? d.marketBriefTitle
        assets = try c.decodeIfPresent([DemoAsset].self, forKey: .assets) ?? d.assets
        transactions = try c.decodeIfPresent([DemoTransaction].self, forKey: .transactions) ?? d.transactions
    }
}
