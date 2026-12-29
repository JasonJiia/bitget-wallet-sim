import Foundation
import Combine

final class WalletStore: ObservableObject {
    @Published var data: WalletDemoData {
        didSet { save() }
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

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("wallet-demo-data.json")
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(WalletDemoData.self, from: raw) {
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
            self?.isSyncing = syncing
        }
        svc.start()
    }

    deinit {
        service?.stop()
    }

    var totalBalanceUSD: Double {
        data.cashUSD + data.holdings.reduce(0) { $0 + $1.amount * $1.price }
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

    func toggleFavorite(_ symbol: String) {
        if let idx = data.marketCoins.firstIndex(where: { $0.symbol == symbol }) {
            data.marketCoins[idx].favorite.toggle()
        }
    }

    private func recordFlash(symbol: String, oldPrice: Double, newPrice: Double) {
        guard abs(newPrice - oldPrice) > max(oldPrice * 0.00005, 1e-8) else { return }
        flashCounter += 1
        let dir = newPrice >= oldPrice ? 1 : -1
        flashTick[symbol] = (dir: dir, seq: flashCounter)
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

    private func save() {
        let now = Date().timeIntervalSince1970
        guard now - lastSavedAt >= 1.5 else { return }
        lastSavedAt = now
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let raw = try? encoder.encode(data) {
            try? raw.write(to: fileURL, options: .atomic)
        }
    }

    func reset() {
        data = WalletDemoData.makeDefault()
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
        data = decoded
        return true
    }
}
