import Foundation

enum Presets {

    // MARK: - Cost catalogue (indicative, user-editable later)

    enum CostKey {
        case window, reveal, wallInsulation, ceiling, perimeter, dehumidifier, extractor, biocide, labourDay
    }

    /// Indicative cost for a measure (in the user's currency units).
    static func cost(_ key: CostKey) -> Double {
        switch key {
        case .window:         return 180
        case .reveal:         return 70
        case .wallInsulation: return 420
        case .ceiling:        return 260
        case .perimeter:      return 140
        case .dehumidifier:   return 160
        case .extractor:      return 110
        case .biocide:        return 25
        case .labourDay:      return 220
        }
    }

    /// Default cost-book lines seeded on first launch.
    static func defaultCostLines() -> [CostLine] {
        [
            CostLine(title: "Dehumidifier (portable)", category: .material, unit: "unit", unitPrice: 160, qty: 1),
            CostLine(title: "Anti-mould biocide", category: .material, unit: "bottle", unitPrice: 25, qty: 1),
            CostLine(title: "Window reveal insulation", category: .material, unit: "m", unitPrice: 14, qty: 0, include: false),
            CostLine(title: "Internal wall insulation board", category: .material, unit: "m²", unitPrice: 38, qty: 0, include: false),
            CostLine(title: "Bathroom/kitchen extractor fan", category: .material, unit: "unit", unitPrice: 110, qty: 0, include: false),
            CostLine(title: "Installation labour", category: .service, unit: "day", unitPrice: 220, qty: 1),
            CostLine(title: "Mould removal & treatment", category: .service, unit: "job", unitPrice: 150, qty: 0, include: false)
        ]
    }

    // MARK: - Rooms offered in onboarding

    static let onboardingRoomKinds: [RoomKind] =
        [.bathroom, .kitchen, .bedroom, .livingRoom, .cornerRoom, .nursery, .basement, .laundry]

    static func defaultName(for kind: RoomKind) -> String { kind.label }

    // MARK: - Default reminders

    static func defaultReminders(for season: Season) -> [ReminderItem] {
        var out: [ReminderItem] = [
            ReminderItem(kind: .eveningRH, hour: 21, minute: 0, weekdays: [], enabled: true),
            ReminderItem(kind: .ventilate, hour: 8, minute: 30, weekdays: [], enabled: true)
        ]
        if season == .heating {
            out.append(ReminderItem(kind: .checkCorner, hour: 18, minute: 0, weekdays: [2, 5], enabled: true))
        }
        return out
    }

    // MARK: - Sample / demo data

    static func demoRooms() -> [Room] {
        let cal = Calendar.current
        let now = Date()
        func daysAgo(_ d: Int, hour: Int = 20) -> Date {
            let base = cal.date(byAdding: .day, value: -d, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base) ?? base
        }

        // Bathroom — wet, a chronic cold corner trending toward condensation.
        var bath = Room(name: "Bathroom", kind: .bathroom)
        bath.readings = [
            Reading(date: daysAgo(6), pointLabel: "NE corner", surfaceType: .corner, airC: 22, airRH: 70, surfaceC: 14.5),
            Reading(date: daysAgo(5), pointLabel: "Window", surfaceType: .window, airC: 22, airRH: 72, surfaceC: 12.0),
            Reading(date: daysAgo(4), pointLabel: "NE corner", surfaceType: .corner, airC: 21, airRH: 74, surfaceC: 13.8),
            Reading(date: daysAgo(2), pointLabel: "NE corner", surfaceType: .corner, airC: 21, airRH: 78, surfaceC: 13.2),
            Reading(date: daysAgo(1), pointLabel: "Window", surfaceType: .window, airC: 22, airRH: 75, surfaceC: 11.5),
            Reading(date: daysAgo(0), pointLabel: "NE corner", surfaceType: .corner, airC: 21, airRH: 80, surfaceC: 12.8)
        ]
        bath.mould = [
            MouldSpot(date: daysAgo(3), pointLabel: "NE corner", surfaceType: .corner,
                      areaCm2: 120, severity: .patch, treatment: .biocide, resolved: false,
                      recheckDate: cal.date(byAdding: .day, value: 7, to: now), note: "Behind the towel rail.")
        ]

        // Bedroom — generally okay, one cool external wall behind the wardrobe.
        var bed = Room(name: "Bedroom", kind: .bedroom)
        bed.readings = [
            Reading(date: daysAgo(5), pointLabel: "Behind wardrobe", surfaceType: .behindFurniture, airC: 19, airRH: 55, surfaceC: 14.0),
            Reading(date: daysAgo(3), pointLabel: "Window", surfaceType: .window, airC: 19, airRH: 52, surfaceC: 13.0),
            Reading(date: daysAgo(1), pointLabel: "Behind wardrobe", surfaceType: .behindFurniture, airC: 19, airRH: 58, surfaceC: 13.6),
            Reading(date: daysAgo(0), pointLabel: "Wall", surfaceType: .wall, airC: 20, airRH: 50, surfaceC: 17.5)
        ]

        // Kitchen — humid while cooking, surfaces stay warm enough.
        var kitchen = Room(name: "Kitchen", kind: .kitchen)
        kitchen.readings = [
            Reading(date: daysAgo(2), pointLabel: "Window", surfaceType: .window, airC: 23, airRH: 60, surfaceC: 15.0),
            Reading(date: daysAgo(0), pointLabel: "External wall", surfaceType: .externalWall, airC: 23, airRH: 58, surfaceC: 18.0)
        ]

        return [bath, bed, kitchen]
    }

    static func demoHistory() -> [HistoryEvent] {
        let now = Date()
        let cal = Calendar.current
        func ago(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now) ?? now }
        return [
            HistoryEvent(date: ago(3), kind: .mouldLogged, text: "Logged a mould patch (120 cm²)", roomName: "Bathroom"),
            HistoryEvent(date: ago(2), kind: .dewPointFlagged, text: "Corner flagged — surface near dew point", roomName: "Bathroom"),
            HistoryEvent(date: ago(0), kind: .readingAdded, text: "Reading added at NE corner", roomName: "Bathroom")
        ]
    }
}
