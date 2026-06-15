import SwiftUI

private struct MouldRef: Identifiable {
    let id: UUID
    let roomID: UUID
    let spot: MouldSpot
}

struct MouldLogView: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: MouldRef?
    @State private var showAdd = false

    private var allSpots: [MouldRef] {
        store.rooms.flatMap { room in room.mould.map { MouldRef(id: $0.id, roomID: room.id, spot: $0) } }
            .sorted { (!$0.spot.resolved && $1.spot.resolved) || ($0.spot.date > $1.spot.date && $0.spot.resolved == $1.spot.resolved) }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "allergens", title: "No rooms",
                                       message: "Add a room before logging mould spots.")
                    } else if allSpots.isEmpty {
                        EmptyStateView(icon: "allergens", title: "No mould logged",
                                       message: "Record mould spots with a photo, size and treatment to track recurrence.",
                                       actionTitle: "Log Mould") { showAdd = true }
                    } else {
                        ForEach(allSpots) { ref in
                            Button(action: { editing = ref }) { spotRow(ref) }
                                .buttonStyle(PressableStyle())
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Mould Log", displayMode: .large)
        .navigationBarItems(trailing: Button(action: { showAdd = true }) { Image(systemName: "plus.circle.fill") }
                                .foregroundColor(Theme.cyan).disabled(store.rooms.isEmpty))
        .sheet(isPresented: $showAdd) { MouldEditorSheet(existing: nil, roomID: store.rooms.first?.id).environmentObject(store) }
        .sheet(item: $editing) { ref in MouldEditorSheet(existing: ref.spot, roomID: ref.roomID).environmentObject(store) }
    }

    private func spotRow(_ ref: MouldRef) -> some View {
        let spot = ref.spot
        let roomName = store.room(ref.roomID)?.name ?? "Room"
        return Card(tint: spot.resolved ? Theme.ok.opacity(0.4) : spot.severity.color.opacity(0.5)) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Theme.surfaceAlt).frame(width: 54, height: 54)
                    if let img = store.image(spot.imageID) {
                        Image(uiImage: img).resizable().scaledToFill().frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    } else {
                        Image(systemName: "allergens").foregroundColor(spot.severity.color).font(.system(size: 22))
                    }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(roomName) · \(spot.pointLabel)").font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                    HStack(spacing: 6) {
                        Pill(text: spot.severity.label, color: spot.severity.color)
                        Pill(text: "\(Int(spot.areaCm2)) cm²", color: Theme.cyan)
                    }
                    HStack(spacing: 5) {
                        Image(systemName: spot.treatment.icon).font(.system(size: 10, weight: .bold)).foregroundColor(Theme.textMuted)
                        Text(spot.treatment.label).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        if let rc = spot.recheckDate, !spot.resolved {
                            Text("· recheck \(Formatters.day(rc))").font(Theme.caption(11)).foregroundColor(Theme.warm)
                        }
                    }
                }
                Spacer()
                if spot.resolved {
                    Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.ok)
                }
            }
        }
    }
}

// MARK: - Editor

