import SwiftUI

// MARK: - Onboarding-seeded preferences

enum Concern: String, CaseIterable, Identifiable, Codable {
    case condensation, mould, musty, highHumidity
    var id: String { rawValue }
    var label: String {
        switch self {
        case .condensation: return "Condensation on windows"
        case .mould:        return "Mould in corners"
        case .musty:        return "Musty smell"
        case .highHumidity: return "High humidity"
        }
    }
    var short: String {
        switch self {
        case .condensation: return "Condensation"
        case .mould:        return "Corner mould"
        case .musty:        return "Musty smell"
        case .highHumidity: return "High humidity"
        }
    }
    var icon: String {
        switch self {
        case .condensation: return "drop.fill"
        case .mould:        return "allergens"
        case .musty:        return "wind"
        case .highHumidity: return "humidity.fill"
        }
    }
    var focusTip: String {
        switch self {
        case .condensation: return "We’ll watch window & glazing surfaces against the dew point."
        case .mould:        return "We’ll prioritise cold corners and surface-RH above 80%."
        case .musty:        return "A musty smell usually means sustained high RH — track it daily."
        case .highHumidity: return "We’ll focus on room humidity and ventilation targets."
        }
    }
}

enum MeasureSource: String, CaseIterable, Identifiable, Codable {
    case hygrometer, phone, ir
    var id: String { rawValue }
    var label: String {
        switch self {
        case .hygrometer: return "Hygrometer"
        case .phone:      return "Phone estimate"
        case .ir:         return "IR thermometer"
        }
    }
    var icon: String {
        switch self {
        case .hygrometer: return "gauge.medium"
        case .phone:      return "iphone"
        case .ir:         return "thermometer.sun.fill"
        }
    }
    var precisionNote: String {
        switch self {
        case .hygrometer: return "Good RH accuracy. Enter the surface temp from an IR reading if you have one."
        case .phone:      return "Rough estimate — treat results as indicative and round generously."
        case .ir:         return "Best for surface temps — point at corners, reveals and behind furniture."
        }
    }
    /// Whether the source measures cold surface temps directly.
    var measuresSurface: Bool { self == .ir }
}

enum Season: String, CaseIterable, Identifiable, Codable {
    case heating, mild, humidSummer
    var id: String { rawValue }
    var label: String {
        switch self {
        case .heating:     return "Heating season"
        case .mild:        return "Mild"
        case .humidSummer: return "Humid summer"
        }
    }
    var icon: String {
        switch self {
        case .heating:     return "flame.fill"
        case .mild:        return "cloud.sun.fill"
        case .humidSummer: return "humidity.fill"
        }
    }
    var note: String {
        switch self {
        case .heating:     return "Cold surfaces + warm moist air — highest condensation risk. Stricter thresholds."
        case .mild:        return "Balanced thresholds and a relaxed reminder cadence."
        case .humidSummer: return "Warm but very humid — focus on ventilation and drying."
        }
    }
    /// Extra °C of demanded margin contributed by the season.
    var marginBias: Double {
        switch self {
        case .heating:     return 0.8
        case .mild:        return 0.0
        case .humidSummer: return 0.4
        }
    }
    /// How many reminder days per week feel right for this season (used as default).
    var reminderHint: String {
        switch self {
        case .heating:     return "Daily checks recommended."
        case .mild:        return "A couple of checks a week is fine."
        case .humidSummer: return "Check after cooking, showering and laundry."
        }
    }
}

/// Combines the user's strictness setting and the season into a single margin offset.
struct RiskConfig: Equatable {
    var strictness: RiskStrictness
    var season: Season
    var marginOffset: Double { strictness.marginOffset + season.marginBias }
}

// MARK: - Rooms

