import SwiftUI

struct HealthCheckView: View {
    @EnvironmentObject var store: AppStore
    private var config: RiskConfig { store.config }

    private var worstIndex: Int { store.rooms.map { $0.dampIndex(config: config) }.max() ?? 0 }
    private var worstLevel: RiskLevel { DewPointEngine.level(forIndex: worstIndex) }

    private var criticalZones: [(Room, Reading)] {
        store.rooms.flatMap { room in
            room.latestPerPoint.filter { $0.level(config: config) >= .high }.map { (room, $0) }
        }.sorted { $0.1.result(config: config).index > $1.1.result(config: config).index }
    }

    private var actionPlan: [FixItem] {
        var byTitle: [String: FixItem] = [:]
        for room in store.rooms {
            for fix in AdvisorEngine.suggestedFixes(for: room, config: config, currency: store.data.costBook.currencySymbol) {
                if byTitle[fix.title] == nil { byTitle[fix.title] = fix }
            }
        }
        return Array(byTitle.values).sorted { $0.expectedMarginGainC > $1.expectedMarginGainC }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "stethoscope", title: "No data",
                                       message: "Add rooms and readings to get a home-health overview.")
                    } else {
                        headline
                        statsRow
                        chronicCard
                        criticalCard
                        planCard
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Health Check", displayMode: .large)
    }

    private var headline: some View {
        Card(tint: worstLevel.color.opacity(0.5)) {
            HStack(spacing: 18) {
                RingGauge(value: worstIndex, level: worstLevel, size: 96, lineWidth: 11)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Home microclimate").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    Text(verdictText).font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let worst = store.worstRoom, worstIndex > 0 {
                        Text("Worst room: \(worst.name)").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer()
            }
        }
    }

    private var verdictText: String {
        switch worstLevel {
        case .safe:         return "Healthy and dry."
        case .moderate:     return "Mostly fine — keep monitoring."
        case .elevated:     return "Watch your cold surfaces."
        case .high:         return "Mould-prone zones need action."
        case .condensation: return "Active condensation — act now."
        }
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            StatTile(title: "Rooms", value: "\(store.rooms.count)", icon: "square.grid.2x2.fill", tint: Theme.blue)
            StatTile(title: "Critical zones", value: "\(criticalZones.count)", icon: "flame.fill", tint: criticalZones.isEmpty ? Theme.ok : Theme.risk)
            StatTile(title: "Active mould", value: "\(store.totalActiveMould)", icon: "allergens", tint: store.totalActiveMould == 0 ? Theme.ok : Theme.danger)
        }
    }

    @ViewBuilder private var chronicCard: some View {
        let chronic = store.chronicRooms()
        if !chronic.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Chronic damp", subtitle: "Recurring over several days", systemImage: "calendar.badge.exclamationmark")
                    ForEach(chronic, id: \.room.id) { item in
                        HStack {
                            Image(systemName: item.room.kind.icon).foregroundColor(Theme.risk).frame(width: 24)
                            Text(item.room.name).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Pill(text: "\(item.streak) day streak", color: Theme.risk, icon: "flame.fill")
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var criticalCard: some View {
        if criticalZones.isEmpty {
            Card(tint: Theme.ok.opacity(0.4)) {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.ok)
                    Text("No critical zones right now. Keep up the ventilation routine.").font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                }
            }
        } else {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Critical zones", subtitle: "High mould risk or condensation", systemImage: "flame.fill")
                    ForEach(Array(criticalZones.prefix(6)), id: \.1.id) { pair in
                        HStack(spacing: 10) {
                            Image(systemName: pair.1.surfaceType.icon).foregroundColor(pair.1.level(config: config).color).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(pair.0.name) · \(pair.1.pointLabel)").font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                Text("Surface \(store.tempUnit.format(c: pair.1.surfaceC)) · dew \(store.tempUnit.format(c: pair.1.dewPointC))")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            RiskBadge(level: pair.1.level(config: config), compact: true)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var planCard: some View {
        if !actionPlan.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Action plan", subtitle: "Biggest impact first", systemImage: "list.star")
                    ForEach(Array(actionPlan.prefix(5))) { fix in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: fix.kind.icon).foregroundColor(fix.kind.color).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(fix.title).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                Text(fix.detail).font(Theme.caption(12)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            Pill(text: "+\(Formatters.decimal(store.tempUnit.deltaFromC(fix.expectedMarginGainC), digits: 1))\(store.tempUnit.symbol)", color: Theme.ok)
                        }
                    }
                }
            }
        }
    }
}
