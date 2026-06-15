import SwiftUI

struct ColdBridgeView: View {
    @EnvironmentObject var store: AppStore
    private var config: RiskConfig { store.config }

    /// All points across rooms ranked by how cold they are relative to their room's warmest surface.
    private var candidates: [(room: Room, reading: Reading, drop: Double)] {
        var out: [(Room, Reading, Double)] = []
        for room in store.rooms {
            let pts = room.latestPerPoint
            guard let warmest = pts.map({ $0.surfaceC }).max() else { continue }
            for p in pts {
                let drop = warmest - p.surfaceC
                if drop >= 1.5 || p.level(config: config) >= .elevated {
                    out.append((room, p, drop))
                }
            }
        }
        return out.sorted { $0.2 > $1.2 }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    intro
                    if candidates.isEmpty {
                        EmptyStateView(icon: "thermometer.snowflake", title: "No cold bridges found",
                                       message: "Surfaces are reasonably even. Log readings at corners, reveals and behind furniture to scan deeper.")
                    } else {
                        ForEach(Array(candidates.enumerated()), id: \.element.reading.id) { _, c in
                            bridgeCard(c.room, c.reading)
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Cold Bridge Finder", displayMode: .large)
    }

    private var intro: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Where heat leaks", systemImage: "thermometer.snowflake")
                Text("A cold bridge is a spot that runs colder than the surfaces around it — a corner, a lintel, a window reveal or an un-insulated panel. It’s where condensation and mould start. These points are colder than the warmest surface in their room.")
                    .font(Theme.body(13)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func bridgeCard(_ room: Room, _ reading: Reading) -> some View {
        let warmest = room.latestPerPoint.map { $0.surfaceC }.max() ?? reading.surfaceC
        let diag = AdvisorEngine.coldBridge(point: reading, warmestSurfaceC: warmest, config: config)
        return Card(tint: diag.severity.color.opacity(0.4)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(room.name) · \(reading.pointLabel)").font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                        Text(reading.surfaceType.label).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                    }
                    Spacer()
                    RiskBadge(level: diag.severity, compact: true)
                }
                HStack(spacing: 10) {
                    StatTile(title: "Surface", value: store.tempUnit.format(c: reading.surfaceC), icon: "thermometer.snowflake", tint: Theme.blue)
                    StatTile(title: "vs warmest", value: store.tempUnit.formatDelta(c: reading.surfaceC - warmest), icon: "arrow.down", tint: Theme.cyan)
                    StatTile(title: "Margin", value: store.tempUnit.formatDelta(c: reading.marginC), icon: "drop.fill", tint: reading.marginC <= 0 ? Theme.danger : Theme.ok)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Likely cause").font(Theme.caption(11)).foregroundColor(Theme.cyan)
                    Text(diag.cause).font(Theme.caption(13)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("What to do").font(Theme.caption(11)).foregroundColor(Theme.ok)
                    Text(diag.action).font(Theme.caption(13)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
