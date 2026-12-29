import SwiftUI
import Foundation

/// Design tokens measured from the real-device screenshots (iPhone 13 Pro, 390x844pt @3x, light theme).
enum Theme {
    static let bg = Color.white
    static let tile = Color(hex: 0xF3F4F6)
    static let field = Color(hex: 0xF3F4F6)
    static let text = Color(hex: 0x0A0A0A)
    static let sub = Color(hex: 0x86898F)
    static let muted = Color(hex: 0xA6A9AF)
    static let line = Color(hex: 0xE9EAEC)
    static let up = Color(hex: 0x4FB3D0)
    static let down = Color(hex: 0xEB4978)
    static let brand = Color(hex: 0x45E0F5)
    static let tabInactive = Color(hex: 0xB3B6BC)
    static let blackButton = Color(hex: 0x0A0A0A)
    static let cyanButton = Color(hex: 0x16C7EA)
    static let pinkButton = Color(hex: 0xF24D82)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}

/// Numeric formatting helpers. All amounts are USDT-denominated unless stated otherwise.
enum Fmt {
    static func grouped(_ value: Double, digits: Int = 2) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.usesGroupingSeparator = true
        f.maximumFractionDigits = digits
        f.minimumFractionDigits = digits
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.\(digits)f", value)
    }

    static func price(_ value: Double, maxDigits: Int = 2) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.usesGroupingSeparator = true
        f.maximumFractionDigits = maxDigits
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double, digits: Int = 2) -> String {
        String(format: "%@%.\(digits)f%%", value >= 0 ? "+" : "", value)
    }

    static func usdt(_ value: Double) -> String {
        "$" + grouped(value)
    }
}

struct SparklineShape: Shape {
    let values: [CGFloat]

