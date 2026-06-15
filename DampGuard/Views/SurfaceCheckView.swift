import SwiftUI

struct SurfaceCheckView: View {
    @EnvironmentObject var store: AppStore
    @State private var roomID: UUID?
    @State private var showAdd = false

    private var config: RiskConfig { store.config }
    private var room: Room? { store.room(roomID) ?? store.rooms.first }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "thermometer.snowflake", title: "No rooms",
                                       message: "Add a room and surface readings to scan for the coldest spots.")
                    } else {
                        roomPicker
                        if let room = room { content(room) }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Surface Check", displayMode: .large)
        .navigationBarItems(trailing: Button(action: { showAdd = true }) { Image(systemName: "plus.circle.fill") }
                                .foregroundColor(Theme.cyan).disabled(store.rooms.isEmpty))
        .sheet(isPresented: $showAdd) { AddReadingView(preselectedRoomID: room?.id).environmentObject(store) }
        .onAppear { if roomID == nil { roomID = store.rooms.first?.id } }
    }

    private var roomPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.rooms) { r in
                    ChoiceChip(title: r.name, icon: r.kind.icon, selected: room?.id == r.id, color: Theme.blue) { roomID = r.id }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    @ViewBuilder private func content(_ room: Room) -> some View {
        let points = room.latestPerPoint   // already sorted coldest-first
        if points.isEmpty {
            EmptyStateView(icon: "thermometer.medium", title: "No surface readings",
                           message: "Tap + to log surface temperatures at corners, reveals and behind furniture.",
                           actionTitle: "Add Reading") { showAdd = true }
        } else {
            // Coldest point highlight
            if let coldest = points.first {
                Card(tint: Theme.cyan.opacity(0.5)) {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Coldest point", subtitle: "Most likely cold bridge", systemImage: "snowflake")
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(coldest.pointLabel).font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
                                Text(coldest.surfaceType.label).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            Text(store.tempUnit.format(c: coldest.surfaceC, digits: 1))
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundColor(Theme.cyan)
                        }
                        let warmest = points.map { $0.surfaceC }.max() ?? coldest.surfaceC
                        Text("It’s \(store.tempUnit.formatDelta(c: coldest.surfaceC - warmest)) vs the warmest surface (\(store.tempUnit.format(c: warmest))). Dew point now \(store.tempUnit.format(c: coldest.dewPointC)).")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                        RiskBadge(level: coldest.level(config: config))
                    }
                }
            }
            // Ranked list
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Surfaces, coldest first", systemImage: "list.bullet")
                    ForEach(points) { p in
                        HStack(spacing: 12) {
                            Image(systemName: p.surfaceType.icon).foregroundColor(p.level(config: config).color).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.pointLabel).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                Text("Margin \(store.tempUnit.formatDelta(c: p.marginC)) · \(Formatters.dateTime(p.date))")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            Text(store.tempUnit.format(c: p.surfaceC, digits: 1)).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                        }
                        .padding(.vertical, 6)
                        if p.id != points.last?.id { Divider().background(Theme.divider) }
                    }
                }
            }
        }
    }
}
