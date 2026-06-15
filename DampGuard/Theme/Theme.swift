import SwiftUI

// MARK: - Color helpers (iOS 14 safe)

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }

    /// Adaptive UIColor for UIKit appearance proxies.
    static func dynamic(light: UInt, dark: UInt) -> UIColor {
        UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }

    /// Adaptive color resolved against the active interface style.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

// MARK: - Theme tokens (dark dominant: fogged cold glass)

enum Theme {
    // Backgrounds — dark "cold glass"; coherent light variant so the theme switch is visible.
    static let bg          = Color.dynamic(light: 0xF2F6FB, dark: 0x0D1620)
    static let bgDepth     = Color.dynamic(light: 0xE7EEF7, dark: 0x080F18)
    static let bgSoft      = Color.dynamic(light: 0xFFFFFF, dark: 0x131F2C)

    // Cards
    static let surface     = Color.dynamic(light: 0xFFFFFF, dark: 0x16242F)
    static let surfaceAlt  = Color.dynamic(light: 0xF4F8FD, dark: 0x1E3140)
    static let stroke      = Color.dynamic(light: 0xD8E3F0, dark: 0x2A3E50)
    static let divider     = Color.dynamic(light: 0xE6EEF7, dark: 0x223445)

    // Primary — tool blue
    static let blue        = Color.dynamic(light: 0x2A6DE6, dark: 0x2A6DE6)
    static let blueDeep    = Color.dynamic(light: 0x1B54C8, dark: 0x1B54C8)
    static let blueHi      = Color(hex: 0x689AF2)

    // Second accent — cyan (moisture / condensation)
    static let cyan        = Color(hex: 0x38BDF8)
    static let cyanHi      = Color(hex: 0x7DD3FC)

    // Third accent — red-orange (mould risk)
    static let risk        = Color(hex: 0xF4622E)
    static let riskHi      = Color(hex: 0xFB8A5C)

    // Warm attention
    static let warm        = Color(hex: 0xF5B400)

    // Status
    static let ok          = Color(hex: 0x22C55E)
    static let inProgress  = Color(hex: 0x2A6DE6)
    static let attention   = Color(hex: 0xF5B400)
    static let danger      = Color(hex: 0xEF4444)

    // Text
    static let textPrimary   = Color.dynamic(light: 0x122131, dark: 0xE8F1FE)
    static let textSecondary = Color.dynamic(light: 0x52647E, dark: 0xA6BAD2)
    static let textMuted     = Color.dynamic(light: 0x90A1B8, dark: 0x647692)

    // Button palettes
    static let secondaryBtnBg   = Color.dynamic(light: 0xEAF1FB, dark: 0x16242F)
    static let secondaryBtnText = Color.dynamic(light: 0x1B3354, dark: 0xDCE8FB)

    // Gradients
    static var background: LinearGradient {
        LinearGradient(colors: [bg, bgDepth], startPoint: .top, endPoint: .bottom)
    }
    static var blueGradient: LinearGradient {
        LinearGradient(colors: [blueHi, blueDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var cyanGradient: LinearGradient {
        LinearGradient(colors: [cyanHi, cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var riskGradient: LinearGradient {
        LinearGradient(colors: [riskHi, risk], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var dangerGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: 0xF87171), danger], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // Spacing
    enum Space {
        static let xs: CGFloat = 6
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let xl: CGFloat = 32
    }

    // Corner radius
    enum Radius {
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let pill: CGFloat = 999
    }

    // Typography (rounded system)
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func heading(_ size: CGFloat = 18) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func medium(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func semibold(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func mono(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .bold, design: .monospaced) }

    // Shadows / glows
    static let shadow    = Color(hex: 0x000000, alpha: 0.55)
    static let blueGlow  = Color(hex: 0x2A6DE6, alpha: 0.36)
    static let cyanGlow  = Color(hex: 0x38BDF8, alpha: 0.28)
    static let riskGlow  = Color(hex: 0xF4622E, alpha: 0.30)
}

// MARK: - Theme mode

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Formatters (iOS 14 safe — no .formatted())

enum Formatters {
    private static let decimalFmt: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = " "
        return f
    }()

    static func decimal(_ value: Double, digits: Int = 1) -> String {
        decimalFmt.maximumFractionDigits = digits
        decimalFmt.minimumFractionDigits = 0
        return decimalFmt.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func int(_ value: Int) -> String {
        decimalFmt.maximumFractionDigits = 0
        decimalFmt.minimumFractionDigits = 0
        return decimalFmt.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func signed(_ value: Double, digits: Int = 1) -> String {
        let s = decimal(abs(value), digits: digits)
        if value > 0.0499 { return "+" + s }
        if value < -0.0499 { return "−" + s }
        return s
    }

    static func percent(_ value: Double) -> String { "\(Int(value.rounded()))%" }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"; return f
    }()
    static func date(_ d: Date) -> String { dateFmt.string(from: d) }

    private static let dateTimeFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM, HH:mm"; return f
    }()
    static func dateTime(_ d: Date) -> String { dateTimeFmt.string(from: d) }

    private static let timeFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f
    }()
    static func time(_ d: Date) -> String { timeFmt.string(from: d) }

    private static let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM"; return f
    }()
    static func day(_ d: Date) -> String { dayFmt.string(from: d) }
}

// MARK: - Temperature units

enum TempUnit: String, CaseIterable, Identifiable {
    case celsius, fahrenheit
    var id: String { rawValue }
    var symbol: String { self == .celsius ? "°C" : "°F" }
    var label: String { self == .celsius ? "Celsius (°C)" : "Fahrenheit (°F)" }

    /// Convert a Celsius value to the display unit.
    func fromC(_ c: Double) -> Double { self == .celsius ? c : c * 9.0 / 5.0 + 32.0 }
    /// Convert a value typed in the display unit back to Celsius.
    func toC(_ v: Double) -> Double { self == .celsius ? v : (v - 32.0) * 5.0 / 9.0 }
    /// A delta (difference) of degrees in the display unit.
    func deltaFromC(_ c: Double) -> Double { self == .celsius ? c : c * 9.0 / 5.0 }

    func format(c: Double, digits: Int = 1) -> String { Formatters.decimal(fromC(c), digits: digits) + symbol }
    func formatDelta(c: Double, digits: Int = 1) -> String { Formatters.signed(deltaFromC(c), digits: digits) + symbol }
}

// MARK: - UserDefaults keys

enum DefaultsKey {
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
    static let themeMode = "themeMode"
    static let tempUnit = "tempUnit"
    static let riskStrictness = "riskStrictness"
    static let notificationsEnabled = "notificationsEnabled"
}
