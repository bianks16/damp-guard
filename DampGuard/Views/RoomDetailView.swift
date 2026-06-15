import SwiftUI

struct RoomDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let roomID: UUID

    @State private var showAddReading = false
    @State private var showAddMould = false
    @State private var showEdit = false

    private var config: RiskConfig { store.config }
    private var room: Room? { store.room(roomID) }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let room = room {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        headerCard(room)
                        actions
                        mapCard(room)
                        zonesCard(room)
                        trendCard(room)
                        mouldCard(room)
                        fixesCard(room)
                        photosCard(room)
                        readingsCard(room)
                    }
                    .padding(Theme.Space.m)
                    .padding(.bottom, 24)
                }
            } else {
                EmptyStateView(icon: "trash", title: "Room removed", message: "This room no longer exists.")
            }
        }
        .navigationBarTitle(room?.name ?? "Room", displayMode: .inline)
        .navigationBarItems(trailing: Button(action: { showEdit = true }) { Image(systemName: "slider.horizontal.3") }
                                .foregroundColor(Theme.cyan).disabled(room == nil))
        .sheet(isPresented: $showAddReading) { AddReadingView(preselectedRoomID: roomID).environmentObject(store) }
        .sheet(isPresented: $showAddMould) { MouldEditorSheet(existing: nil, roomID: roomID).environmentObject(store) }
        .sheet(isPresented: $showEdit) {
            RoomEditSheet(roomID: roomID, onDelete: { presentationMode.wrappedValue.dismiss() }).environmentObject(store)
        }
    }

    private func headerCard(_ room: Room) -> some View {
        let level = room.level(config: config)
        return Card(tint: level.color.opacity(0.5)) {
            HStack(spacing: 16) {
                RingGauge(value: room.dampIndex(config: config), level: level, size: 88, lineWidth: 10)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: room.kind.icon).foregroundColor(Theme.cyan)
                        Text(room.kind.label).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                    RiskBadge(level: level)
                    if let latest = room.latestReading {
                        Text("Dew point \(store.tempUnit.format(c: latest.dewPointC)) · target \(Int(room.targetRH))% RH")
                            .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    } else {
                        Text("No readings yet").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    }
                }
                Spacer()
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            ActionButton(title: "Add Reading", systemImage: "plus", kind: .cyan) { showAddReading = true }
            ActionButton(title: "Log Mould", systemImage: "allergens", kind: .secondary) { showAddMould = true }
        }
    }

    private func mapCard(_ room: Room) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Zone map", systemImage: "map.fill")
                RoomMapView(room: room, config: config, height: 200)
            }
        }
    }

    @ViewBuilder private func zonesCard(_ room: Room) -> some View {
        if !room.latestPerPoint.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Zones", subtitle: "Latest per point", systemImage: "circle.grid.3x3.fill")
                    ForEach(room.latestPerPoint) { p in
                        HStack(spacing: 10) {
                            Image(systemName: p.surfaceType.icon).foregroundColor(p.level(config: config).color).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.pointLabel).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                Text("Surface \(store.tempUnit.format(c: p.surfaceC)) · margin \(store.tempUnit.formatDelta(c: p.marginC)) · RH \(Int(p.surfaceRH))%")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            RiskBadge(level: p.level(config: config), compact: true)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    @ViewBuilder private func trendCard(_ room: Room) -> some View {
        let cal = Calendar.current
        let groups = Dictionary(grouping: room.readings) { cal.startOfDay(for: $0.date) }
        let series = groups.keys.sorted().map { day -> TrendPoint in
            let rs = groups[day]!
            return TrendPoint(date: day, value: rs.map { $0.airRH }.reduce(0, +) / Double(rs.count))
        }
        if series.count >= 2 {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Humidity trend", systemImage: "chart.xyaxis.line")
                    TrendChart(points: series, color: Theme.cyan, unitSuffix: "%", targetValue: room.targetRH, height: 130)
                }
            }
        }
    }

    @ViewBuilder private func mouldCard(_ room: Room) -> some View {
        if !room.mould.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Mould", subtitle: "\(room.activeMould.count) active", systemImage: "allergens")
                    ForEach(room.mould) { spot in
                        HStack(spacing: 10) {
                            if let img = store.image(spot.imageID) {
                                Image(uiImage: img).resizable().scaledToFill().frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Image(systemName: "allergens").foregroundColor(spot.severity.color).frame(width: 40, height: 40)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.surfaceAlt))
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(spot.pointLabel).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                Text("\(spot.severity.label) · \(Int(spot.areaCm2)) cm² · \(spot.treatment.label)")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            if spot.resolved { Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.ok) }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    @ViewBuilder private func fixesCard(_ room: Room) -> some View {
        if !room.fixes.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Fix plan", subtitle: "\(room.openFixes.count) open", systemImage: "checklist")
                    ForEach(room.fixes) { fix in
                        HStack(spacing: 10) {
                            Button(action: { store.toggleFix(fix, in: room.id) }) {
                                Image(systemName: fix.done ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(fix.done ? Theme.ok : Theme.textMuted).font(.system(size: 20))
                            }
                            Text(fix.title).font(Theme.semibold(14))
                                .foregroundColor(fix.done ? Theme.textMuted : Theme.textPrimary).strikethrough(fix.done)
                            Spacer()
                            Image(systemName: fix.kind.icon).foregroundColor(fix.kind.color)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
    }

    @ViewBuilder private func photosCard(_ room: Room) -> some View {
        if !room.photos.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Photos", systemImage: "photo.on.rectangle")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(room.photos) { p in
                                if let img = store.image(p.imageID) {
                                    Image(uiImage: img).resizable().scaledToFill().frame(width: 96, height: 96)
                                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
                                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private func readingsCard(_ room: Room) -> some View {
        if !room.sortedReadings.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Readings", subtitle: "\(room.readings.count) total", systemImage: "list.bullet.rectangle")
                    ForEach(room.sortedReadings.prefix(20)) { r in
                        HStack(spacing: 10) {
                            Circle().fill(r.level(config: config).color).frame(width: 10, height: 10)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(r.pointLabel) · \(store.tempUnit.format(c: r.surfaceC))").font(Theme.semibold(13)).foregroundColor(Theme.textPrimary)
                                Text("\(Formatters.dateTime(r.date)) · air \(Int(r.airRH))% · dew \(store.tempUnit.format(c: r.dewPointC))")
                                    .font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            Button(action: { store.deleteReading(r, from: room.id) }) {
                                Image(systemName: "trash").foregroundColor(Theme.textMuted).font(.system(size: 13))
                            }
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
    }
}

// MARK: - Room edit sheet

struct RoomEditSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let roomID: UUID
    var onDelete: () -> Void

    @State private var name = ""
    @State private var useCustomTarget = false
    @State private var targetRH: Double = 55
    @State private var didInit = false
    @State private var confirmDelete = false

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Name", systemImage: "textformat")
                                TextField("Room name", text: $name)
                                    .font(Theme.body(16)).foregroundColor(Theme.textPrimary).padding(10)
                                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                Toggle(isOn: $useCustomTarget.animation()) {
                                    Text("Custom target humidity").font(Theme.medium(15)).foregroundColor(Theme.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: Theme.cyan))
                                if useCustomTarget {
                                    LabeledSlider(title: "Target RH", value: $targetRH, range: 30...70, step: 1, unit: "%", tint: Theme.cyan)
                                }
                            }
                        }
                        ActionButton(title: "Save", systemImage: "checkmark.circle.fill", kind: .cyan) { save() }
                        ActionButton(title: "Delete Room", systemImage: "trash", kind: .danger) { confirmDelete = true }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle("Edit Room", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
            .alert(isPresented: $confirmDelete) {
                Alert(title: Text("Delete room?"),
                      message: Text("This removes all its readings, mould logs and photos."),
                      primaryButton: .destructive(Text("Delete")) { delete() },
                      secondaryButton: .cancel())
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !didInit, let room = store.room(roomID) else { return }
            didInit = true
            name = room.name
            if let t = room.targetRHOverride { useCustomTarget = true; targetRH = t } else { targetRH = room.kind.targetRH }
        }
    }

    private func save() {
        guard var room = store.room(roomID) else { return }
        room.name = name.trimmingCharacters(in: .whitespaces).isEmpty ? room.kind.label : name
        room.targetRHOverride = useCustomTarget ? targetRH : nil
        store.updateRoom(room)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }

    private func delete() {
        guard let room = store.room(roomID) else { return }
        store.deleteRoom(room)
        presentationMode.wrappedValue.dismiss()
        onDelete()
    }
}
