import SwiftUI

struct TrendGraphView: View {
    @EnvironmentObject var store: AppStore
    @State private var roomID: UUID?
    @State private var rangeDays = 30

    private var config: RiskConfig { store.config }
    private var room: Room? { store.room(roomID) ?? store.rooms.first }
    private let ranges: [(String, Int)] = [("7d", 7), ("30d", 30), ("All", 3650)]

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "chart.xyaxis.line", title: "No data",
                                       message: "Add rooms and readings to see humidity and dew-point trends.")
                    } else {
                        controls
                        if let room = room { content(room) }
                    }
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Trend", displayMode: .large)
        .onAppear { if roomID == nil { roomID = store.rooms.first?.id } }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.rooms) { r in
                        ChoiceChip(title: r.name, icon: r.kind.icon, selected: room?.id == r.id, color: Theme.blue) { roomID = r.id }
                    }
                }
            }
            HStack(spacing: 8) {
                ForEach(ranges, id: \.1) { label, days in
                    ChoiceChip(title: label, selected: rangeDays == days, color: Theme.cyan) { rangeDays = days }
                }
                Spacer()
            }
        }
    }

    @ViewBuilder private func content(_ room: Room) -> some View {
        let daily = dailySeries(room)
        if daily.isEmpty {
            EmptyStateView(icon: "chart.xyaxis.line", title: "No readings in range",
                           message: "Log a few readings over several days to build the trend.")
        } else {
            // Chronic callout
            let streak = room.riskStreakDays(config: config)
            if streak >= 2 {
                Card(tint: Theme.risk.opacity(0.5)) {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Theme.risk)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Chronic damp — \(streak) day streak").font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                            Text("This room has been flagged on \(streak) consecutive days. Treat the cold bridge, not just the symptom.")
                                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Air humidity", subtitle: "Daily average · target \(Int(room.targetRH))%", systemImage: "humidity.fill")
                    TrendChart(points: daily.map { TrendPoint(date: $0.date, value: $0.rh) },
                               color: Theme.cyan, unitSuffix: "%", targetValue: room.targetRH, height: 150)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Dew point", subtitle: "Daily average (\(store.tempUnit.symbol))", systemImage: "drop.fill")
                    TrendChart(points: daily.map { TrendPoint(date: $0.date, value: store.tempUnit.fromC($0.dew)) },
                               color: Theme.blue, unitSuffix: store.tempUnit.symbol, height: 150)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Coldest surface margin", subtitle: "Lower = closer to condensation", systemImage: "thermometer.snowflake")
                    TrendChart(points: daily.map { TrendPoint(date: $0.date, value: store.tempUnit.deltaFromC($0.margin)) },
                               color: Theme.risk, unitSuffix: store.tempUnit.symbol, targetValue: 0, height: 150)
                }
            }
        }
    }

    private struct DayStat { let date: Date; let rh: Double; let dew: Double; let margin: Double }

    private func dailySeries(_ room: Room) -> [DayStat] {
        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -rangeDays, to: Date()) ?? .distantPast
        let inRange = room.readings.filter { $0.date >= cutoff }
        let groups = Dictionary(grouping: inRange) { cal.startOfDay(for: $0.date) }
        return groups.keys.sorted().map { day in
            let rs = groups[day]!
            let rh = rs.map { $0.airRH }.reduce(0, +) / Double(rs.count)
            let dew = rs.map { $0.dewPointC }.reduce(0, +) / Double(rs.count)
            let margin = rs.map { $0.marginC }.min() ?? 0   // worst (lowest) margin of the day
            return DayStat(date: day, rh: rh, dew: dew, margin: margin)
        }
    }
}
