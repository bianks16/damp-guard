import SwiftUI

/// A single piece of advice rendered as a card row.
struct Advice: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let detail: String
    var tint: Color = Theme.cyan
}

enum AdvisorEngine {

    // MARK: - Ventilation Advisor

    /// Build a ventilation/drying plan for a room from its kind, the season and the latest RH.
    static func ventilationPlan(room: Room, season: Season) -> [Advice] {
        var out: [Advice] = []
        let rh = room.latestReading?.airRH
        let target = room.targetRH

        // Headline: airing schedule.
        switch season {
        case .heating:
            out.append(Advice(icon: "wind",
                              title: "Short, sharp airing",
                              detail: "Open windows wide for 5–10 min, 3–4× a day. Brief cross-draughts dump moisture without chilling the walls.",
                              tint: Theme.cyan))
        case .mild:
            out.append(Advice(icon: "wind",
                              title: "Steady cross-ventilation",
                              detail: "Keep a trickle vent or window ajar; air through fully twice a day.",
                              tint: Theme.cyan))
        case .humidSummer:
            out.append(Advice(icon: "wind",
                              title: "Ventilate when it’s drier outside",
                              detail: "Air the room in the cool morning/evening; avoid letting humid midday air in.",
                              tint: Theme.cyan))
        }

        // Wet-room extraction.
        if room.kind.isWet {
            out.append(Advice(icon: "fanblades.fill",
                              title: "Run the extractor",
                              detail: room.kind == .kitchen
                                ? "Use the cooker hood while cooking and 10 min after; keep lids on pans."
                                : "Run the bathroom fan during and 15–20 min after showering; keep the door shut.",
                              tint: Theme.blue))
        }

        // Laundry / drying.
        if room.kind == .laundry || room.kind == .bedroom || room.kind == .livingRoom {
            out.append(Advice(icon: "drop.degreesign",
                              title: "Don’t dry laundry indoors",
                              detail: "Drying clothes inside can add 2–3 L of water to the air. Use a vented space or a dehumidifier.",
                              tint: Theme.cyan))
        }

        // Target / current humidity.
        if let rh = rh {
            if rh > target {
                out.append(Advice(icon: "humidity.fill",
                                  title: "Bring RH down to \(Int(target))%",
                                  detail: "Now \(Int(rh))% — about \(Int(rh - target))% above target. Ventilation + gentle heat is the fastest fix.",
                                  tint: Theme.warm))
            } else {
                out.append(Advice(icon: "checkmark.seal.fill",
                                  title: "Humidity on target",
                                  detail: "Now \(Int(rh))%, at or below the \(Int(target))% target for this room. Keep the routine up.",
                                  tint: Theme.ok))
            }
        } else {
            out.append(Advice(icon: "plus.circle.fill",
                              title: "Add a reading",
                              detail: "Log air temperature, humidity and a surface temp to get a tailored target.",
                              tint: Theme.blue))
        }

        // Trickle supply.
        out.append(Advice(icon: "arrow.left.and.right",
                          title: "Let dry air in",
                          detail: "Crack a window in a dry room so moist air has somewhere to go — ventilation needs both an exit and a supply.",
                          tint: Theme.blue))
        return out
    }

    /// Target humidity for a room (for the gauge / advisor).
    static func targetRH(for room: Room) -> Double { room.targetRH }

    // MARK: - Cold-bridge cause inference

    struct ColdBridgeDiagnosis {
        let cause: String
        let action: String
        let severity: RiskLevel
    }

    /// Infer a probable cause for a cold point from its surface type and how far below the
    /// room's warmest surface it sits.
    static func coldBridge(point: Reading, warmestSurfaceC: Double, config: RiskConfig) -> ColdBridgeDiagnosis {
        let drop = warmestSurfaceC - point.surfaceC
        let level = point.result(config: config).level

        var cause = point.surfaceType.coldBridgeHint
        if drop >= 4 {
            cause += " It’s \(Formatters.decimal(drop, digits: 1))°C colder than the warmest surface here — a strong thermal bridge."
        } else if drop >= 2 {
            cause += " It runs \(Formatters.decimal(drop, digits: 1))°C below the warmest surface — a moderate cold spot."
        }

        let action: String
        switch point.surfaceType {
        case .window:            action = "Upgrade glazing or add thermal blinds; wipe condensation and ventilate after."
        case .windowReveal:      action = "Insulate the reveal (thin internal insulation / warm-edge detail)."
        case .corner, .externalWall, .wall:
            action = "Add internal insulation or improve external insulation; keep furniture off the wall."
        case .ceiling:           action = "Top up loft/roof insulation above this area."
        case .behindFurniture:   action = "Pull furniture 5–10 cm off the wall to let air circulate."
        case .floorWallJunction: action = "Insulate the floor perimeter / slab edge; seal draughts."
        }

        return ColdBridgeDiagnosis(cause: cause, action: action, severity: level)
    }

    // MARK: - Insulation & fix recommendations

    /// Generate fix suggestions for a room based on its worst zones. These are *suggestions*;
    /// the user adds the ones they want to the room's tracked fixes.
    static func suggestedFixes(for room: Room, config: RiskConfig, currency: String) -> [FixItem] {
        var out: [FixItem] = []
        let worstPoints = room.latestPerPoint.filter { $0.result(config: config).level >= .elevated }
        guard !worstPoints.isEmpty else { return [] }

        var seenKinds = Set<FixKind>()
        func add(_ kind: FixKind, _ title: String, _ detail: String, gain: Double, cost: Double) {
            guard !seenKinds.contains(kind) else { return }
            seenKinds.insert(kind)
            out.append(FixItem(kind: kind, title: title, detail: detail,
                               expectedMarginGainC: gain, estCost: cost))
        }

        for p in worstPoints {
            switch p.surfaceType {
            case .window:
                add(.warmReveal, "Thermal blind / secondary glazing",
                    "Cuts heat loss at the coldest glass so it stays above the dew point.",
                    gain: 2.5, cost: Presets.cost(.window))
            case .windowReveal:
                add(.warmReveal, "Insulate the window reveal",
                    "A warm reveal removes the thin cold strip around the frame.",
                    gain: 2.0, cost: Presets.cost(.reveal))
            case .corner, .externalWall, .wall:
                add(.insulation, "Insulate the cold wall/corner",
                    "Internal insulation lifts the inside surface temperature well clear of the dew point.",
                    gain: 4.0, cost: Presets.cost(.wallInsulation))
            case .ceiling:
                add(.insulation, "Top up ceiling insulation",
                    "More loft insulation warms the ceiling surface below.",
                    gain: 3.0, cost: Presets.cost(.ceiling))
            case .behindFurniture:
                add(.coldBridge, "Improve air movement",
                    "Move furniture off the wall and add a vent gap; cheap and immediate.",
                    gain: 1.0, cost: 0)
            case .floorWallJunction:
                add(.coldBridge, "Insulate the floor perimeter",
                    "Treats the slab-edge cold bridge at the floor–wall junction.",
                    gain: 2.0, cost: Presets.cost(.perimeter))
            }
        }

        // Always-relevant supporting measures.
        add(.dehumidifier, "Use a dehumidifier",
            "Pulls moisture from the air, lowering both room RH and the dew point itself.",
            gain: 1.5, cost: Presets.cost(.dehumidifier))
        add(.ventilation, "Improve ventilation",
            "Better airing/extraction lowers humidity so the dew point drops below your surfaces.",
            gain: 1.0, cost: Presets.cost(.extractor))
        return out
    }
}
