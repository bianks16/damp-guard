import SwiftUI

// MARK: - Risk strictness (Settings + season shift this)

enum RiskStrictness: String, CaseIterable, Identifiable, Codable {
    case lenient, standard, strict
    var id: String { rawValue }
    var label: String {
        switch self {
        case .lenient:  return "Lenient"
        case .standard: return "Standard"
        case .strict:   return "Strict"
        }
    }
    var note: String {
        switch self {
        case .lenient:  return "Flags only clear condensation risk."
        case .standard: return "Balanced thresholds for most homes."
        case .strict:   return "Early warnings — best in heating season."
        }
    }
    /// Degrees of extra safety margin demanded before a zone is considered safe.
    /// Stricter settings push every band toward "risk".
    var marginOffset: Double {
        switch self {
        case .lenient:  return -0.6
        case .standard: return 0.0
        case .strict:   return 0.8
        }
    }
}

// MARK: - Risk levels

enum RiskLevel: Int, CaseIterable, Identifiable, Comparable {
    case safe = 0, moderate, elevated, high, condensation
    var id: Int { rawValue }

    static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: String {
        switch self {
        case .safe:         return "Dry"
        case .moderate:     return "Watch"
        case .elevated:     return "Elevated"
        case .high:         return "High risk"
        case .condensation: return "Condensation"
        }
    }
    var short: String {
        switch self {
        case .safe:         return "Dry"
        case .moderate:     return "Watch"
        case .elevated:     return "Elevated"
        case .high:         return "High"
        case .condensation: return "Wet"
        }
    }
    var color: Color {
        switch self {
        case .safe:         return Theme.ok
        case .moderate:     return Theme.blue
        case .elevated:     return Theme.warm
        case .high:         return Theme.risk
        case .condensation: return Theme.danger
        }
    }
    var icon: String {
        switch self {
        case .safe:         return "checkmark.seal.fill"
        case .moderate:     return "drop"
        case .elevated:     return "exclamationmark.triangle.fill"
        case .high:         return "allergens"
        case .condensation: return "drop.fill"
        }
    }
    /// Headline meaning for the Dew Point screen.
    var verdict: String {
        switch self {
        case .safe:         return "No condensation expected."
        case .moderate:     return "Some margin left — keep an eye on it."
        case .elevated:     return "Surface is getting close to the dew point."
        case .high:         return "Mould-prone: surface very near the dew point."
        case .condensation: return "Surface is at/below dew point — condensation forms here."
        }
    }
}

// MARK: - Computed result for a single reading

struct DampResult {
    let dewPointC: Double      // dew point of the air
    let marginC: Double        // surface − dew point (°C of safety; ≤0 ⇒ condensation)
    let surfaceRH: Double      // relative humidity reached at the cold surface (%)
    let level: RiskLevel
    let index: Int             // 0…100 damp index (higher = worse)
}

// MARK: - The dew-point / mould-risk engine (works in Celsius)

enum DewPointEngine {

    // Magnus-Tetens coefficients (over water, 0…60 °C).
    private static let a = 17.62
    private static let b = 243.12

    /// Saturation vapour pressure (hPa) at temperature `tC`.
    static func saturationPressure(_ tC: Double) -> Double {
        6.112 * exp(a * tC / (b + tC))
    }

    /// Dew point (°C) of air at `airC` and relative humidity `rh` (%).
    static func dewPoint(airC: Double, rh: Double) -> Double {
        let clampedRH = min(max(rh, 0.5), 100.0)
        let gamma = log(clampedRH / 100.0) + (a * airC) / (b + airC)
        return (b * gamma) / (a - gamma)
    }

    /// Safety margin in °C: how far the surface sits above the dew point. ≤ 0 ⇒ condensation.
    static func margin(surfaceC: Double, dewPointC: Double) -> Double {
        surfaceC - dewPointC
    }

    /// Relative humidity that a thin air layer reaches against the cold surface (%).
    /// Mould germinates sustained above ≈ 80 %.
    static func surfaceRH(dewPointC: Double, surfaceC: Double) -> Double {
        let rh = 100.0 * saturationPressure(dewPointC) / saturationPressure(surfaceC)
        return min(max(rh, 0), 100)
    }

    /// Classify risk from the safety margin and the surface RH, shifted by a margin offset.
    /// `marginOffset` combines the user's strictness and the season bias (higher ⇒ stricter).
    static func classify(marginC: Double, surfaceRH: Double, marginOffset: Double) -> RiskLevel {
        let m = marginC - marginOffset   // stricter ⇒ effective margin shrinks
        if m <= 0 { return .condensation }
        if m <= 1.5 || surfaceRH >= 85 { return .high }
        if m <= 3.0 || surfaceRH >= 80 { return .elevated }
        if m <= 5.0 || surfaceRH >= 70 { return .moderate }
        return .safe
    }

    /// 0…100 damp index — blends proximity to the dew point, surface RH and air RH.
    static func dampIndex(airC: Double, airRH: Double, surfaceC: Double, marginOffset: Double) -> Int {
        let dp = dewPoint(airC: airC, rh: airRH)
        let m = margin(surfaceC: surfaceC, dewPointC: dp)
        let sRH = surfaceRH(dewPointC: dp, surfaceC: surfaceC)

        // Margin component: 0 °C margin → 100, ≥8 °C margin → 0.
        let marginScore = max(0, min(100, (1 - (m - marginOffset) / 8.0) * 100))
        // Surface-RH component scaled around the 55–100 % band.
        let rhScore = max(0, min(100, (sRH - 55) / 45.0 * 100))
        // Air-RH nudge (a humid room is harder to keep dry).
        let airScore = max(0, min(100, (airRH - 45) / 50.0 * 100))

        let blended = marginScore * 0.55 + rhScore * 0.35 + airScore * 0.10
        return Int(max(0, min(100, blended)).rounded())
    }

    /// Full result bundle for a reading.
    static func evaluate(airC: Double, airRH: Double, surfaceC: Double, marginOffset: Double) -> DampResult {
        let dp = dewPoint(airC: airC, rh: airRH)
        let m = margin(surfaceC: surfaceC, dewPointC: dp)
        let sRH = surfaceRH(dewPointC: dp, surfaceC: surfaceC)
        let level = classify(marginC: m, surfaceRH: sRH, marginOffset: marginOffset)
        let idx = dampIndex(airC: airC, airRH: airRH, surfaceC: surfaceC, marginOffset: marginOffset)
        return DampResult(dewPointC: dp, marginC: m, surfaceRH: sRH, level: level, index: idx)
    }

    /// Index → colour band for room cards / maps.
    static func level(forIndex index: Int) -> RiskLevel {
        switch index {
        case ..<25:  return .safe
        case ..<45:  return .moderate
        case ..<65:  return .elevated
        case ..<85:  return .high
        default:     return .condensation
        }
    }
}