enum RoomKind: String, CaseIterable, Identifiable, Codable {
    case bathroom, kitchen, bedroom, livingRoom, cornerRoom, nursery, basement, laundry, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .bathroom:   return "Bathroom"
        case .kitchen:    return "Kitchen"
        case .bedroom:    return "Bedroom"
        case .livingRoom: return "Living room"
        case .cornerRoom: return "Corner room"
        case .nursery:    return "Nursery"
        case .basement:   return "Basement"
        case .laundry:    return "Laundry"
        case .other:      return "Other"
        }
    }
    var icon: String {
        switch self {
        case .bathroom:   return "shower.fill"
        case .kitchen:    return "cooktop.fill"
        case .bedroom:    return "bed.double.fill"
        case .livingRoom: return "sofa.fill"
        case .cornerRoom: return "square.split.bottomrightquarter.fill"
        case .nursery:    return "figure.and.child.holdinghands"
        case .basement:   return "stairs"
        case .laundry:    return "washer.fill"
        case .other:      return "house.fill"
        }
    }
    /// Recommended target relative humidity (%) for a healthy room.
    var targetRH: Double {
        switch self {
        case .bathroom:   return 60
        case .kitchen:    return 55
        case .bedroom:    return 50
        case .livingRoom: return 50
        case .cornerRoom: return 50
        case .nursery:    return 50
        case .basement:   return 55
        case .laundry:    return 60
        case .other:      return 55
        }
    }
    /// Whether the room is a high-moisture source.
    var isWet: Bool {
        switch self {
        case .bathroom, .kitchen, .laundry, .basement: return true
        default: return false
        }
    }
}

enum SurfaceType: String, CaseIterable, Identifiable, Codable {
    case wall, corner, window, windowReveal, ceiling, behindFurniture, floorWallJunction, externalWall
    var id: String { rawValue }
    var label: String {
        switch self {
        case .wall:              return "Wall"
        case .corner:            return "Corner"
        case .window:            return "Window glass"
        case .windowReveal:      return "Window reveal"
        case .ceiling:           return "Ceiling"
        case .behindFurniture:   return "Behind furniture"
        case .floorWallJunction: return "Floor–wall junction"
        case .externalWall:      return "External wall"
        }
    }
    var short: String {
        switch self {
        case .wall:              return "Wall"
        case .corner:            return "Corner"
        case .window:            return "Window"
        case .windowReveal:      return "Reveal"
        case .ceiling:           return "Ceiling"
        case .behindFurniture:   return "Furniture"
        case .floorWallJunction: return "Floor join"
        case .externalWall:      return "Ext. wall"
        }
    }
    var icon: String {
        switch self {
        case .wall:              return "rectangle.portrait"
        case .corner:            return "square.split.bottomrightquarter"
        case .window:            return "window.vertical.closed"
        case .windowReveal:      return "rectangle.tophalf.inset.filled"
        case .ceiling:           return "rectangle.topthird.inset.filled"
        case .behindFurniture:   return "sofa"
        case .floorWallJunction: return "rectangle.bottomthird.inset.filled"
        case .externalWall:      return "building.2"
        }
    }
    /// Common reason this surface runs cold (used by the cold-bridge advisor).
    var coldBridgeHint: String {
        switch self {
        case .wall:              return "May sit over a hidden lintel, column or poorly-insulated panel."
        case .corner:            return "Two external walls meet — classic thermal-bridge geometry, low airflow."
        case .window:            return "Single/old glazing loses heat fast; glass is usually the coldest surface."
        case .windowReveal:      return "Thin reveal around the frame — often a missed insulation detail."
        case .ceiling:           return "Top-floor ceilings lose heat to the roof; check loft insulation."
        case .behindFurniture:   return "Trapped stagnant air behind furniture against a cold wall."
        case .floorWallJunction: return "Slab edge / floor perimeter can bridge to the outside."
        case .externalWall:      return "Solid or under-insulated external wall — large cold area."
        }
    }
}

// MARK: - Reading

struct Reading: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date = Date()
    var pointLabel: String
    var surfaceType: SurfaceType
    var airC: Double
    var airRH: Double
    var surfaceC: Double
    var note: String = ""

    // Engine-derived (no strictness needed for the physics).
    var dewPointC: Double { DewPointEngine.dewPoint(airC: airC, rh: airRH) }
    var marginC: Double { DewPointEngine.margin(surfaceC: surfaceC, dewPointC: dewPointC) }
    var surfaceRH: Double { DewPointEngine.surfaceRH(dewPointC: dewPointC, surfaceC: surfaceC) }

    func result(config: RiskConfig) -> DampResult {
        DewPointEngine.evaluate(airC: airC, airRH: airRH, surfaceC: surfaceC, marginOffset: config.marginOffset)
    }
    func level(config: RiskConfig) -> RiskLevel { result(config: config).level }
}

// MARK: - Mould log

enum MouldSeverity: String, CaseIterable, Identifiable, Codable {
    case spotting, patch, heavy
    var id: String { rawValue }
    var label: String {
        switch self {
        case .spotting: return "Spotting"
        case .patch:    return "Patch"
        case .heavy:    return "Heavy"
        }
    }
    var color: Color {
        switch self {
        case .spotting: return Theme.warm
        case .patch:    return Theme.risk
        case .heavy:    return Theme.danger
        }
    }
}

