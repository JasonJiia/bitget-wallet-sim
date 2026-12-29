import Foundation

struct Candle {
    let open: Double
    let high: Double
    let low: Double
    let close: Double
}

/// Real 1m/15m/1h/4h/1d candles from Bitget public spot API; when a pair is unavailable
/// (e.g. stocks in the simulator) it falls back to a deterministic path anchored to the
/// asset's live price and 24h change so the chart never disappears.
final class KlineService {
    static let shared = KlineService()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 20
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    static func apiGranularity(for title: String) -> String {
        switch title {
        case "15m": return "15min"
        case "1H": return "1h"
        case "4H": return "4h"
        case "1D": return "1day"
        default: return "1min"
        }
    }

    func fetch(
        symbol: String,
        granularityTitle: String,
        fallbackPrice: Double,
        fallbackChange: Double,
        completion: @escaping ([Candle]) -> Void
    ) {
        let upper = symbol.uppercased()
        let pair = upper.hasSuffix("USDT") ? upper : upper + "USDT"
        let granularity = Self.apiGranularity(for: granularityTitle)
        let urlString = "https://api.bitget.com/api/v2/spot/market/candles?symbol=\(pair)&granularity=\(granularity)&limit=120"
        guard let url = URL(string: urlString) else {
            completion(Self.synthetic(price: fallbackPrice, change: fallbackChange, title: granularityTitle))
            return
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        session.dataTask(with: request) { data, _, _ in
            var parsed: [Candle] = []
            if let data,
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let rows = obj["data"] as? [[Any]] {
                for row in rows {
                    guard row.count >= 5,
                          let open = Self.toDouble(row[1]),
                          let high = Self.toDouble(row[2]),
                          let low = Self.toDouble(row[3]),
                          let close = Self.toDouble(row[4]) else { continue }
                    parsed.append(Candle(open: open, high: high, low: low, close: close))
                }
            }
            if parsed.isEmpty {
                parsed = Self.synthetic(price: fallbackPrice, change: fallbackChange, title: granularityTitle)
            }
            DispatchQueue.main.async {
                completion(parsed)
            }
        }.resume()
    }

    private static func toDouble(_ any: Any) -> Double? {
        if let d = any as? Double { return d }
        if let s = any as? String { return Double(s) }
        return nil
    }

    static func synthetic(price: Double, change: Double, title: String) -> [Candle] {
        let count = 80
        let start = price / (1 + change / 100.0)
        var state = UInt64(1469598103934665603)
        for ch in title.unicodeScalars {
            state = state &* 1099511628211 &+ UInt64(ch.value)
        }
        state = state &+ UInt64(abs(price) * 1000) &+ 12345
        var out: [Candle] = []
        var last = start
        let scale = max(abs(price), 0.0001)
        for i in 0..<count {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let r = Double((state >> 33) % 10000) / 10000.0 - 0.5
            let target = start + (price - start) * Double(i) / Double(count - 1)
            let step = (target - last) + r * scale * 0.0025
            let open = last
            let close = max(last + step, 0.0000001)
            let high = max(open, close) + abs(r) * scale * 0.0012
            let low = max(min(open, close) - abs(r) * scale * 0.0012, 0.0000001)
            out.append(Candle(open: open, high: high, low: low, close: close))
            last = close
        }
        return out
    }
}