    func path(in rect: CGRect) -> Path {
        guard values.count > 1, let mn = values.min(), let mx = values.max(), mx > mn else {
            return Path()
        }
        var p = Path()
        for (i, v) in values.enumerated() {
            let x = rect.minX + rect.width * CGFloat(i) / CGFloat(values.count - 1)
            let y = rect.maxY - (v - mn) / (mx - mn) * rect.height
            if i == 0 {
                p.move(to: CGPoint(x: x, y: y))
            } else {
                p.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return p
    }
}

struct Sparkline: View {
    let values: [CGFloat]
    let color: Color
    var lineWidth: CGFloat = 1.4

    var body: some View {
        SparklineShape(values: values)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
    }
}

/// Small vector recreation of the in-app black/white Bitget mark.
struct BitgetLogoMark: View {
    var size: CGFloat = 26

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(Color.black)
            Rectangle()
                .fill(Color.white)
                .frame(width: size * 0.32, height: size * 0.32)
                .rotationEffect(.degrees(45))
                .offset(y: -size * 0.10)
            UnevenRoundedRectangle(
                topLeadingRadius: size * 0.10,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: size * 0.10
            )
            .fill(Color.white)
            .frame(width: size * 0.42, height: size * 0.36)
            .offset(y: size * 0.33)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
    }
}

/// Floating assistant glyph that sits fixed near the right edge of the screen (official style:
/// cyan double-chevron with two dots, 38x18pt, no filled circle behind it, subtle period pulse).
struct MascotBadge: View {
    var size: CGFloat = 38

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: 2.3) / 2.3
            let pulse = pow(max(0.0, sin(Double.pi * t)), 8)
            glyph(pulse: pulse)
        }
    }

    private func glyph(pulse: Double) -> some View {
        HStack(spacing: size * 0.05) {
            Image(systemName: "chevron.left")
                .font(.system(size: size * 0.40, weight: .black))
                .offset(x: -1.1 * pulse)
            HStack(spacing: size * 0.06) {
                Circle()
                    .frame(width: size * 0.085, height: size * 0.085)
                    .scaleEffect(y: 1 - 0.65 * pulse)
                    .opacity(1 - 0.5 * pulse)
                Circle()
                    .frame(width: size * 0.085, height: size * 0.085)
                    .scaleEffect(y: 1 - 0.65 * pulse)
                    .opacity(1 - 0.5 * pulse)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: size * 0.40, weight: .black))
                .offset(x: 1.1 * pulse)
        }
        .foregroundStyle(
            LinearGradient(
                colors: [Color(hex: 0x7DF5FF), Color(hex: 0x16C7EA)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .frame(width: size, height: 18)
        .shadow(color: Color(hex: 0x16C7EA).opacity(0.35), radius: 4, y: 1)
    }
}

/// Circular coin/ticker icon. Drawn locally with brand-approximate colors and glyphs.
struct CoinIcon: View {
    let symbol: String
    var size: CGFloat = 30

    private var background: Color {
        switch symbol.uppercased() {
        case "USDT": return Color(hex: 0x26A17B)
        case "USDC": return Color(hex: 0x2775CA)
        case "BTC": return Color(hex: 0xF7931A)
        case "ETH": return Color(hex: 0x627EEA)
        case "SOL": return Color(hex: 0x101014)
        case "XRP": return Color(hex: 0x23292F)
        case "USDGO": return Color(hex: 0x3DD24F)
        case "QQQ": return Color(hex: 0x161616)
        case "MU": return Color(hex: 0x2C6BED)
        case "NVDA": return Color(hex: 0x76B900)
        case "ANT": return Color(hex: 0xF0F1F3)
        case "TSLA": return Color(hex: 0xE82127)
        case "AAPL": return Color(hex: 0x111111)
        case "GOOGL": return Color(hex: 0x4285F4)
        case "MSFT": return Color(hex: 0x1B1B1B)
        case "AMZN": return Color(hex: 0xF59A00)
        case "HOOD": return Color(hex: 0x161616)
        case "ORCL": return Color(hex: 0xE21F26)
        case "XAU", "XAUT", "XAUUSDT", "XAUUSD": return Color(hex: 0xD7A12C)
        case "XAG", "XAGUSD": return Color(hex: 0x8E979D)
        case "HOME": return Color(hex: 0xF7931A)
        case "ICP": return Color(hex: 0x29ABE2)
        case "ZEC": return Color(hex: 0xF4B728)
        case "CL", "USOUSD", "UKOUSD", "R7": return Color(hex: 0x1B1E24)
        case "NEAR": return Color(hex: 0x101014)
        case "VVV": return Color(hex: 0x101014)
        case "SNAPE": return Color(hex: 0x3A3D42)
        case "2027": return Color(hex: 0x101014)
        case "CARDS": return Color(hex: 0x2B1B14)
        case "UGR": return Color(hex: 0x15171C)
        default: return Color(hex: 0x9AA0A6)
        }
    }

    private var foreground: Color {
        switch symbol.uppercased() {
        case "ANT": return Color(hex: 0x111111)
        default: return .white
        }
    }

    private var glyph: String {
        switch symbol.uppercased() {
        case "USDT": return "₮"
        case "BTC": return "₿"
        case "ETH": return "Ξ"
        case "SOL": return "◎"
        case "XRP": return "X"
        case "USDGO": return "U"
        case "QQQ": return "Q"
        case "MU": return "M"
        case "ANT": return "AI"
        case "TSLA": return "T"
        case "NVDA": return "e"
        case "AAPL": return ""
        case "XAU", "XAUT", "XAUUSDT", "XAUUSD": return "Au"
        case "SNAPE": return "S"
        case "2027": return "27"
        case "CARDS": return "C"
        default: return String(symbol.prefix(1)).uppercased()
        }
    }

    var body: some View {
        ZStack {
            Circle().fill(background)
            if symbol.uppercased() == "USDGO" {
                Circle()
                    .fill(Color(hex: 0x0D120F))
                    .frame(width: size * 0.72, height: size * 0.72)
                Text("$")
                    .font(.system(size: size * 0.5, weight: .heavy))
                    .foregroundStyle(Color(hex: 0x49E15A))
            } else if symbol.uppercased() == "NVDA" {
                Image(systemName: "eye.fill")
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(foreground)
            } else if symbol.uppercased() == "AAPL" {
                Image(systemName: "apple.logo")
                    .font(.system(size: size * 0.48, weight: .medium))
                    .foregroundStyle(foreground)
            } else if symbol.uppercased() == "SOL" {
                VStack(spacing: size * 0.06) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 1)
                            .frame(width: size * 0.40, height: size * 0.07)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(hex: 0x9945FF), Color(hex: 0x14F195)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    }
                }
            } else {
                Text(glyph)
                    .font(.system(size: size * (glyph.count > 1 ? 0.34 : 0.50), weight: .heavy))
                    .foregroundStyle(foreground)
                    .minimumScaleFactor(0.5)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Tiny bordered label ("趋势做空", "鲸鱼增持"...) used on the market page.
struct TagChip: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .frame(height: 20)
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(color.opacity(0.8), lineWidth: 0.8)
            )
    }
}

/// Filled rounded label/chip ("全仓", "20x", "现货"...).
struct PillLabel: View {
    let text: String
    var background: Color = Theme.tile
    var foreground: Color = Theme.text
    var fontSize: CGFloat = 12
    var height: CGFloat = 28
    var radius: CGFloat = 8

    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .frame(height: height)
            .background(background, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

/// Deterministic pseudo-random walk used for decorative sparklines.
func sparkSeries(seed: String, up: Bool, count: Int = 18) -> [CGFloat] {
    var state = UInt64(1469598103934665603)
    for s in seed.unicodeScalars {
        state = state &* 1099511628211 &+ UInt64(s.value)
    }
    var v: CGFloat = 0.5
    var out: [CGFloat] = []
    let trend: CGFloat = up ? 0.012 : -0.018
    for _ in 0..<count {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let r = CGFloat((state >> 33) % 1000) / 1000.0
        v += (r - 0.5) * 0.16 + trend
        v = max(0.05, min(0.95, v))
        out.append(v)
    }
    return out
}
