import Foundation
import CoreFoundation
import Combine

struct QuoteValue: Codable {
    var price: Double
    var change: Double
}

struct MarketSnapshot: Codable {
    var generatedAt: String
    var generatedAtEpoch: Int?
    var source: String?
    var quotes: [String: QuoteValue]
    var btc1mCloses: [Double]?
    var spark: [String: [Double]]? = nil
}

struct MarketDataRequest {
    var kindBySymbol: [String: String]
    var symbols: [String]
    var contractSymbol: String
    var spotKey: String
}

/// Live market data engine (keyless public endpoints) with offline fallback.
/// Primary sources: Bitget REST (crypto spot + USDT-M futures), Sina hq (US stocks/indices/HSI/FX/gold),
/// Yahoo Finance chart (DAX/FTSE/N225), DexScreener (onchain tokens).
/// Offline: bundled real snapshot (`market-snapshot.json`) + on-device cache + bounded simulated ticks
/// anchored to the last real prices, so values never drift arbitrarily far from real data.
final class MarketDataService {
    var requestProvider: (() -> MarketDataRequest)?
    var onQuotes: (([String: QuoteValue], String) -> Void)?
    /// Periodic real intraday series updates (symbol -> closes) for realistic sparklines.
    var onSparklines: (([String: [Double]]) -> Void)?

    private let session: URLSession
    private let cacheURL: URL
    private var pollTimer: Timer?
    private var simTimer: Timer?
    private var isRefreshing = false
    private var anchors: [String: QuoteValue] = [:]
    private var deviations: [String: Double] = [:]
    private var hasLive = false
    private var started = false
    private var lastCacheSave: TimeInterval = 0
    private var yahooCursor = 0
    private var dexCursor = 0
    private var sparkKeysCursor = 0
    private var yahooSparkCursor = 0
    private var refreshTick = 0
    private var lastLiveSource = "历史快照"

