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
/// Primary sources: Bitget REST (crypto spot + USDT-M futures, tokenized US stocks, gold perp),
/// Sina hq (remaining US stocks/indices/HSI/FX), Yahoo Finance chart (DAX/FTSE/N225), DexScreener (onchain tokens).
/// Offline: bundled real snapshot (`market-snapshot.json`) + versioned on-device cache + bounded simulated ticks
/// anchored to the last real prices when offline; live mode emits source values verbatim without jitter.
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

    private enum BitgetMarketKind {
        case spot
        case mixPerp
    }

    private struct TileMarketSpec {
        let key: String
        let kind: BitgetMarketKind
        let symbol: String
        let granularity: String
    }

    /// Official home-tile markets (verified against 16:25 & 17:53 real-device screenshots):
    /// rolling 24h change24h×100 and 24 hourly candle closes from the exact same instrument.
    private static let homeTileSpecs: [TileMarketSpec] = [
        TileMarketSpec(key: "BTC",  kind: .mixPerp, symbol: "BTCUSDT",   granularity: "1H"),
        TileMarketSpec(key: "NVDA", kind: .spot,    symbol: "RNVDAUSDT", granularity: "1h"),
        TileMarketSpec(key: "ANT",  kind: .mixPerp, symbol: "ANTUSDT",   granularity: "1H"),
        TileMarketSpec(key: "XAU",  kind: .mixPerp, symbol: "XAUUSDT",   granularity: "1H"),
    ]

    private static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1"
    private static let desktopUserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0 Safari/537.36"
    private static let cryptoKeys: [String] = ["XRP", "SOL", "USDGO", "NEAR", "DOGE", "ETH", "SKYAI", "HOME", "ICP", "ZEC"]
    private static let cryptoPerpOnlyKeys: [String] = ["VVV"]
    private static let yahooSymbols: [String: String] = ["DAX": "^GDAXI", "FTSE": "^FTSE", "N225": "^N225"]
    private static let sinaIndexCodes: [String: String] = ["NDX": "gb_$ndx", "SPX": "gb_$inx", "DJI": "gb_$dji", "HSI": "rt_hkHSI"]
    /// Official Bitget stock tiles use Bitget's tokenized-stock spot pairs (ANT uses mix ANTUSDT).
    private static let rStockSymbols: [String: String] = [
        "NVDA": "RNVDAUSDT", "TSLA": "RTSLAUSDT",
        "QQQ": "RQQQUSDT", "SPY": "RSPYUSDT", "AAPL": "RAAPLUSDT"
    ]
    /// Keys owned by Bitget — skipped by fetchSina() so Sina cannot overwrite them.
    private static let bitgetOwnedKeys: Set<String> = [
        "BTC", "NVDA", "ANT", "XAU", "XAUT", "XAUUSDT", "XAUUSD",
        "TSLA", "QQQ", "SPY", "AAPL",
        "XRP", "SOL", "USDGO", "NEAR", "DOGE", "ETH", "SKYAI", "HOME", "ICP", "ZEC",
        "VVV", "USDT", "USDC"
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

    /// Manual pull-to-refresh entry point (refreshes quotes and home-tile 24h sparklines together).
    func refreshNow() {
        refresh()
        refreshTileSparklines()
    }

    private func loadInitialSnapshot() {
        guard anchors.isEmpty else { return }
        var snapshotEpoch = 0
        if let url = Bundle.main.url(forResource: "market-snapshot", withExtension: "json"),
           let raw = try? Data(contentsOf: url),
           let snapshot = try? JSONDecoder().decode(MarketSnapshot.self, from: raw) {
            snapshotEpoch = snapshot.generatedAtEpoch ?? 0
            anchors = snapshot.quotes
            lastLiveSource = "历史快照 \(snapshot.generatedAt.prefix(16))"
            emit(snapshot.quotes, source: lastLiveSource)
        }
        if let raw = try? Data(contentsOf: cacheURL),
           let cache = try? JSONDecoder().decode(MarketSnapshot.self, from: raw),
           cache.source == "live-cache-v2",
           (cache.generatedAtEpoch ?? 0) > snapshotEpoch,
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

    // MARK: - Real 24h hourly sparkline refresh

    /// Parses Bitget candle rows, validates code == "00000", sorts ascending by timestamp, returns closes.
    private func parseCandleCloses(_ json: Any?) -> [Double] {
        guard let obj = json as? [String: Any],
              obj["code"] as? String == "00000",
              let rows = obj["data"] as? [[Any]] else { return [] }
        let dated: [(ts: Double, close: Double)] = rows.compactMap { row in
            guard row.count > 4,
                  let ts = toDouble(row[0]),
                  let close = toDouble(row[4]),
                  close > 0 else { return nil }
            return (ts: ts, close: close)
        }
        return dated.sorted { $0.ts < $1.ts }.map { $0.close }
    }

    /// Keeps the four home-tile sparklines (BTC / NVDA / ANT / XAU) aligned with the official Bitget app:
    /// rolling 24h hourly closes (24 points, no downsampling), fetched from the exact same market as quotes.
    private func refreshTileSparklines() {
        var result: [String: [Double]] = [:]
        let lock = NSLock()
        let group = DispatchGroup()

        for spec in Self.homeTileSpecs {
            let url: String
            switch spec.kind {
            case .spot:
                url = "https://api.bitget.com/api/v2/spot/market/candles?symbol=\(spec.symbol)&granularity=\(spec.granularity)&limit=24"
            case .mixPerp:
                url = "https://api.bitget.com/api/v2/mix/market/candles?symbol=\(spec.symbol)&productType=USDT-FUTURES&granularity=\(spec.granularity)&limit=24"
            }
            group.enter()
            getJSON(url) { [weak self] json in
                defer { group.leave() }
                guard let self else { return }
                let closes = self.parseCandleCloses(json)
                if closes.count > 2 {
                    lock.lock()
                    result[spec.key] = closes
                    lock.unlock()
                }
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
        // Excludes BTC (owned by refreshTileSparklines() on mix BTCUSDT 1H×24).
        let cryptoSparkKeys = ["ETH", "XRP", "SOL", "DOGE", "NEAR", "USDGO", "HOME", "ICP", "ZEC"]
        var result: [String: [Double]] = [:]
        let lock = NSLock()
        let group = DispatchGroup()

        let baseCursor = sparkKeysCursor
        for offset in 0..<3 {
            let key = cryptoSparkKeys[(baseCursor + offset) % cryptoSparkKeys.count]
            group.enter()
            getJSON("https://api.bitget.com/api/v2/spot/market/candles?symbol=\(key)USDT&granularity=1h&limit=24") { [weak self] json in
                defer { group.leave() }
                guard let self else { return }
                let closes = self.parseCandleCloses(json)
                if closes.count > 2 {
                    lock.lock()
                    result[key] = closes
                    lock.unlock()
                }
            }
        }
        sparkKeysCursor = (baseCursor + 3) % cryptoSparkKeys.count

        // Rotate one Yahoo series every other sparkline refresh (non-home-tile symbols only).
        if refreshTick % 16 == 0 {
            let yahooKeys = ["TSLA", "QQQ", "MU", "AAPL", "XAG", "NDX", "SPX", "DJI", "HSI", "DAX", "FTSE", "N225"]
            let key = yahooKeys[yahooSparkCursor % yahooKeys.count]
            yahooSparkCursor += 1
            var ysym: String?
            if let s = Self.yahooSymbols[key] {
                ysym = s
            } else if key == "XAG" {
                ysym = "SI=F"
            } else if ["NDX", "SPX", "DJI", "HSI"].contains(key) {
                let map = ["NDX": "^NDX", "SPX": "^GSPC", "DJI": "^DJI", "HSI": "^HSI"]
                ysym = map[key]
            } else {
                ysym = key
            }
            if let ysym {
                let encoded = ysym.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")) ?? ysym
                group.enter()
                getJSON("https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=5m&range=1d", headers: ["User-Agent": Self.desktopUserAgent]) { [weak self] json in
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
            source: "live-cache-v2",
            quotes: anchors,
            btc1mCloses: nil
        )
        if let raw = try? JSONEncoder().encode(snapshot) {
            try? raw.write(to: cacheURL, options: .atomic)
        }
    }

    // MARK: - Simulated ticks (offline only)

    private func simulateTick() {
        guard !anchors.isEmpty else { return }
        if hasLive {
            // Keep live source values verbatim so price, %, and colour stay aligned with official.
            return
        }
        let source = lastLiveSource
        var out: [String: QuoteValue] = [:]
        for (key, value) in anchors {
            var dev = deviations[key] ?? 0
            let vol = max(0.00005, min(0.0015, abs(value.change) / 100.0 * 0.05 + 0.00012))
            let noise = Double.random(in: -1...1) * vol
            dev = dev + noise - dev * 0.08
            let band = max(0.0003, min(0.0025, abs(value.change) / 100.0 * 0.25 + 0.0004))
            dev = max(-band, min(band, dev))
            deviations[key] = dev
            let newPrice = value.price * (1 + dev)
            let denom = 1.0 + value.change / 100.0
            let newChange: Double
            if denom > 0.0001 {
                let prevClose = value.price / denom
                newChange = (newPrice / prevClose - 1.0) * 100.0
            } else {
                newChange = value.change
            }
            out[key] = QuoteValue(price: newPrice, change: newChange)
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
        session.dataTask(with: request) { data, response, _ in
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let data,
                  let parsed = try? JSONSerialization.jsonObject(with: data) else {
                completion(nil)
                return
            }
            completion(parsed)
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

    // MARK: - Bitget (priority home tiles + secondary spot/perp pairs)

    private func fetchBitget(_ request: MarketDataRequest, completion: @escaping () -> Void) {
        let spotPair = request.spotKey.uppercased()
        let contractPair = request.contractSymbol.uppercased()

        func appendKey(_ map: inout [String: [String]], symbol: String, key: String) {
            var list = map[symbol] ?? []
            if !list.contains(key) {
                list.append(key)
                map[symbol] = list
            }
        }

        func runBatch(
            spotKeyMap: [String: [String]],
            futKeyMap: [String: [String]],
            includeUSDT: Bool,
            onDone: @escaping ([String: QuoteValue]) -> Void
        ) {
            var result: [String: QuoteValue] = [:]
            let lock = NSLock()
            let inner = DispatchGroup()

            let add: (String, QuoteValue) -> Void = { key, quote in
                lock.lock()
                result[key] = quote
                lock.unlock()
            }

            func fetchTickers(urlString: String, keyMap: [String: [String]]) {
                inner.enter()
                getJSON(urlString) { [weak self] json in
                    defer { inner.leave() }
                    guard let self,
                          let obj = json as? [String: Any],
                          obj["code"] as? String == "00000" else { return }
                    var rows: [[String: Any]] = []
                    if let arr = obj["data"] as? [[String: Any]] {
                        rows = arr
                    } else if let one = obj["data"] as? [String: Any] {
                        rows = [one]
                    }
                    for row in rows {
                        guard let symbol = (row["symbol"] as? String)?.uppercased(),
                              let keys = keyMap[symbol],
                              let price = self.toDouble(row["lastPr"]), price > 0 else { continue }
                        let change = (self.toDouble(row["change24h"]) ?? 0) * 100
                        let quote = QuoteValue(price: price, change: change)
                        for key in keys {
                            add(key, quote)
                        }
                    }
                }
            }

            for sym in spotKeyMap.keys {
                fetchTickers(
                    urlString: "https://api.bitget.com/api/v2/spot/market/tickers?symbol=\(sym)",
                    keyMap: spotKeyMap
                )
            }
            for sym in futKeyMap.keys {
                fetchTickers(
                    urlString: "https://api.bitget.com/api/v2/mix/market/ticker?symbol=\(sym)&productType=USDT-FUTURES",
                    keyMap: futKeyMap
                )
            }
            if includeUSDT {
                add("USDT", QuoteValue(price: 1.0, change: 0.0))
            }

            inner.notify(queue: .main) {
                onDone(result)
            }
        }

        // Priority batch: exact 4 home-tile markets (ingested immediately without waiting on secondary pairs).
        var prioritySpot: [String: [String]] = ["RNVDAUSDT": ["NVDA"]]
        var priorityFut: [String: [String]] = [
            "BTCUSDT": ["BTC"],
            "ANTUSDT": ["ANT"],
            "XAUUSDT": ["XAU", "XAUUSDT", "XAUUSD"]
        ]
        if spotPair == "RNVDAUSDT" {
            appendKey(&prioritySpot, symbol: spotPair, key: "SPOT")
        }
        if !contractPair.isEmpty, priorityFut[contractPair] != nil {
            appendKey(&priorityFut, symbol: contractPair, key: "CONTRACT")
        }

        // Secondary batch: remaining crypto, USDC, XAUT, tokenized stocks, VVV, SPOT, extra CONTRACT.
        var secondarySpot: [String: [String]] = [:]
        for key in Self.cryptoKeys {
            appendKey(&secondarySpot, symbol: key + "USDT", key: key)
        }
        appendKey(&secondarySpot, symbol: "USDCUSDT", key: "USDC")
        appendKey(&secondarySpot, symbol: "XAUTUSDT", key: "XAUT")
        for (key, sym) in Self.rStockSymbols where key != "NVDA" {
            appendKey(&secondarySpot, symbol: sym, key: key)
        }
        if !spotPair.isEmpty, prioritySpot[spotPair] == nil {
            appendKey(&secondarySpot, symbol: spotPair, key: "SPOT")
        }

        var secondaryFut: [String: [String]] = [:]
        for key in Self.cryptoPerpOnlyKeys {
            appendKey(&secondaryFut, symbol: key + "USDT", key: key)
        }
        if !contractPair.isEmpty, priorityFut[contractPair] == nil {
            appendKey(&secondaryFut, symbol: contractPair, key: "CONTRACT")
        }

        // Run priority first, then secondary after priority lands to avoid burst rate limits.
        runBatch(spotKeyMap: prioritySpot, futKeyMap: priorityFut, includeUSDT: false) { [weak self] batch in
            guard let self else {
                completion()
                return
            }
            self.ingest(batch, source: "实时行情 (Bitget)")
            runBatch(spotKeyMap: secondarySpot, futKeyMap: secondaryFut, includeUSDT: true) { [weak self] secondaryBatch in
                self?.ingest(secondaryBatch, source: "实时行情 (Bitget)")
                completion()
            }
        }
    }

    // MARK: - Sina (remaining US stocks/ETFs, indices, HSI, FX)

    private func fetchSina(_ request: MarketDataRequest, completion: @escaping () -> Void) {
        var codeToKey: [String: String] = [:]
        var list: [String] = []

        for symbol in request.symbols {
            if Self.bitgetOwnedKeys.contains(symbol) { continue }
            let kind = request.kindBySymbol[symbol] ?? ""
            switch kind {
            case "stock", "etf":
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
            default:
                break
            }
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
                if name == "rt_hkHSI" {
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

        getJSON("https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=5m&range=1d", headers: ["User-Agent": Self.desktopUserAgent]) { [weak self] json in
            guard let self else {
                completion()
                return
            }
            if let quote = parse(json) {
                self.ingest([key: quote], source: "实时行情 (Yahoo Finance)")
                completion()
                return
            }
            self.getJSON("https://query2.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=5m&range=1d", headers: ["User-Agent": Self.desktopUserAgent]) { json2 in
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
