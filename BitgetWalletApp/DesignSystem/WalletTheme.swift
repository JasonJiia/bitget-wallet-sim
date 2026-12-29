import SwiftUI
import Foundation

/// Design tokens calibrated from the Bitget Wallet reference recording (standard sRGB light theme).
enum WalletTheme {
    static let bg = Color.white
    static let card = Color(hex: 0xF5F6F8)
    static let cardSoft = Color(hex: 0xF1F3F6)
    static let cyan = Color(hex: 0x14E0F0)
    static let ctaBg = Color(hex: 0x2DD4DF)
    static let ctaDisabledBg = Color(hex: 0x2DD4DF, opacity: 0.36)
    static let chipCyanBg = Color(hex: 0xE6F9FA)
    static let chipCyanText = Color(hex: 0x0D8A94)
    static let lime = Color(hex: 0x7CE85E)
    static let text = Color(hex: 0x0D0E12)
    static let sub = Color(hex: 0x7A808A)
    static let muted = Color(hex: 0xB5BAC2)
    static let up = Color(hex: 0x00B578)
    static let down = Color(hex: 0xEB4D5C)
    static let darkCard = Color(hex: 0x05131A)
    static let hairline = Color(hex: 0xEAECEF)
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

enum WalletFmt {
    static func grouped(_ value: Double, digits: Int = 2) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.usesGroupingSeparator = true
        f.minimumFractionDigits = digits
        f.maximumFractionDigits = digits
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.\(digits)f", value)
    }

    static func usdPrice(_ value: Double) -> String {
        if value >= 1000 {
            return "$" + grouped(value, digits: 2)
        } else if value >= 1 {
            let f = NumberFormatter()
            f.numberStyle = .decimal
            f.groupingSeparator = ","
            f.minimumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1
            f.maximumFractionDigits = 2
            return "$" + (f.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value))
        } else if value >= 0.01 {
            return String(format: "$%.4f", value)
        } else if value >= 0.001 {
            return String(format: "$%.6f", value)
        } else {
            return String(format: "$%.7f", value)
        }
    }

    static func plainIndex(_ value: Double) -> String {
        grouped(value, digits: 2)
    }

    static func percent(_ value: Double, digits: Int = 2) -> String {
        let absVal = abs(value)
        if absVal >= 1000 {
            return (value >= 0 ? "+" : "-") + grouped(absVal, digits: digits) + "%"
        }
        return String(format: "%@%.\(digits)f%%", value >= 0 ? "+" : "", value)
    }

    static func splitUSD(_ value: Double) -> (integer: String, fraction: String) {
        let clamped = max(value, 0)
        let formatted = grouped(clamped, digits: 2)
        let parts = formatted.split(separator: ".", maxSplits: 1)
        let intPart = "$" + (parts.first.map(String.init) ?? "0")
        let fracPart = "." + (parts.count > 1 ? String(parts[1]) : "00")
        return (intPart, fracPart)
    }

    static func marketCapCN(_ usd: Double) -> String {
        if usd >= 100_000_000 {
            return String(format: "市值 $%.2f亿", usd / 100_000_000)
        } else if usd >= 10_000 {
            let val = usd / 10_000
            if val >= 100 && val.truncatingRemainder(dividingBy: 1) < 0.05 {
                return String(format: "市值 $%.1f万", val)
            }
            return String(format: "市值 $%.2f万", val)
        }
        return "市值 $" + grouped(usd, digits: 0)
    }

    static func amount(_ value: Double) -> String {
        if value == 0 { return "0.00" }
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 6
        f.minimumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }
}

/// Official Bitget Wallet solid thick right-pointing chevron (`>`).
struct WalletChevronShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x0 = rect.minX
        let y0 = rect.minY
        let stroke = w * 0.36
        var p = Path()
        p.move(to: CGPoint(x: x0, y: y0))
        p.addLine(to: CGPoint(x: x0 + stroke, y: y0))
        p.addLine(to: CGPoint(x: x0 + w, y: y0 + h * 0.5))
        p.addLine(to: CGPoint(x: x0 + stroke, y: y0 + h))
        p.addLine(to: CGPoint(x: x0, y: y0 + h))
        p.addLine(to: CGPoint(x: x0 + w - stroke, y: y0 + h * 0.5))
        p.closeSubpath()
        return p
    }
}

/// Small brand mark rendered centered near the top of all 5 main tabs.
struct WalletBrandHeaderMark: View {
    var onLongPress: () -> Void = {}

    var body: some View {
        HStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(WalletTheme.darkCard)
                WalletChevronShape()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x56F2FF), WalletTheme.cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 7.5, height: 9.5)
            }
            .frame(width: 15, height: 15)
            HStack(spacing: 3) {
                Text("Bitget")
                    .font(.system(size: 12.5, weight: .semibold))
                Text("Wallet")
                    .font(.system(size: 12.5, weight: .regular))
            }
            .foregroundStyle(WalletTheme.text)
        }
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 0.6) {
            onLongPress()
        }
    }
}