struct MouldEditorSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    let existing: MouldSpot?
    @State var roomID: UUID?

    @State private var pointLabel = ""
    @State private var surfaceType: SurfaceType = .corner
    @State private var area: Double = 50
    @State private var severity: MouldSeverity = .spotting
    @State private var treatment: Treatment = .none
    @State private var resolved = false
    @State private var hasRecheck = false
    @State private var recheckDate = Date().addingTimeInterval(7 * 86400)
    @State private var note = ""
    @State private var imageID: String?
    @State private var didInit = false

    @State private var showPicker = false
    @State private var pickerSource: ImagePicker.Source = .library
    @State private var showSourceChoice = false

    private var isEditing: Bool { existing != nil }

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        photoCard
                        roomPointCard
                        detailsCard
                        treatmentCard
                        ActionButton(title: isEditing ? "Save Changes" : "Log Mould", systemImage: "checkmark.circle.fill", kind: .cyan) { save() }
                            .disabled(roomID == nil || pointLabel.trimmingCharacters(in: .whitespaces).isEmpty)
                        if isEditing {
                            ActionButton(title: "Delete", systemImage: "trash", kind: .danger) { delete() }
                        }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle(isEditing ? "Edit Mould" : "Log Mould", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .actionSheet(isPresented: $showSourceChoice) {
            ActionSheet(title: Text("Add photo"), buttons: [
                .default(Text("Camera")) { pickerSource = .camera; showPicker = true },
                .default(Text("Photo Library")) { pickerSource = .library; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(source: pickerSource) { image in
                if let id = store.storePhoto(image) { imageID = id }
            }
        }
        .onAppear(perform: initialiseOnce)
    }

    private var photoCard: some View {
        Card {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surfaceAlt).frame(height: 160)
                    if let img = store.image(imageID) {
                        Image(uiImage: img).resizable().scaledToFill().frame(height: 160).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
                    } else {
                        VStack(spacing: 6) {
                            Image(systemName: "camera.fill").font(.system(size: 28)).foregroundColor(Theme.cyan)
                            Text("Add a photo of the spot").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                        }
                    }
                }
                HStack(spacing: 10) {
                    ActionButton(title: imageID == nil ? "Add Photo" : "Replace", systemImage: "camera", kind: .secondary) { showSourceChoice = true }
                    if imageID != nil {
                        ActionButton(title: "Remove", systemImage: "trash", kind: .ghost, fullWidth: false) {
                            imageID = nil   // old file cleaned up on save if it was attached
                        }
                    }
                }
            }
        }
    }

    private var roomPointCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Location", systemImage: "mappin.and.ellipse")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.rooms) { r in
                            ChoiceChip(title: r.name, icon: r.kind.icon, selected: roomID == r.id, color: Theme.blue) { roomID = r.id }
                        }
                    }
                }
                TextField("Point (e.g. NE corner)", text: $pointLabel)
                    .font(Theme.body(15)).foregroundColor(Theme.textPrimary).padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                Text("Surface").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SurfaceType.allCases) { t in
                            ChoiceChip(title: t.short, icon: t.icon, selected: surfaceType == t, color: Theme.blue) { surfaceType = t }
                        }
                    }
                }
            }
        }
    }

    private var detailsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Extent", systemImage: "ruler")
                LabeledSlider(title: "Area", value: $area, range: 1...2000, step: 1, unit: " cm²", tint: Theme.risk)
                Text("Severity").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                HStack(spacing: 8) {
                    ForEach(MouldSeverity.allCases) { s in
                        ChoiceChip(title: s.label, selected: severity == s, color: s.color) { severity = s }
                    }
                }
                TextField("Note (optional)", text: $note)
                    .font(Theme.body(15)).foregroundColor(Theme.textPrimary).padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            }
        }
    }

    private var treatmentCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Treatment & recheck", systemImage: "cross.case.fill")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
                    ForEach(Treatment.allCases) { t in
                        ChoiceChip(title: t.label, icon: t.icon, selected: treatment == t, color: Theme.blue) { treatment = t }
                    }
                }
                Toggle(isOn: $resolved) { Text("Resolved").font(Theme.medium(15)).foregroundColor(Theme.textPrimary) }
                    .toggleStyle(SwitchToggleStyle(tint: Theme.ok))
                Toggle(isOn: $hasRecheck.animation()) { Text("Schedule recheck reminder").font(Theme.medium(15)).foregroundColor(Theme.textPrimary) }
                    .toggleStyle(SwitchToggleStyle(tint: Theme.cyan))
                if hasRecheck {
                    DatePicker("Recheck on", selection: $recheckDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                        .font(Theme.body(14)).accentColor(Theme.cyan)
                }
            }
        }
    }

    private func initialiseOnce() {
        guard !didInit else { return }
        didInit = true
        if let e = existing {
            roomID = roomID ?? store.rooms.first?.id
            pointLabel = e.pointLabel
            surfaceType = e.surfaceType
            area = e.areaCm2
            severity = e.severity
            treatment = e.treatment
            resolved = e.resolved
            note = e.note
            imageID = e.imageID
            if let rc = e.recheckDate { hasRecheck = true; recheckDate = rc }
        } else {
            roomID = roomID ?? store.rooms.first?.id
        }
    }

    private func save() {
        guard let roomID = roomID else { return }
        var spot = existing ?? MouldSpot(pointLabel: "", surfaceType: surfaceType, areaCm2: area, severity: severity)
        spot.pointLabel = pointLabel.trimmingCharacters(in: .whitespaces)
        spot.surfaceType = surfaceType
        spot.areaCm2 = area
        spot.severity = severity
        spot.treatment = treatment
        spot.resolved = resolved
        spot.note = note
        spot.imageID = imageID
        spot.recheckDate = (hasRecheck && !resolved) ? recheckDate : nil
        if existing == nil {
            spot.date = Date()
            store.addMould(to: roomID, spot)
        } else {
            store.updateMould(spot, in: roomID)
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }

    private func delete() {
        guard let roomID = roomID, let e = existing else { return }
        store.deleteMould(e, from: roomID)
        presentationMode.wrappedValue.dismiss()
    }
}