    private static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1"
    private static let cryptoKeys: [String] = ["BTC", "XRP", "SOL", "USDGO", "NEAR", "DOGE", "ETH", "SKYAI", "HOME", "ICP", "ZEC"]
    private static let cryptoPerpOnlyKeys: [String] = ["VVV"]
    private static let yahooSymbols: [String: String] = ["DAX": "^GDAXI", "FTSE": "^FTSE", "N225": "^N225"]
    private static let sinaIndexCodes: [String: String] = ["NDX": "gb_$ndx", "SPX": "gb_$inx", "DJI": "gb_$dji", "HSI": "rt_hkHSI"]
    private static let metalKeys: [String] = ["XAUT", "XAUUSDT", "XAUUSD"]
    /// Official Bitget stock tiles use Bitget's tokenized-stock spot pairs (rNVDA, rANT, ...).
    private static let rStockSymbols: [String: String] = [
        "NVDA": "RNVDAUSDT", "ANT": "RANTUSDT", "TSLA": "RTSLAUSDT",
        "QQQ": "RQQQUSDT", "SPY": "RSPYUSDT", "AAPL": "RAAPLUSDT"
    ]
    private static let dexMints: [(key: String, mint: String)] = [
        ("Snape", "4xiJeoxuZxuHURTLWfWtvbNdbhz1kEAPjPh7s7Zcpump"),
        ("2027", "8LfGm2V7n27JRxdNuJsWoWJxHCwtDGZUxU3SU1wpump"),
        ("CARDS", "CARDSccUMFKoPRZxt5vt3ksUbxEFEcnZ3H2pd3dKxYjp")
    ]

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 20
        config.httpMaximumConnectionsPerHost = 5
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        cacheURL = docs.appendingPathComponent("market-cache.json")
    }

    deinit {
        pollTimer?.invalidate()
        simTimer?.invalidate()
    }

    // MARK: - Lifecycle

    func start() {
        guard !started else { return }
        started = true
        loadInitialSnapshot()
        // .common run-loop mode keeps ticking while the user is scrolling a ScrollView.
        let poll = Timer(timeInterval: 8, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        let sim = Timer(timeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.simulateTick()
        }
        RunLoop.main.add(poll, forMode: .common)
        RunLoop.main.add(sim, forMode: .common)
        pollTimer = poll
        simTimer = sim
        refresh()
        refreshTileSparklines()
    }

    func stop() {
        started = false
        pollTimer?.invalidate()
        pollTimer = nil
        simTimer?.invalidate()
        simTimer = nil
    }

    /// Manual pull-to-refresh entry point (reuses the regular poll routine).
    func refreshNow() {
        refresh()
    }

    private func loadInitialSnapshot() {
        guard anchors.isEmpty else { return }
        if let url = Bundle.main.url(forResource: "market-snapshot", withExtension: "json"),
           let raw = try? Data(contentsOf: url),
           let snapshot = try? JSONDecoder().decode(MarketSnapshot.self, from: raw) {
            anchors = snapshot.quotes
            lastLiveSource = "历史快照 \(snapshot.generatedAt.prefix(16))"
            emit(snapshot.quotes, source: lastLiveSource)
        }
        if let raw = try? Data(contentsOf: cacheURL),
           let cache = try? JSONDecoder().decode(MarketSnapshot.self, from: raw),
           !cache.quotes.isEmpty {
            for (key, value) in cache.quotes where value.price > 0 {
                anchors[key] = value
            }
            lastLiveSource = "本地缓存"
            emit(anchors, source: lastLiveSource)
        }
    }

    // MARK: - Polling

    private func refresh() {
        guard !isRefreshing, let request = requestProvider?() else { return }
        isRefreshing = true
        let group = DispatchGroup()

        group.enter()
        fetchBitget(request) { group.leave() }

        group.enter()
        fetchSina(request) { group.leave() }

        group.enter()
        fetchYahooNext(request) { group.leave() }

        group.enter()
        fetchDexNext { group.leave() }

        group.notify(queue: .main) { [weak self] in
            self?.isRefreshing = false
        }
        refreshTick += 1
        if refreshTick % 8 == 0 {
            refreshSparklines()
        }
        if refreshTick % 4 == 0 {
            refreshTileSparklines()
        }
    }

    // MARK: - Real intraday sparkline refresh (every ~64s, small rotating batches)

    /// Keeps the four home-tile sparklines (BTC / NVDA / ANT / XAU) aligned with the live market:
    /// refreshed every ~32s and once right after launch, using real 4h 1m candles / 1d 5m closes.
    private func refreshTileSparklines() {
        var result: [String: [Double]] = [:]
        let lock = NSLock()
        let group = DispatchGroup()

        group.enter()
        getJSON("https://api.bitget.com/api/v2/spot/market/candles?symbol=BTCUSDT&granularity=1min&limit=240") { [weak self] json in
            defer { group.leave() }
            guard let self, let obj = json as? [String: Any], let rows = obj["data"] as? [[Any]] else { return }
            let closes: [Double] = rows.compactMap { row in row.count > 4 ? self.toDouble(row[4]) : nil }
            if closes.count > 2 {
                lock.lock()
                result["BTC"] = Self.downsample(closes, to: 120)
                lock.unlock()
            }
        }

        let tokenTiles: [(String, String)] = [("NVDA", "RNVDAUSDT"), ("ANT", "RANTUSDT")]
        for (key, sym) in tokenTiles {
            group.enter()
            getJSON("https://api.bitget.com/api/v2/spot/market/candles?symbol=\(sym)&granularity=1min&limit=240") { [weak self] json in
                defer { group.leave() }
                guard let self, let obj = json as? [String: Any], let rows = obj["data"] as? [[Any]] else { return }
                let closes: [Double] = rows.compactMap { row in row.count > 4 ? self.toDouble(row[4]) : nil }
                if closes.count > 2 {
                    lock.lock()
                    result[key] = Self.downsample(closes, to: 120)
                    lock.unlock()
                }
            }
        }

        group.enter()
        getJSON("https://api.bitget.com/api/v2/mix/market/candles?symbol=XAUUSDT&productType=USDT-FUTURES&granularity=1m&limit=240") { [weak self] json in
            defer { group.leave() }
            guard let self, let obj = json as? [String: Any], let rows = obj["data"] as? [[Any]] else { return }
            let closes: [Double] = rows.compactMap { row in row.count > 4 ? self.toDouble(row[4]) : nil }
            if closes.count > 2 {
                lock.lock()
                result["XAU"] = Self.downsample(closes, to: 120)
                lock.unlock()
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self, !result.isEmpty else { return }
            self.onSparklines?(result)
        }
    }

    private static func downsample(_ values: [Double], to n: Int) -> [Double] {
        guard values.count > n, n > 1 else { return values }
        let step = Double(values.count - 1) / Double(n - 1)
        return (0..<n).map { values[min(Int(Double($0) * step), values.count - 1)] }
    }

    private func refreshSparklines() {
        let cryptoSparkKeys = ["BTC", "ETH", "XRP", "SOL", "DOGE", "NEAR", "USDGO", "HOME", "ICP", "ZEC"]
        var result: [String: [Double]] = [:]
        let lock = NSLock()
        let group = DispatchGroup()

        let baseCursor = sparkKeysCursor
        for offset in 0..<3 {
            let key = cryptoSparkKeys[(baseCursor + offset) % cryptoSparkKeys.count]
            group.enter()
            getJSON("https://api.bitget.com/api/v2/spot/market/candles?symbol=\(key)USDT&granularity=1min&limit=240") { [weak self] json in
                defer { group.leave() }
                guard let self, let obj = json as? [String: Any], let rows = obj["data"] as? [[Any]] else { return }
                let closes: [Double] = rows.compactMap { row in
                    row.count > 4 ? self.toDouble(row[4]) : nil
                }
                if closes.count > 2 {
                    lock.lock()
                    result[key] = Self.downsample(closes, to: 120)
                    lock.unlock()
                }
            }
        }
        sparkKeysCursor = (baseCursor + 3) % cryptoSparkKeys.count

        // Rotate one Yahoo series every other sparkline refresh.
        if refreshTick % 16 == 0 {
            let yahooKeys = ["TSLA", "QQQ", "MU", "AAPL", "XAG", "NDX", "SPX", "DJI", "HSI", "DAX", "FTSE", "N225"]
            let key = yahooKeys[yahooSparkCursor % yahooKeys.count]
            yahooSparkCursor += 1
            var ysym: String?
            if let s = Self.yahooSymbols[key] {
                ysym = s
            } else if key == "XAU" {
                ysym = "GC=F"
            } else if key == "XAG" {
                ysym = "SI=F"
            } else if ["NDX", "SPX", "DJI", "HSI"].contains(key) {
                let map = ["NDX": "^NDX", "SPX": "^GSPC", "DJI": "^DJI", "HSI": "^HSI"]
                ysym = map[key]
            } else if key == "ANT" {
                ysym = "ANT"
            } else {
                ysym = key
            }
            if let ysym {
                let encoded = ysym.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")) ?? ysym
                group.enter()
                getJSON("https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=5m&range=1d") { [weak self] json in
                    defer { group.leave() }
                    guard let self,
                          let obj = json as? [String: Any],
                          let chart = obj["chart"] as? [String: Any],
                          let results = chart["result"] as? [[String: Any]],
                          let indicators = results.first?["indicators"] as? [String: Any],
                          let quotes = indicators["quote"] as? [[String: Any]],
                          let rawCloses = quotes.first?["close"] as? [Any] else { return }
                    let closes: [Double] = rawCloses.compactMap { self.toDouble($0) }
                    if closes.count > 2 {
                        lock.lock()
                        result[key] = Self.downsample(closes, to: 120)
                        lock.unlock()
                    }
                }
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self, !result.isEmpty else { return }
            self.onSparklines?(result)
        }
    }

    private func emit(_ quotes: [String: QuoteValue], source: String) {
        DispatchQueue.main.async { [weak self] in
            self?.onQuotes?(quotes, source)
        }
    }

    private func ingest(_ quotes: [String: QuoteValue], source: String) {
        guard !quotes.isEmpty else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            for (key, value) in quotes where value.price > 0 {
                self.anchors[key] = value
                self.deviations[key] = 0
            }
            self.hasLive = true
            self.lastLiveSource = source
            self.onQuotes?(quotes, source)
            self.saveCacheIfNeeded()
        }
    }

    private func saveCacheIfNeeded() {
        let now = Date().timeIntervalSince1970
        guard now - lastCacheSave >= 10 else { return }
        lastCacheSave = now
        let snapshot = MarketSnapshot(
            generatedAt: ISO8601DateFormatter().string(from: Date()),
            generatedAtEpoch: Int(now),
            source: "live-cache",
            quotes: anchors,
            btc1mCloses: nil
        )
        if let raw = try? JSONEncoder().encode(snapshot) {
            try? raw.write(to: cacheURL, options: .atomic)
        }
    }

    // MARK: - Simulated ticks between polls / offline

    private func simulateTick() {
        guard !anchors.isEmpty else { return }
        let source = hasLive ? "实时行情" : lastLiveSource
        var out: [String: QuoteValue] = [:]
        for (key, value) in anchors {
            var dev = deviations[key] ?? 0
            let vol = max(0.00005, min(0.0015, abs(value.change) / 100.0 * 0.05 + 0.00012))
            let noise = Double.random(in: -1...1) * vol
            dev = dev + noise - dev * 0.08
            let band = max(0.0003, min(0.0025, abs(value.change) / 100.0 * 0.25 + 0.0004))
            dev = max(-band, min(band, dev))
            deviations[key] = dev
            out[key] = QuoteValue(price: value.price * (1 + dev), change: value.change + dev * 100)
        }
        onQuotes?(out, source)
    }

    // MARK: - HTTP helpers

    private func getJSON(_ urlString: String, headers: [String: String] = [:], completion: @escaping (Any?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        session.dataTask(with: request) { data, _, _ in
            var json: Any?
            if let data, let parsed = try? JSONSerialization.jsonObject(with: data) {
                json = parsed
            }
            completion(json)
        }.resume()
    }

    private func getData(_ urlString: String, headers: [String: String] = [:], completion: @escaping (Data?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        session.dataTask(with: request) { data, _, _ in
            completion(data)
        }.resume()
    }

    private func toDouble(_ any: Any?) -> Double? {
        if let d = any as? Double { return d }
        if let i = any as? Int { return Double(i) }
        if let s = any as? String { return Double(s) }
        return nil
    }

    // MARK: - Bitget (crypto spot + USDT-M futures)

    private func fetchBitget(_ request: MarketDataRequest, completion: @escaping () -> Void) {
        var result: [String: QuoteValue] = [:]
        let lock = NSLock()
        let inner = DispatchGroup()

        // Single-symbol endpoints keep mobile data usage tiny (~0.5 KB each instead of ~1.1 MB all-tickers).
        let add: (String, QuoteValue) -> Void = { key, quote in
            lock.lock()
            result[key] = quote
            lock.unlock()
        }

        func fetchTickers(urlString: String, keyForSymbol: @escaping (String) -> String) {
            inner.enter()
            getJSON(urlString) { [weak self] json in
                defer { inner.leave() }
                guard let self, let obj = json as? [String: Any] else { return }
                var rows: [[String: Any]] = []
                if let arr = obj["data"] as? [[String: Any]] {
                    rows = arr
                } else if let one = obj["data"] as? [String: Any] {
                    rows = [one]
                }
                for row in rows {
                    guard let symbol = row["symbol"] as? String,
                          let price = self.toDouble(row["lastPr"]), price > 0 else { continue }
                    let change = (self.toDouble(row["change24h"]) ?? 0) * 100
                    let key = keyForSymbol(symbol)
                    if !key.isEmpty {
                        add(key, QuoteValue(price: price, change: change))
                    }
                }
            }
        }

        // Spot tickers
        var spotKeyMap: [String: String] = [:]
        var spotSymbols: [String] = []
        for key in Self.cryptoKeys {
            let sym = key + "USDT"
            if spotKeyMap[sym] == nil {
                spotKeyMap[sym] = key
                spotSymbols.append(sym)
            }
        }
        if spotKeyMap["USDCUSDT"] == nil {
            spotKeyMap["USDCUSDT"] = "USDC"
            spotSymbols.append("USDCUSDT")
        }
        for (key, sym) in Self.rStockSymbols where spotKeyMap[sym] == nil {
            spotKeyMap[sym] = key
            spotSymbols.append(sym)
        }
        let spotPair = request.spotKey.uppercased()
        if !spotPair.isEmpty, spotKeyMap[spotPair] == nil {
            spotKeyMap[spotPair] = "SPOT"
            spotSymbols.append(spotPair)
        }
        for sym in spotSymbols {
            fetchTickers(urlString: "https://api.bitget.com/api/v2/spot/market/tickers?symbol=\(sym)") { symbol in
                spotKeyMap[symbol] ?? ""
            }
        }
        add("USDT", QuoteValue(price: 1.0, change: 0.0))

        // USDT-M single tickers (VVV is only available as a perpetual; plus the contract pair)
        var futKeyMap: [String: String] = [:]
        var futSymbols: [String] = []
        for key in Self.cryptoPerpOnlyKeys {
            let sym = key + "USDT"
            if futKeyMap[sym] == nil {
                futKeyMap[sym] = key
                futSymbols.append(sym)
            }
        }
        if futKeyMap["XAUUSDT"] == nil {
            futKeyMap["XAUUSDT"] = "XAU"
            futSymbols.append("XAUUSDT")
        }
        let contractPair = request.contractSymbol.uppercased()
        if !contractPair.isEmpty, futKeyMap[contractPair] == nil {
            futKeyMap[contractPair] = "CONTRACT"
            futSymbols.append(contractPair)
        }
        for sym in futSymbols {
            fetchTickers(urlString: "https://api.bitget.com/api/v2/mix/market/ticker?symbol=\(sym)&productType=USDT-FUTURES") { symbol in
                futKeyMap[symbol] ?? ""
            }
        }

        inner.notify(queue: .main) { [weak self] in
            self?.ingest(result, source: "实时行情 (Bitget)")
            completion()
        }
    }

    // MARK: - Sina (US stocks/ETFs, indices, HSI, FX, gold futures)

    private func fetchSina(_ request: MarketDataRequest, completion: @escaping () -> Void) {
        var codeToKey: [String: String] = [:]
        var list: [String] = []
        var wantsGold = false

        for symbol in request.symbols {
            let kind = request.kindBySymbol[symbol] ?? ""
            switch kind {
            case "stock", "etf":
                if Self.rStockSymbols[symbol] != nil { continue }
                let code = "gb_" + symbol.lowercased()
                codeToKey[code] = symbol
                list.append(code)
            case "fx":
                let code = "fx_s" + symbol.lowercased()
                codeToKey[code] = symbol
                list.append(code)
            case "index":
                if let code = Self.sinaIndexCodes[symbol] {
                    codeToKey[code] = symbol
                    list.append(code)
                }
            case "metal", "related":
                if symbol.hasPrefix("XAU") || symbol == "XAU" {
                    wantsGold = true
                }
            default:
                break
            }
        }
        if wantsGold {
            list.append("hf_GC")
        }
        guard !list.isEmpty else {
            completion()
            return
        }

        let urlString = "https://hq.sinajs.cn/list=" + list.joined(separator: ",")
        getData(urlString, headers: ["Referer": "https://finance.sina.com.cn/"]) { [weak self] data in
            guard let self else {
                completion()
                return
            }
            guard let data else {
                completion()
                return
            }
            let gb = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
            let text = String(data: data, encoding: gb) ?? ""
            var result: [String: QuoteValue] = [:]
            for piece in text.split(separator: ";") {
                let line = piece.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let nameRange = line.range(of: "hq_str_"),
                      let eqRange = line.range(of: "=") else { continue }
                let name = String(line[nameRange.upperBound..<eqRange.lowerBound])
                let payload = line[eqRange.upperBound...].trimmingCharacters(in: CharacterSet(charactersIn: "\" "))
                let fields = payload.components(separatedBy: ",")
                if name == "hf_GC" {
                    guard fields.count > 7, let last = self.toDouble(fields[0]), let prev = self.toDouble(fields[7]), prev != 0 else { continue }
                    let change = (last - prev) / prev * 100
                    for key in Self.metalKeys {
                        result[key] = QuoteValue(price: last, change: change)
                    }
                } else if name == "rt_hkHSI" {
                    guard fields.count > 8, let price = self.toDouble(fields[6]), price > 0 else { continue }
                    let change = self.toDouble(fields[8]) ?? 0
                    result["HSI"] = QuoteValue(price: price, change: change)
                } else if name.hasPrefix("gb_") {
                    guard let key = codeToKey[name], fields.count > 2,
                          let price = self.toDouble(fields[1]), price > 0 else { continue }
                    let change = self.toDouble(fields[2]) ?? 0
                    result[key] = QuoteValue(price: price, change: change)
                } else if name.hasPrefix("fx_s") {
                    guard let key = codeToKey[name], fields.count > 10,
                          let price = self.toDouble(fields[8]), price > 0 else { continue }
                    var change = self.toDouble(fields[10]) ?? 0
                    if let prev = self.toDouble(fields[3]), prev != 0 {
                        change = (price - prev) / prev * 100
                    }
                    result[key] = QuoteValue(price: price, change: change)
                }
            }
            self.ingest(result, source: "实时行情 (新浪财经)")
            completion()
        }
    }

    // MARK: - Yahoo (DAX / FTSE / N225), rotating one symbol per tick

    private func fetchYahooNext(_ request: MarketDataRequest, completion: @escaping () -> Void) {
        let candidates = ["DAX", "FTSE", "N225"].filter { request.kindBySymbol[$0] == "index" }
        guard !candidates.isEmpty else {
            completion()
            return
        }
        let key = candidates[yahooCursor % candidates.count]
        yahooCursor += 1
        guard let yahooSymbol = Self.yahooSymbols[key] else {
            completion()
            return
        }
        let encoded = yahooSymbol.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")) ?? yahooSymbol

        let parse: (Any?) -> QuoteValue? = { json in
            guard let obj = json as? [String: Any],
                  let chart = obj["chart"] as? [String: Any],
                  let results = chart["result"] as? [[String: Any]],
                  let meta = results.first?["meta"] as? [String: Any],
                  let price = self.toDouble(meta["regularMarketPrice"]), price > 0 else { return nil }
            if let change = self.toDouble(meta["regularMarketChangePercent"]) {
                return QuoteValue(price: price, change: change)
            }
            let prev = self.toDouble(meta["previousClose"]) ?? self.toDouble(meta["chartPreviousClose"])
            if let prev, prev > 0 {
                return QuoteValue(price: price, change: (price - prev) / prev * 100)
            }
            return QuoteValue(price: price, change: 0)
        }

        getJSON("https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=5m&range=1d") { [weak self] json in
            guard let self else {
                completion()
                return
            }
            if let quote = parse(json) {
                self.ingest([key: quote], source: "实时行情 (Yahoo Finance)")
                completion()
                return
            }
            self.getJSON("https://query2.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=5m&range=1d") { json2 in
                if let quote = parse(json2) {
                    self.ingest([key: quote], source: "实时行情 (Yahoo Finance)")
                }
                completion()
            }
        }
    }

    // MARK: - DexScreener (onchain tokens), rotating one token per tick

    private func fetchDexNext(completion: @escaping () -> Void) {
        let item = Self.dexMints[dexCursor % Self.dexMints.count]
        dexCursor += 1
        getJSON("https://api.dexscreener.com/latest/dex/tokens/\(item.mint)") { [weak self] json in
            defer { completion() }
            guard let self else { return }
            guard let obj = json as? [String: Any],
                  let pairs = obj["pairs"] as? [[String: Any]], !pairs.isEmpty else { return }
            var best: [String: Any]?
            var bestLiquidity = -1.0
            for pair in pairs {
                guard let price = self.toDouble(pair["priceUsd"]), price > 0 else { continue }
                _ = price
                let liquidity = self.toDouble((pair["liquidity"] as? [String: Any])?["usd"]) ?? 0
                if liquidity > bestLiquidity {
                    bestLiquidity = liquidity
                    best = pair
                }
            }
            guard let best, let price = self.toDouble(best["priceUsd"]), price > 0 else { return }
            let change = self.toDouble((best["priceChange"] as? [String: Any])?["h24"]) ?? 0
            self.ingest([item.key: QuoteValue(price: price, change: change)], source: "实时行情 (DexScreener)")
        }
    }
}
