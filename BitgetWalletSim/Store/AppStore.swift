import Foundation
import Combine

final class AppStore: ObservableObject {
    @Published var data: DemoData {
        didSet { save() }
    }

    @Published var priceTickEnabled: Bool = false {
        didSet { updateTicker() }
    }

    @Published var liveSource: String = "历史快照"
    @Published var liveUpdated: Date?
    @Published var liveUpdatesEnabled: Bool = true
    @Published var lastLiveInfo: String = "—"
    /// Valuation display unit on home / assets (tap the big number to toggle BTC <-> USDT).
    @Published var valuationInUSDT: Bool = false
    /// Real intraday price series per asset symbol (from Bitget candles / Yahoo chart), used for mini sparklines.
    @Published var sparklines: [String: [CGFloat]] = [:]

    private var timer: Timer?
    private var marketService: MarketDataService?
    private var lastSavedAt: TimeInterval = 0
    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("demo-data.json")
        if let raw = try? Data(contentsOf: fileURL),
           var decoded = try? JSONDecoder().decode(DemoData.self, from: raw) {
            // Migration: an earlier build wrongly defaulted the promo threshold to 6000; restore official 100.
            if decoded.promoThresholdText == "6000" {
                decoded.promoThresholdText = "100"
            }
            data = decoded
        } else {
            data = DemoData.makeDefault()
        }

        if let url = Bundle.main.url(forResource: "market-snapshot", withExtension: "json"),
           let raw = try? Data(contentsOf: url),
           let snapshot = try? JSONDecoder().decode(MarketSnapshot.self, from: raw),
           let spark = snapshot.spark {
            var loaded: [String: [CGFloat]] = [:]
            for (key, values) in spark {
                loaded[key] = values.map { CGFloat($0) }
            }
            sparklines = loaded
        }

        let service = MarketDataService()
        marketService = service
        service.requestProvider = { [weak self] in
            guard let self else {
                return MarketDataRequest(kindBySymbol: [:], symbols: [], contractSymbol: "BTCUSDT", spotKey: "TRXUSDT")
            }
            var kinds: [String: String] = [:]
            var symbols: [String] = []
            for asset in self.data.assets {
                kinds[asset.symbol] = asset.kind
                symbols.append(asset.symbol)
            }
            let spotKey = self.data.spotSymbol.replacingOccurrences(of: "/", with: "").uppercased()
            return MarketDataRequest(
                kindBySymbol: kinds,
                symbols: symbols,
                contractSymbol: self.data.contractSymbol,
                spotKey: spotKey
            )
        }
        service.onQuotes = { [weak self] quotes, source in
            self?.applyQuotes(quotes, source: source)
        }
        service.onSparklines = { [weak self] spark in
            guard let self else { return }
            var updated = self.sparklines
            for (key, values) in spark where values.count > 2 {
                updated[key] = values.map { CGFloat($0) }
            }
            self.sparklines = updated
        }
        service.start()
    }

    deinit {
        timer?.invalidate()
        marketService?.stop()
    }

    /// Applies live or simulated quotes (keyed by asset symbol plus "CONTRACT" / "SPOT").
    private func applyQuotes(_ quotes: [String: QuoteValue], source: String) {
        guard liveUpdatesEnabled else { return }
        var updated = data
        for (key, quote) in quotes {
            if key == "CONTRACT" {
                updated.contractPrice = quote.price
                updated.contractChange = quote.change
            } else if key == "SPOT" {
                updated.spotPrice = quote.price
                updated.spotChange = quote.change
            } else if let index = updated.assets.firstIndex(where: { $0.symbol == key }) {
                updated.assets[index].price = quote.price
                updated.assets[index].change = quote.change
            }
        }
        if updated != data {
            data = updated
        }
        // Keep the real intraday series shape and follow live price with its latest point.
        if !quotes.isEmpty {
            var series = sparklines
            var changed = false
            for (key, quote) in quotes where key != "CONTRACT" && key != "SPOT" {
                if var values = series[key], !values.isEmpty {
                    values[values.count - 1] = CGFloat(quote.price)
                    series[key] = values
                    changed = true
                }
            }
            if changed {
                sparklines = series
            }
        }
        if source != "实时行情" && liveSource != source {
            liveSource = source
        }
        if source.hasPrefix("实时") && source != "实时行情" {
            liveUpdated = Date()
            lastLiveInfo = "\(source) · \(quotes.count) 个报价"
        }
    }

    func toggleFavorite(_ symbol: String) {
        if let index = data.assets.firstIndex(where: { $0.symbol == symbol }) {
            data.assets[index].favorite.toggle()
        }
    }

    func sparkline(for symbol: String) -> [CGFloat]? {
        sparklines[symbol]
    }

    /// Trigger an immediate live-data refresh (pull-to-refresh).
    func refreshNow() {
        marketService?.refreshNow()
    }

    private func save() {
        // Live quote ticks mutate `data` every 1.5s; throttle disk writes to avoid churn.
        let now = Date().timeIntervalSince1970
        if now - lastSavedAt < 1.5 {
            return
        }
        lastSavedAt = now
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let raw = try encoder.encode(data)
            try raw.write(to: fileURL, options: .atomic)
        } catch {
            // Keep the simulator running even if persistence fails.
        }
    }

    func reset() {
        data = DemoData.makeDefault()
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
              let decoded = try? JSONDecoder().decode(DemoData.self, from: raw) else {
            return false
        }
        data = decoded
        return true
    }

    private func updateTicker() {
        timer?.invalidate()
        timer = nil
        guard priceTickEnabled else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            for index in self.data.assets.indices {
                let drift = Double.random(in: -0.0015...0.0015)
                let price = self.data.assets[index].price
                self.data.assets[index].price = max(price * (1 + drift), 0.00000001)
            }
            self.data.contractPrice = max(self.data.contractPrice * (1 + Double.random(in: -0.0008...0.0008)), 0.01)
        }
    }
}