/// Circular metallic blue robot mascot avatar used across top bars and the left drawer.
struct RobotAvatarView: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xE6ECFF), Color(hex: 0xCFD8F7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            // Antenna stem & yellow ball
            VStack(spacing: 0) {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xFFF394), Color(hex: 0xF5C231)],
                            center: .topLeading,
                            startRadius: 0,
                            endRadius: size * 0.12
                        )
                    )
                    .frame(width: size * 0.14, height: size * 0.14)
                Rectangle()
                    .fill(Color(hex: 0x8AA0C8))
                    .frame(width: max(1.5, size * 0.05), height: size * 0.08)
            }
            .offset(y: -size * 0.30)

            // Side ear pods
            HStack(spacing: size * 0.56) {
                Capsule().fill(Color(hex: 0x6A86BA)).frame(width: size * 0.10, height: size * 0.20)
                Capsule().fill(Color(hex: 0x6A86BA)).frame(width: size * 0.10, height: size * 0.20)
            }
            .offset(y: size * 0.05)

            // Robot head
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x88B2F0), Color(hex: 0x4E74BA)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.62, height: size * 0.48)
                .offset(y: size * 0.05)
                .overlay {
                    // Visor
                    RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                        .fill(Color(hex: 0x151924))
                        .frame(width: size * 0.48, height: size * 0.28)
                        .offset(y: size * 0.04)
                        .overlay {
                            VStack(spacing: size * 0.04) {
                                HStack(spacing: size * 0.12) {
                                    Circle().fill(Color(hex: 0x5EF2FF)).frame(width: size * 0.08, height: size * 0.08)
                                    Circle().fill(Color(hex: 0x5EF2FF)).frame(width: size * 0.08, height: size * 0.08)
                                }
                                // Smile
                                Path { p in
                                    p.move(to: CGPoint(x: 0, y: 0))
                                    p.addQuadCurve(
                                        to: CGPoint(x: size * 0.14, y: 0),
                                        control: CGPoint(x: size * 0.07, y: size * 0.07)
                                    )
                                }
                                .stroke(Color(hex: 0x5EF2FF), style: StrokeStyle(lineWidth: max(1, size * 0.04), lineCap: .round))
                                .frame(width: size * 0.14, height: size * 0.05)
                            }
                            .offset(y: size * 0.05)
                        }
                }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

/// Token / stock / index icon with optional chain corner badge (`BNB`, `SOL`, `ETH`, `MORPH`, `BTC`).
struct WalletTokenIcon: View {
    let symbol: String
    var chain: String = ""
    var size: CGFloat = 38

    private var upper: String { symbol.uppercased() }