enum Treatment: String, CaseIterable, Identifiable, Codable {
    case none, biocide, removed, replaced
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none:     return "Not treated"
        case .biocide:  return "Biocide / antiseptic"
        case .removed:  return "Cleaned / removed"
        case .replaced: return "Material replaced"
        }
    }
    var icon: String {
        switch self {
        case .none:     return "circle"
        case .biocide:  return "drop.triangle.fill"
        case .removed:  return "trash.fill"
        case .replaced: return "arrow.triangle.2.circlepath"
        }
    }
}

struct MouldSpot: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date = Date()
    var pointLabel: String
    var surfaceType: SurfaceType
    var areaCm2: Double
    var severity: MouldSeverity
    var treatment: Treatment = .none
    var resolved: Bool = false
    var recheckDate: Date?
    var imageID: String?
    var note: String = ""
}

// MARK: - Fixes / recommendations

enum FixKind: String, CaseIterable, Identifiable, Codable {
    case insulation, warmReveal, dehumidifier, ventilation, coldBridge, heating
    var id: String { rawValue }
    var label: String {
        switch self {
        case .insulation:  return "Insulation"
        case .warmReveal:  return "Warm reveal"
        case .dehumidifier:return "Dehumidifier"
        case .ventilation: return "Ventilation"
        case .coldBridge:  return "Cold-bridge fix"
        case .heating:     return "Heating"
        }
    }
    var icon: String {
        switch self {
        case .insulation:  return "square.3.layers.3d"
        case .warmReveal:  return "rectangle.tophalf.inset.filled"
        case .dehumidifier:return "wind.snow"
        case .ventilation: return "fanblades.fill"
        case .coldBridge:  return "thermometer.snowflake"
        case .heating:     return "flame.fill"
        }
    }
    var color: Color {
        switch self {
        case .insulation, .warmReveal, .coldBridge: return Theme.blue
        case .dehumidifier, .ventilation:           return Theme.cyan
        case .heating:                              return Theme.warm
        }
    }
}

struct FixItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: FixKind
    var title: String
    var detail: String
    var expectedMarginGainC: Double   // approximate °C of surface-temp / margin it adds
    var estCost: Double               // indicative cost in the user's currency
    var done: Bool = false
    var createdAt: Date = Date()
}

// MARK: - Photos

struct PhotoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var imageID: String
    var caption: String = ""
    var airC: Double?
    var dewPointC: Double?
    var createdAt: Date = Date()
}

// MARK: - Room

struct Room: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var kind: RoomKind
    var createdAt: Date = Date()
    var readings: [Reading] = []
    var mould: [MouldSpot] = []
    var fixes: [FixItem] = []
    var photos: [PhotoItem] = []
    var targetRHOverride: Double? = nil

    var targetRH: Double { targetRHOverride ?? kind.targetRH }

    var sortedReadings: [Reading] { readings.sorted { $0.date > $1.date } }
    var latestReading: Reading? { sortedReadings.first }

    /// Latest reading per named surface point — the live "zones" of the room.
    var latestPerPoint: [Reading] {
        var seen: [String: Reading] = [:]
        for r in sortedReadings {
            let key = r.pointLabel.lowercased()
            if seen[key] == nil { seen[key] = r }
        }
        return Array(seen.values).sorted { $0.surfaceC < $1.surfaceC }
    }

    func worstReading(config: RiskConfig) -> Reading? {
        latestPerPoint.max { a, b in a.result(config: config).index < b.result(config: config).index }
    }

    func dampIndex(config: RiskConfig) -> Int {
        worstReading(config: config)?.result(config: config).index ?? 0
    }

    func level(config: RiskConfig) -> RiskLevel { DewPointEngine.level(forIndex: dampIndex(config: config)) }

    var activeMould: [MouldSpot] { mould.filter { !$0.resolved } }
    var openFixes: [FixItem] { fixes.filter { !$0.done } }

    /// Consecutive days (ending today) on which any point was flagged ≥ elevated — the chronic streak.
    func riskStreakDays(config: RiskConfig) -> Int {
        let cal = Calendar.current
        // Group readings by day; a day is "flagged" if its worst reading is ≥ elevated.
        let flaggedDays: Set<Date> = Set(readings
            .filter { $0.result(config: config).level >= .elevated }
            .map { cal.startOfDay(for: $0.date) })
        guard !flaggedDays.isEmpty else { return 0 }
        var streak = 0
        var day = cal.startOfDay(for: Date())
        // Allow today to be unflagged but count back from the most recent flagged day chain.
        if !flaggedDays.contains(day) {
            // start from the latest flagged day instead
            guard let latest = flaggedDays.max() else { return 0 }
            day = latest
        }
        while flaggedDays.contains(day) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }
}

