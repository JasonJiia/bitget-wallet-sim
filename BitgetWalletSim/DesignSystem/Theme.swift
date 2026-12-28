import SwiftUI

/// Design tokens for the light-only Bitget Wallet simulator.
/// Values are provisional until the real-device reference screenshots arrive.
enum Theme {
    static let background = Color(hex: 0xF5F7FA)
    static let card = Color.white
    static let field = Color(hex: 0xF2F4F6)
    static let textPrimary = Color(hex: 0x0B2A33)
    static let textSecondary = Color(hex: 0x8B969D)
    static let accent = Color(hex: 0x00D5F2)
    static let up = Color(hex: 0x00A8C6)
    static let down = Color(hex: 0xE5488F)
    static let divider = Color(hex: 0xE9EDF0)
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

/// Formatting helpers used across the simulator UI.
enum Fmt {
    private static let grouped: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.usesGroupingSeparator = true
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    static func usdt(_ value: Double) -> String {
        let text = grouped.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
        return "$" + text
    }

    static func amount(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.maximumFractionDigits = 6
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String {
        String(format: "%@%.2f%%", value >= 0 ? "+" : "", value)
    }

    static func pnl(_ value: Double) -> String {
        let sign = value >= 0 ? "+" : "-"
        return sign + usdt(abs(value))
    }
}
