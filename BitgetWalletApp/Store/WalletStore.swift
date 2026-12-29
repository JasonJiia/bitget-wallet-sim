import Foundation
import Combine

final class WalletStore: ObservableObject {
    @Published var data: WalletDemoData {
        didSet {
            if !suppressThrottledSave {
                saveThrottled()
            }
        }
    }
    @Published var liveUpdatesEnabled: Bool = true
    @Published var liveSource: String = "历史快照"
    @Published var isSyncing: Bool = false
    /// Tracks directional price flashes: symbol -> (direction +1/-1, monotonically increasing seq).
    @Published var flashTick: [String: (dir: Int, seq: Int)] = [:]

    private let fileURL: URL
    private var lastSavedAt: TimeInterval = 0
    private var service: WalletMarketService?
    private var flashCounter = 0
    private var suppressThrottledSave = false
    private var tabSyncDeadline: Date = .distantPast
    private var tabSyncToken = 0

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("wallet-demo-data.json")
        if let raw = try? Data(contentsOf: fileURL),
           var decoded = try? JSONDecoder().decode(WalletDemoData.self, from: raw) {
            // One-time migration: ensure 5th default holding POL exists for older saved files.
            if !decoded.holdings.contains(where: { $0.symbol.uppercased() == "POL" }) {
                decoded.holdings.append(
                    WalletHolding(symbol: "POL", name: "Polygon", chain: "ETH", amount: 0, price: 0.382, change: 1.24)
                )
            }
            data = decoded
        } else {
            data = WalletDemoData.makeDefault()
        }