// MARK: - Reminders

enum ReminderKind: String, CaseIterable, Identifiable, Codable {
    case ventilate, eveningRH, checkCorner, recheckMould
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ventilate:    return "Ventilate the room"
        case .eveningRH:    return "Measure humidity tonight"
        case .checkCorner:  return "Check the cold corner"
        case .recheckMould: return "Re-inspect mould spot"
        }
    }
    var body: String {
        switch self {
        case .ventilate:    return "Open windows for a cross-draught to drop the humidity."
        case .eveningRH:    return "Log tonight’s air humidity and surface temps in Damp Guard."
        case .checkCorner:  return "After the cold snap, re-measure the corner against the dew point."
        case .recheckMould: return "Inspect the treated spot — has it returned?"
        }
    }
    var icon: String {
        switch self {
        case .ventilate:    return "wind"
        case .eveningRH:    return "moon.stars.fill"
        case .checkCorner:  return "thermometer.snowflake"
        case .recheckMould: return "allergens"
        }
    }
    var defaultHour: Int {
        switch self {
        case .ventilate:    return 8
        case .eveningRH:    return 21
        case .checkCorner:  return 18
        case .recheckMould: return 10
        }
    }
}

struct ReminderItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: ReminderKind
    var hour: Int
    var minute: Int
    var weekdays: Set<Int> = []   // 1…7 (Sun…Sat); empty == every day
    var enabled: Bool = true

    var timeLabel: String {
        String(format: "%02d:%02d", hour, minute)
    }
    var repeatLabel: String {
        if weekdays.isEmpty { return "Every day" }
        let names = ["", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return weekdays.sorted().compactMap { names[safe: $0] }.joined(separator: " ")
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

// MARK: - History

enum HistoryKind: String, Codable {
    case readingAdded, dewPointFlagged, mouldLogged, mouldResolved, fixDone, roomAdded, reminderSet
    var icon: String {
        switch self {
        case .readingAdded:    return "plus.circle.fill"
        case .dewPointFlagged: return "drop.fill"
        case .mouldLogged:     return "allergens"
        case .mouldResolved:   return "checkmark.seal.fill"
        case .fixDone:         return "wrench.and.screwdriver.fill"
        case .roomAdded:       return "square.badge.plus"
        case .reminderSet:     return "bell.fill"
        }
    }
    var color: Color {
        switch self {
        case .readingAdded:    return Theme.cyan
        case .dewPointFlagged: return Theme.risk
        case .mouldLogged:     return Theme.danger
        case .mouldResolved:   return Theme.ok
        case .fixDone:         return Theme.ok
        case .roomAdded:       return Theme.blue
        case .reminderSet:     return Theme.warm
        }
    }
}

struct HistoryEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date = Date()
    var kind: HistoryKind
    var text: String
    var roomName: String?
}

// MARK: - Cost book

enum CostCategory: String, CaseIterable, Identifiable, Codable {
    case material, service
    var id: String { rawValue }
    var label: String { self == .material ? "Material" : "Service" }
    var icon: String { self == .material ? "shippingbox.fill" : "hammer.fill" }
    var color: Color { self == .material ? Theme.cyan : Theme.blue }
}

struct CostLine: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var category: CostCategory
    var unit: String
    var unitPrice: Double
    var qty: Double
    var include: Bool = true
    var total: Double { include ? unitPrice * qty : 0 }
}

struct CostBook: Codable, Equatable {
    var currencySymbol: String = "$"
    var lines: [CostLine] = []
    var grandTotal: Double { lines.reduce(0) { $0 + $1.total } }
}

// MARK: - Root model

struct AppData: Codable {
    var rooms: [Room] = []
    var history: [HistoryEvent] = []
    var reminders: [ReminderItem] = []
    var costBook: CostBook = CostBook()

    // Onboarding-seeded preferences
    var concern: Concern = .condensation
    var measureSource: MeasureSource = .hygrometer
    var season: Season = .heating
    var hasSeeded: Bool = false
}
