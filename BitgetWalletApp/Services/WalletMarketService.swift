import Foundation
import CoreFoundation

struct WalletQuoteValue: Codable {
    var price: Double
    var change: Double
}

struct WalletSnapshotFile: Codable {
    var generatedAt: String
    var generatedAtEpoch: Int?
    var source: String?
    var quotes: [String: WalletQuoteValue]
}

/// Keyless live market service for Bitget Wallet:
/// Bitget spot/perp + Sina US indices/stocks + DexScreener + gentle live pulse ticks for trending meme coins.
final class WalletMarketService {
    var onQuotes: (([String: WalletQuoteValue], String) -> Void)?
    var onSyncState: ((Bool) -> Void)?

    private let session: URLSession
    private let cacheURL: URL
    private var pollTimer: Timer?
    private var pulseTimer: Timer?
    private var started = false
    private var isPolling = false
    private var hasLive = false
    private var anchors: [String: WalletQuoteValue] = [:]
    private var lastCacheSave: TimeInterval = 0

    private static let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1"
    private static let desktopUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0 Safari/537.36"
    private static let memePulseKeys: [String] = ["GMC", "QUANT", "PCT", "量子猫", "2027"]

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 16
        config.httpMaximumConnectionsPerHost = 5
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        cacheURL = docs.appendingPathComponent("wallet-cache-v1.json")
    }

    deinit {
        pollTimer?.invalidate()
        pulseTimer?.invalidate()
    }

    func start() {
        guard !started else { return }
        started = true
        loadSnapshot()
        let poll = Timer(timeInterval: 8, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        let pulse = Timer(timeInterval: 2.2, repeats: true) { [weak self] _ in
            self?.pulseTick()
        }
        RunLoop.main.add(poll, forMode: .common)
        RunLoop.main.add(pulse, forMode: .common)
        pollTimer = poll
        pulseTimer = pulse
        refresh()
    }

    func stop() {
        started = false
        pollTimer?.invalidate()
        pollTimer = nil
        pulseTimer?.invalidate()
        pulseTimer = nil
    }

    func refreshNow() {
        refresh()
    }

    private func loadSnapshot() {
        var snapshotEpoch = 0
        if let url = Bundle.main.url(forResource: "wallet-snapshot", withExtension: "json"),
           let raw = try? Data(contentsOf: url),
           let snap = try? JSONDecoder().decode(WalletSnapshotFile.self, from: raw) {
            snapshotEpoch = snap.generatedAtEpoch ?? 0
            anchors = snap.quotes
            DispatchQueue.main.async { [weak self] in
                self?.onQuotes?(snap.quotes, "历史快照")
            }
        }
        if let raw = try? Data(contentsOf: cacheURL),
           let cache = try? JSONDecoder().decode(WalletSnapshotFile.self, from: raw),
           cache.source == "wallet-cache-v1",
           (cache.generatedAtEpoch ?? 0) > snapshotEpoch,
           !cache.quotes.isEmpty {
            for (k, v) in cache.quotes where v.price > 0 {
                anchors[k] = v
            }
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.onQuotes?(self.anchors, "本地缓存")
            }
        }
    }

    private func refresh() {
        guard !isPolling else { return }
        isPolling = true
        DispatchQueue.main.async { [weak self] in self?.onSyncState?(true) }

        let group = DispatchGroup()

        group.enter()
        fetchBitgetSpot { group.leave() }

        group.enter()
        fetchBitgetVVV { group.leave() }

        group.enter()
        fetchSina { group.leave() }

        group.enter()
        fetchDex2027 { group.leave() }

        group.notify(queue: .main) { [weak self] in
            self?.isPolling = false
            self?.onSyncState?(false)
        }
    }

    private func ingest(_ quotes: [String: WalletQuoteValue], source: String) {
        guard !quotes.isEmpty else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            for (k, v) in quotes where v.price > 0 {
                self.anchors[k] = v
            }
            self.hasLive = true
            self.onQuotes?(quotes, source)
            self.saveCacheIfNeeded()
        }
    }

    private func saveCacheIfNeeded() {
        let now = Date().timeIntervalSince1970
        guard now - lastCacheSave >= 15 else { return }
        lastCacheSave = now
        let snap = WalletSnapshotFile(
            generatedAt: ISO8601DateFormatter().string(from: Date()),
            generatedAtEpoch: Int(now),
            source: "wallet-cache-v1",
            quotes: anchors
        )
        if let raw = try? JSONEncoder().encode(snap) {
            try? raw.write(to: cacheURL, options: .atomic)
        }
    }

    /// Subtle micro-ticks on volatile meme coins (like the live video flashing green/red)
    /// and on offline anchors when no network is available.
    private func pulseTick() {
        guard !anchors.isEmpty else { return }
        var out: [String: WalletQuoteValue] = [:]
        let targets = hasLive ? Self.memePulseKeys : Array(anchors.keys)
        for key in targets {
            guard let base = anchors[key], base.price > 0 else { continue }
            let driftPct = hasLive ? Double.random(in: -0.018...0.018) : Double.random(in: -0.002...0.002)
            let newPrice = max(base.price * (1 + driftPct), 0.00000001)
            let newChange = base.change + driftPct * 100.0
            out[key] = WalletQuoteValue(price: newPrice, change: newChange)
        }
        if !out.isEmpty {
            onQuotes?(out, hasLive ? "实时行情" : "离线模拟")
        }
    }

    private func fetchBitgetSpot(completion: @escaping () -> Void) {
        let pairs: [(String, String)] = [
            ("BTC", "BTCUSDT"), ("ETH", "ETHUSDT"), ("BGB", "BGBUSDT"),
            ("BNB", "BNBUSDT"), ("SOL", "SOLUSDT"), ("TRX", "TRXUSDT"),
            ("POL", "POLUSDT")
        ]
        var result: [String: WalletQuoteValue] = [:]
        let lock = NSLock()
        let inner = DispatchGroup()

        for (key, sym) in pairs {
            inner.enter()
            getJSON("https://api.bitget.com/api/v2/spot/market/tickers?symbol=\(sym)") { [weak self] json in
                defer { inner.leave() }
                guard let self,
                      let obj = json as? [String: Any],
                      obj["code"] as? String == "00000",
                      let arr = obj["data"] as? [[String: Any]],
                      let row = arr.first,
                      let price = self.toDouble(row["lastPr"]), price > 0 else { return }
                let chg = (self.toDouble(row["change24h"]) ?? 0) * 100
                lock.lock()
                result[key] = WalletQuoteValue(price: price, change: chg)
                lock.unlock()
            }
        }

        inner.notify(queue: .main) { [weak self] in
            self?.ingest(result, source: "Bitget 实时")
            completion()
        }
    }

    private func fetchBitgetVVV(completion: @escaping () -> Void) {
        getJSON("https://api.bitget.com/api/v2/mix/market/ticker?symbol=VVVUSDT&productType=USDT-FUTURES") { [weak self] json in
            defer { completion() }
            guard let self,
                  let obj = json as? [String: Any],
                  obj["code"] as? String == "00000",
                  let arr = obj["data"] as? [[String: Any]],
                  let row = arr.first,
                  let price = self.toDouble(row["lastPr"]), price > 0 else { return }
            let chg = (self.toDouble(row["change24h"]) ?? 0) * 100
            self.ingest(["VVV": WalletQuoteValue(price: price, change: chg)], source: "Bitget 实时")
        }
    }

    private func fetchSina(completion: @escaping () -> Void) {
        let url = "https://hq.sinajs.cn/list=gb_$dji,gb_$ndx,gb_$inx,gb_googl,gb_meta,gb_cibr,gb_pfg"
        getData(url, headers: ["Referer": "https://finance.sina.com.cn/"]) { [weak self] data in
            defer { completion() }
            guard let self, let data else { return }
            let gb = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
            let text = String(data: data, encoding: gb) ?? ""
            let indexMap = ["$DJI": "DJI", "$NDX": "NDX", "$INX": "SPX"]
            var result: [String: WalletQuoteValue] = [:]
            for piece in text.split(separator: ";") {
                let line = piece.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let nameRange = line.range(of: "hq_str_"),
                      let eqRange = line.range(of: "=") else { continue }
                let name = String(line[nameRange.upperBound..<eqRange.lowerBound])
                guard name.hasPrefix("gb_") else { continue }
                let rawKey = name.dropFirst(3).uppercased()
                let key = indexMap[rawKey] ?? rawKey
                let payload = line[eqRange.upperBound...].trimmingCharacters(in: CharacterSet(charactersIn: "\" "))
                let fields = payload.components(separatedBy: ",")
                guard fields.count > 2, let price = self.toDouble(fields[1]), price > 0 else { continue }
                let chg = self.toDouble(fields[2]) ?? 0
                result[key] = WalletQuoteValue(price: price, change: chg)
            }
            self.ingest(result, source: "新浪财经实时")
        }
    }

    private func fetchDex2027(completion: @escaping () -> Void) {
        let url = "https://api.dexscreener.com/latest/dex/tokens/8LfGm2V7n27JRxdNuJsWoWJxHCwtDGZUxU3SU1wpump"
        getJSON(url, headers: ["User-Agent": Self.desktopUA]) { [weak self] json in
            defer { completion() }
            guard let self,
                  let obj = json as? [String: Any],
                  let pairs = obj["pairs"] as? [[String: Any]] else { return }
            var best: [String: Any]?
            var bestLiq = -1.0
            for pair in pairs {
                guard let price = self.toDouble(pair["priceUsd"]), price > 0 else { continue }
                _ = price
                let liq = self.toDouble((pair["liquidity"] as? [String: Any])?["usd"]) ?? 0
                if liq > bestLiq {
                    bestLiq = liq
                    best = pair
                }
            }
            guard let best, let price = self.toDouble(best["priceUsd"]), price > 0 else { return }
            let chg = self.toDouble((best["priceChange"] as? [String: Any])?["h24"]) ?? 0
            self.ingest(["2027": WalletQuoteValue(price: price, change: chg)], source: "DexScreener 实时")
        }
    }

    private func getJSON(_ urlString: String, headers: [String: String] = [:], completion: @escaping (Any?) -> Void) {
        getData(urlString, headers: headers) { data in
            guard let data, let parsed = try? JSONSerialization.jsonObject(with: data) else {
                completion(nil)
                return
            }
            completion(parsed)
        }
    }

    private func getData(_ urlString: String, headers: [String: String] = [:], completion: @escaping (Data?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        var request = URLRequest(url: url)
        request.setValue(Self.mobileUA, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        for (k, v) in headers {
            request.setValue(v, forHTTPHeaderField: k)
        }
        session.dataTask(with: request) { data, response, _ in
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let data else {
                completion(nil)
                return
            }
            completion(data)
        }.resume()
    }

    private func toDouble(_ any: Any?) -> Double? {
        if let d = any as? Double { return d }
        if let i = any as? Int { return Double(i) }
        if let s = any as? String { return Double(s) }
        return nil
    }
}