    private var bgColor: Color {
        switch upper {
        case "BTC": return Color(hex: 0xF7931A)
        case "ETH": return Color(hex: 0x627EEA)
        case "BNB": return Color(hex: 0xF3BA2F)
        case "BGB": return Color(hex: 0x00D8E8)
        case "SOL": return Color(hex: 0x101116)
        case "TRX": return Color(hex: 0xE51C23)
        case "VVV": return Color(hex: 0x191A1E)
        case "GOOGL": return Color(hex: 0xF5F6F8)
        case "META": return Color(hex: 0x0866FF)
        case "CIBR": return Color(hex: 0x173A7A)
        case "PFG": return Color(hex: 0x1C6DD0)
        case "SHIB": return Color(hex: 0xE84125)
        case "NVDA": return Color(hex: 0x76B900)
        case "GMC": return Color(hex: 0x162A22)
        case "2027": return Color(hex: 0x111216)
        case "QUANT": return Color(hex: 0x3D4C66)
        case "PCT": return Color(hex: 0x20354A)
        case "MAGMA": return Color(hex: 0xD94E28)
        case "DJI": return Color(hex: 0x5C636E)
        case "NDX": return Color(hex: 0x1B63D6)
        case "SPX": return Color(hex: 0x353B45)
        case "USDT": return Color(hex: 0x26A17B)
        case "USDC": return Color(hex: 0x2775CA)
        case "量子猫": return Color(hex: 0x1A1B20)
        default: return Color(hex: 0x8E95A0)
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                Circle().fill(bgColor)
                iconGlyph
            }
            .frame(width: size, height: size)

            if !chain.isEmpty {
                chainBadge(chain.uppercased())
                    .offset(x: size * 0.08, y: size * 0.06)
            }
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private var iconGlyph: some View {
        switch upper {
        case "BTC":
            Text("₿")
                .font(.system(size: size * 0.54, weight: .heavy))
                .foregroundStyle(.white)
        case "ETH":
            Image(systemName: "diamond.fill")
                .font(.system(size: size * 0.44))
                .foregroundStyle(.white)
        case "BNB":
            Rectangle()
                .fill(.white)
                .frame(width: size * 0.34, height: size * 0.34)
                .rotationEffect(.degrees(45))
        case "BGB":
            WalletChevronShape()
                .fill(.black)
                .frame(width: size * 0.32, height: size * 0.38)
                .offset(x: size * 0.06)
        case "SOL":
            VStack(spacing: size * 0.07) {
                ForEach(0..<3, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x9945FF), Color(hex: 0x14F195)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: size * 0.44, height: size * 0.08)
                }
            }
        case "TRX":
            Image(systemName: "paperplane.fill")
                .font(.system(size: size * 0.42))
                .foregroundStyle(.white)
        case "VVV":
            Text("V")
                .font(.system(size: size * 0.48, weight: .black))
                .foregroundStyle(Color(hex: 0xEB4D5C))
        case "GOOGL":
            Text("G")
                .font(.system(size: size * 0.52, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: 0x4285F4), Color(hex: 0x34A853), Color(hex: 0xFBBC05), Color(hex: 0xEA4335)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        case "META":
            Image(systemName: "infinity")
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(.white)
        case "NDX":
            Image(systemName: "mountain.2.fill")
                .font(.system(size: size * 0.40))
                .foregroundStyle(.white)
        case "DJI":
            Text("D")
                .font(.system(size: size * 0.44, weight: .heavy))
                .foregroundStyle(.white)
        case "SPX":
            Text("S")
                .font(.system(size: size * 0.44, weight: .heavy))
                .foregroundStyle(.white)
        case "2027":
            Text("27")
                .font(.system(size: size * 0.36, weight: .black))
                .foregroundStyle(.white)
        case "量子猫":
            Image(systemName: "cat.fill")
                .font(.system(size: size * 0.46))
                .foregroundStyle(Color(hex: 0x7CE85E))
        case "SHIB":
            Image(systemName: "pawprint.fill")
                .font(.system(size: size * 0.44))
                .foregroundStyle(.white)
        case "NVDA":
            Image(systemName: "eye.fill")
                .font(.system(size: size * 0.44))
                .foregroundStyle(.white)
        default:
            Text(String(symbol.prefix(upper.count >= 3 ? 2 : 1)).uppercased())
                .font(.system(size: size * 0.36, weight: .heavy))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)
        }
    }

    @ViewBuilder
    private func chainBadge(_ code: String) -> some View {
        let badgeSize = max(12, size * 0.36)
        ZStack {
            Circle()
                .fill(.white)
                .frame(width: badgeSize + 2, height: badgeSize + 2)
            switch code {
            case "BNB":
                Circle().fill(Color(hex: 0xF3BA2F)).frame(width: badgeSize, height: badgeSize)
                Rectangle().fill(.black).frame(width: badgeSize * 0.42, height: badgeSize * 0.42).rotationEffect(.degrees(45))
            case "SOL":
                Circle().fill(Color(hex: 0x101116)).frame(width: badgeSize, height: badgeSize)
                VStack(spacing: 1) {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule().fill(Color(hex: 0x14F195)).frame(width: badgeSize * 0.56, height: 1.2)
                    }
                }
            case "MORPH":
                Circle().fill(Color(hex: 0x16B979)).frame(width: badgeSize, height: badgeSize)
                Text("M").font(.system(size: badgeSize * 0.62, weight: .black)).foregroundStyle(.white)
            case "BTC":
                Circle().fill(Color(hex: 0xF7931A)).frame(width: badgeSize, height: badgeSize)
                Text("₿").font(.system(size: badgeSize * 0.62, weight: .bold)).foregroundStyle(.white)
            default:
                Circle().fill(Color(hex: 0x3A3F4B)).frame(width: badgeSize, height: badgeSize)
                Image(systemName: "diamond.fill").font(.system(size: badgeSize * 0.48)).foregroundStyle(.white)
            }
        }
    }
}

/// Three overlapping stablecoin icons used on the Wallet tab "现金 > USD" row.
struct StackedUSDIcon: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: 0x2775CA))
                .frame(width: 24, height: 24)
                .overlay(Circle().stroke(.white, lineWidth: 1.5))
                .offset(x: 12, y: -4)
            Circle()
                .fill(Color(hex: 0x16B979))
                .frame(width: 24, height: 24)
                .overlay(Circle().stroke(.white, lineWidth: 1.5))
                .offset(x: 6, y: 4)
            Circle()
                .fill(Color(hex: 0x12B6C9))
                .frame(width: 28, height: 28)
                .overlay(Circle().stroke(.white, lineWidth: 1.5))
                .overlay {
                    Text("₮")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }
                .offset(x: -4, y: 0)
        }
        .frame(width: 44, height: 36)
    }
}

/// Price label that briefly flashes green or red whenever its live quote ticks up/down.
struct FlashPriceText: View {
    let text: String
    let flash: (dir: Int, seq: Int)?
    var font: Font = .system(size: 16, weight: .medium)
    var defaultColor: Color = WalletTheme.text

    @State private var activeColor: Color?
    @State private var resetToken = 0

    var body: some View {
        Text(text)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(activeColor ?? defaultColor)
            .onChange(of: flash?.seq ?? 0) { _, _ in
                guard let dir = flash?.dir, dir != 0 else { return }
                resetToken += 1
                let current = resetToken
                activeColor = dir > 0 ? WalletTheme.up : WalletTheme.down
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    if resetToken == current {
                        withAnimation(.easeOut(duration: 0.25)) {
                            activeColor = nil
                        }
                    }
                }
            }
    }
}