        let svc = WalletMarketService()
        service = svc
        svc.onQuotes = { [weak self] quotes, source in
            self?.applyQuotes(quotes, source: source)
        }
        svc.onSyncState = { [weak self] syncing in
            self?.handleServiceSyncState(syncing)
        }
        svc.start()
    }

    deinit {
        service?.stop()
    }

    var cashBalanceUSD: Double {
        max(data.cashUSD, 0)
    }

    var cryptoBalanceUSD: Double {
        data.holdings.reduce(0) { $0 + max($1.amount, 0) * max($1.price, 0) }
    }

    var totalBalanceUSD: Double {
        cashBalanceUSD + cryptoBalanceUSD
    }

    var hasAssets: Bool {
        totalBalanceUSD > 0.0001
    }

    func coin(symbol: String) -> WalletMarketCoin? {
        data.marketCoins.first { $0.symbol.uppercased() == symbol.uppercased() }
    }

    func holding(symbol: String) -> WalletHolding? {
        data.holdings.first { $0.symbol.uppercased() == symbol.uppercased() }
    }

    func refreshNow() {
        service?.refreshNow()
    }

    /// Official Wallet tab entry feedback: shows right-edge spinner for at least ~0.55s while syncing quotes.
    func triggerWalletTabSync() {
        tabSyncToken += 1
        let token = tabSyncToken
        tabSyncDeadline = Date().addingTimeInterval(0.55)
        isSyncing = true
        refreshNow()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.58) { [weak self] in
            guard let self, self.tabSyncToken == token else { return }
            if Date() >= self.tabSyncDeadline {
                self.isSyncing = false
            }
        }
    }

    private func handleServiceSyncState(_ syncing: Bool) {
        if syncing {
            isSyncing = true
        } else if Date() >= tabSyncDeadline {
            isSyncing = false
        }
    }

    // MARK: - Balance Editing (always persists immediately via saveNow)

    func setCashUSD(_ amount: Double) {
        let clamped = max(0, amount.isFinite ? amount : 0)
        suppressThrottledSave = true
        data.cashUSD = clamped
        suppressThrottledSave = false
        saveNow()
    }

    func setHoldingAmount(symbol: String, amount: Double) {
        let clamped = max(0, amount.isFinite ? amount : 0)
        guard let idx = data.holdings.firstIndex(where: { $0.symbol.uppercased() == symbol.uppercased() }) else { return }
        suppressThrottledSave = true
        data.holdings[idx].amount = clamped
        suppressThrottledSave = false
        saveNow()
    }

    func setHoldingUSD(symbol: String, targetUSD: Double) {
        let clamped = max(0, targetUSD.isFinite ? targetUSD : 0)
        guard let idx = data.holdings.firstIndex(where: { $0.symbol.uppercased() == symbol.uppercased() }) else { return }
        let price = data.holdings[idx].price
        let newAmount = price > 0 ? clamped / price : 0
        suppressThrottledSave = true
        data.holdings[idx].amount = newAmount
        suppressThrottledSave = false
        saveNow()
    }

    func addHolding(symbol: String, name: String, chain: String, amount: Double, price: Double, change: Double = 0) {
        let cleanSym = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !cleanSym.isEmpty else { return }
        let cleanChain = chain.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let safePrice = max(0, price.isFinite ? price : 0)
        let safeAmount = max(0, amount.isFinite ? amount : 0)
        suppressThrottledSave = true
        if let idx = data.holdings.firstIndex(where: { $0.symbol.uppercased() == cleanSym }) {
            if safePrice > 0 { data.holdings[idx].price = safePrice }
            data.holdings[idx].amount = safeAmount
            if !cleanChain.isEmpty { data.holdings[idx].chain = cleanChain }
        } else {
            data.holdings.append(
                WalletHolding(
                    symbol: cleanSym,
                    name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? cleanSym : name,
                    chain: cleanChain.isEmpty ? "ETH" : cleanChain,
                    amount: safeAmount,
                    price: safePrice > 0 ? safePrice : 1.0,
                    change: change
                )
            )
        }
        suppressThrottledSave = false
        saveNow()
    }

    func clearAllBalances() {
        suppressThrottledSave = true
        data.cashUSD = 0
        for idx in data.holdings.indices {
            data.holdings[idx].amount = 0
        }
        suppressThrottledSave = false
        saveNow()
    }

    func toggleFavorite(_ symbol: String) {
        if let idx = data.marketCoins.firstIndex(where: { $0.symbol == symbol }) {
            data.marketCoins[idx].favorite.toggle()
            saveNow()
        }
    }

    private func applyQuotes(_ quotes: [String: WalletQuoteValue], source: String) {
        guard liveUpdatesEnabled else { return }
        var updated = data
        var flashes = flashTick
        var changedFlash = false

        func bumpFlash(_ symbol: String, old: Double, new: Double) {
            guard abs(new - old) > max(old * 0.00005, 1e-8) else { return }
            flashCounter += 1
            flashes[symbol] = (dir: new >= old ? 1 : -1, seq: flashCounter)
            changedFlash = true
        }

        for (key, q) in quotes {
            if let idx = updated.holdings.firstIndex(where: { $0.symbol == key }) {
                let old = updated.holdings[idx].price
                updated.holdings[idx].price = q.price
                updated.holdings[idx].change = q.change
                bumpFlash(key, old: old, new: q.price)
            }
            if let idx = updated.marketCoins.firstIndex(where: { $0.symbol == key }) {
                let old = updated.marketCoins[idx].price
                if old > 0 && q.price > 0 && updated.marketCoins[idx].marketCapUSD > 0 {
                    updated.marketCoins[idx].marketCapUSD *= (q.price / old)
                }
                updated.marketCoins[idx].price = q.price
                updated.marketCoins[idx].change = q.change
                bumpFlash("M_" + key, old: old, new: q.price)
            }
            if let idx = updated.stockIndices.firstIndex(where: { $0.symbol == key }) {
                let old = updated.stockIndices[idx].price
                updated.stockIndices[idx].price = q.price
                updated.stockIndices[idx].change = q.change
                bumpFlash("I_" + key, old: old, new: q.price)
            }
            for ni in updated.news.indices {
                if let ti = updated.news[ni].tickers.firstIndex(where: { $0.symbol == key }) {
                    updated.news[ni].tickers[ti].price = q.price
                    updated.news[ni].tickers[ti].change = q.change
                }
            }
        }
        if updated != data {
            data = updated
        }
        if changedFlash {
            flashTick = flashes
        }
        if source != "实时行情" && source != "离线模拟" {
            liveSource = source
        }
    }

    private func saveThrottled() {
        let now = Date().timeIntervalSince1970
        guard now - lastSavedAt >= 1.5 else { return }
        saveNow()
    }

    func saveNow() {
        lastSavedAt = Date().timeIntervalSince1970
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let raw = try? encoder.encode(data) {
            try? raw.write(to: fileURL, options: .atomic)
        }
    }

    func reset() {
        suppressThrottledSave = true
        data = WalletDemoData.makeDefault()
        suppressThrottledSave = false
        saveNow()
    }

    func exportJSON() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let raw = try? encoder.encode(data) else { return "{}" }
        return String(data: raw, encoding: .utf8) ?? "{}"
    }

    @discardableResult
    func importJSON(_ text: String) -> Bool {
        guard let raw = text.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(WalletDemoData.self, from: raw) else {
            return false
        }
        suppressThrottledSave = true
        data = decoded
        suppressThrottledSave = false
        saveNow()
        return true
    }
}
