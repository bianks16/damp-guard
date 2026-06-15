import SwiftUI

struct DampMapView: View {
    @EnvironmentObject var store: AppStore
    @Binding var showAddReading: Bool
    @State private var showAddRoom = false

    private var config: RiskConfig { store.config }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    summaryCard
                    quickActions
                    roomsHeader
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "house",
                                       title: "No rooms yet",
                                       message: "Add a room to start mapping damp zones and dew points.",
                                       actionTitle: "Add Room") { showAddRoom = true }
                    } else {
                        ForEach(store.rooms) { room in
                            NavigationLink(destination: RoomDetailView(roomID: room.id)) {
                                RoomCard(room: room, config: config)
                            }
                            .buttonStyle(PressableStyle())
                        }
                        problemZones
                    }
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Damp Map", displayMode: .large)
        .navigationBarItems(trailing: HStack(spacing: 18) {
            Button(action: { showAddRoom = true }) { Image(systemName: "plus.square.on.square") }
            Button(action: { showAddReading = true }) { Image(systemName: "plus.circle.fill") }
        }.foregroundColor(Theme.cyan))
        .sheet(isPresented: $showAddRoom) { AddRoomSheet().environmentObject(store) }
    }

    // MARK: - Summary

    private var summaryCard: some View {
        let latest = store.latestReadingOverall
        let worst = store.worstZone()
        return Card(tint: Theme.cyan.opacity(0.4)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: store.data.concern.icon).foregroundColor(Theme.cyan)
                    Text(store.data.concern.short).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Pill(text: store.data.season.label, color: Theme.warm, icon: store.data.season.icon)
                }
                Text(store.data.concern.focusTip)
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    StatTile(title: "Air humidity",
                             value: latest != nil ? "\(Int(latest!.airRH))" : "—", unit: "%",
                             icon: "humidity.fill", tint: Theme.cyan)
                    StatTile(title: "Dew point",
                             value: latest != nil ? store.tempUnit.format(c: latest!.dewPointC, digits: 1) : "—",
                             icon: "drop.fill", tint: Theme.blue)
                    StatTile(title: "Worst zone",
                             value: worst != nil ? worst!.reading.level(config: config).short : "—",
                             icon: "exclamationmark.triangle.fill",
                             tint: worst?.reading.level(config: config).color ?? Theme.ok)
                }
                if let worst = worst {
                    Text("Worst: \(worst.room.name) · \(worst.reading.pointLabel) — surface \(store.tempUnit.format(c: worst.reading.surfaceC)), dew point \(store.tempUnit.format(c: worst.reading.dewPointC)).")
                        .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            ActionButton(title: "Add Reading", systemImage: "plus", kind: .cyan) { showAddReading = true }
            NavigationLink(destination: DewPointView()) {
                quickTile("Dew Point", "drop.fill", Theme.blue)
            }
            NavigationLink(destination: RiskZonesView()) {
                quickTile("Risk Zones", "flame.fill", Theme.risk)
            }
        }
    }

    private func quickTile(_ title: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(color)
            Text(title).font(Theme.caption(11)).foregroundColor(Theme.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
    }

    private var roomsHeader: some View {
        SectionHeader(title: "Rooms", subtitle: "Tap a room for detail", systemImage: "square.grid.2x2.fill")
    }

    private var problemZones: some View {
        let zones = store.rooms.flatMap { room in
            room.latestPerPoint
                .filter { $0.level(config: config) >= .elevated }
                .map { (room, $0) }
        }.sorted { $0.1.result(config: config).index > $1.1.result(config: config).index }

        return Group {
            if !zones.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Problem zones", subtitle: "\(zones.count) flagged", systemImage: "exclamationmark.triangle.fill")
                    ForEach(Array(zones.prefix(6)), id: \.1.id) { pair in
                        HStack(spacing: 10) {
                            Image(systemName: pair.1.surfaceType.icon).foregroundColor(pair.1.level(config: config).color)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(pair.0.name) · \(pair.1.pointLabel)").font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                Text("Margin \(store.tempUnit.formatDelta(c: pair.1.marginC)) · Surface RH \(Int(pair.1.surfaceRH))%")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            RiskBadge(level: pair.1.level(config: config), compact: true)
                        }
                        .padding(Theme.Space.s + 2)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surface))
                    }
                }
            }
        }
    }
}

// MARK: - Room card

private struct RoomCard: View {
    let room: Room
    let config: RiskConfig
    @EnvironmentObject var store: AppStore

    var body: some View {
        let level = room.level(config: config)
        let idx = room.dampIndex(config: config)
        return Card(tint: level.color.opacity(0.35)) {
            HStack(spacing: 14) {
                RingGauge(value: idx, level: level, size: 64, lineWidth: 8)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Image(systemName: room.kind.icon).font(.system(size: 13, weight: .bold)).foregroundColor(Theme.cyan)
                        Text(room.name).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    }
                    if let worst = room.worstReading(config: config) {
                        Text("Worst: \(worst.pointLabel) — \(store.tempUnit.formatDelta(c: worst.marginC)) margin")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).lineLimit(1)
                    } else {
                        Text("No readings yet").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    }
                    HStack(spacing: 6) {
                        RiskBadge(level: level, compact: true)
                        if room.activeMould.count > 0 {
                            Pill(text: "\(room.activeMould.count) mould", color: Theme.danger, icon: "allergens")
                        }
                        if room.openFixes.count > 0 {
                            Pill(text: "\(room.openFixes.count) fix", color: Theme.blue, icon: "wrench.and.screwdriver.fill")
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.textMuted)
            }
        }
    }
}

// MARK: - Add room sheet (shared)

struct AddRoomSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    @State private var name = ""
    @State private var kind: RoomKind = .bathroom

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Room type", systemImage: "square.grid.2x2.fill")
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                                    ForEach(RoomKind.allCases) { k in
                                        ChoiceChip(title: k.label, icon: k.icon, selected: kind == k, color: Theme.blue) {
                                            kind = k
                                            if name.isEmpty { name = k.label }
                                        }
                                    }
                                }
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionHeader(title: "Name", systemImage: "textformat")
                                TextField(kind.label, text: $name)
                                    .font(Theme.body(16)).foregroundColor(Theme.textPrimary)
                                    .padding(10)
                                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                Text("Target humidity for a \(kind.label.lowercased()): \(Int(kind.targetRH))% RH")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                        }
                        ActionButton(title: "Add Room", systemImage: "plus.circle.fill", kind: .primary) {
                            store.addRoom(name: name, kind: kind)
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle("Add Room", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                                    .foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
