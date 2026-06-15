import SwiftUI

private struct SelectedZone: Identifiable {
    let id = UUID()
    let room: Room
    let reading: Reading
}

struct RiskZonesView: View {
    @EnvironmentObject var store: AppStore
    @State private var selected: SelectedZone?

    private var config: RiskConfig { store.config }

    private var prioritised: [(Room, Reading)] {
        store.rooms.flatMap { room in room.latestPerPoint.map { (room, $0) } }
            .sorted { $0.1.result(config: config).index > $1.1.result(config: config).index }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    legend
                    if prioritised.isEmpty {
                        EmptyStateView(icon: "flame", title: "No zones to map",
                                       message: "Add readings with surface temperatures to build the risk map.")
                    } else {
                        priorityList
                        ForEach(store.rooms.filter { !$0.latestPerPoint.isEmpty }) { room in
                            roomMapCard(room)
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Risk Zones", displayMode: .large)
        .sheet(item: $selected) { sel in ZoneDetailSheet(room: sel.room, reading: sel.reading).environmentObject(store) }
    }

    private var legend: some View {
        Card {
            HStack(spacing: 14) {
                legendDot(Theme.ok, "Dry")
                legendDot(Theme.warm, "Elevated")
                legendDot(Theme.risk, "High")
                legendDot(Theme.danger, "Condensation")
            }
            .frame(maxWidth: .infinity)
        }
    }
    private func legendDot(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) { Circle().fill(c).frame(width: 12, height: 12); Text(t).font(Theme.caption(11)).foregroundColor(Theme.textSecondary) }
    }

    private var priorityList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Priority", subtitle: "Highest risk first", systemImage: "list.number")
            ForEach(Array(prioritised.enumerated()), id: \.element.1.id) { idx, pair in
                Button(action: { selected = SelectedZone(room: pair.0, reading: pair.1) }) {
                    HStack(spacing: 12) {
                        Text("\(idx + 1)").font(Theme.mono(14)).foregroundColor(Theme.textMuted).frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(pair.0.name) · \(pair.1.pointLabel)").font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                            Text("Surface \(store.tempUnit.format(c: pair.1.surfaceC)) · dew \(store.tempUnit.format(c: pair.1.dewPointC)) · margin \(store.tempUnit.formatDelta(c: pair.1.marginC))")
                                .font(Theme.caption(11)).foregroundColor(Theme.textMuted).lineLimit(1)
                        }
                        Spacer()
                        RiskBadge(level: pair.1.level(config: config), compact: true)
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.textMuted)
                    }
                    .padding(Theme.Space.s + 2)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surface))
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private func roomMapCard(_ room: Room) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: room.name, subtitle: "Tap a zone", systemImage: room.kind.icon)
                RoomMapView(room: room, config: config, height: 190) { reading in
                    selected = SelectedZone(room: room, reading: reading)
                }
            }
        }
    }
}

// MARK: - Zone detail sheet

private struct ZoneDetailSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let room: Room
    let reading: Reading

    private var config: RiskConfig { store.config }

    var body: some View {
        let res = reading.result(config: config)
        let warmest = room.latestPerPoint.map { $0.surfaceC }.max() ?? reading.surfaceC
        let diag = AdvisorEngine.coldBridge(point: reading, warmestSurfaceC: warmest, config: config)

        return NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        Card(tint: res.level.color.opacity(0.6)) {
                            VStack(spacing: 10) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(room.name) · \(reading.pointLabel)").font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                                        Text(reading.surfaceType.label).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                                    }
                                    Spacer()
                                    RiskBadge(level: res.level)
                                }
                                HStack(spacing: 10) {
                                    StatTile(title: "Dew point", value: store.tempUnit.format(c: res.dewPointC), icon: "drop.fill", tint: Theme.cyan)
                                    StatTile(title: "Surface", value: store.tempUnit.format(c: reading.surfaceC), icon: "thermometer.snowflake", tint: Theme.blue)
                                    StatTile(title: "Margin", value: store.tempUnit.formatDelta(c: res.marginC), icon: "arrow.up.arrow.down", tint: res.marginC <= 0 ? Theme.danger : Theme.ok)
                                }
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionHeader(title: "Likely cause", systemImage: "thermometer.snowflake")
                                Text(diag.cause).font(Theme.body(13)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionHeader(title: "What to do", systemImage: "checkmark.circle.fill")
                                Text(diag.action).font(Theme.body(13)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle("Zone detail", displayMode: .inline)
            .navigationBarItems(trailing: Button("Done") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.cyan))
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
