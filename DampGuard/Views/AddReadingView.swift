import SwiftUI

struct AddReadingView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    var preselectedRoomID: UUID?

    @State private var roomID: UUID?
    @State private var pointLabel: String = ""
    @State private var surfaceType: SurfaceType = .corner
    @State private var airDisplay: Double = 21
    @State private var rh: Double = 55
    @State private var surfaceDisplay: Double = 14
    @State private var date = Date()
    @State private var note = ""
    @State private var didInit = false

    private var unit: TempUnit { store.tempUnit }
    private var airC: Double { unit.toC(airDisplay) }
    private var surfaceC: Double { unit.toC(surfaceDisplay) }
    private var result: DampResult {
        DewPointEngine.evaluate(airC: airC, airRH: rh, surfaceC: surfaceC, marginOffset: store.config.marginOffset)
    }
    private var canSave: Bool { roomID != nil && !trimmedLabel.isEmpty }
    private var trimmedLabel: String { pointLabel.trimmingCharacters(in: .whitespaces) }

    private let pointPresets: [(String, SurfaceType)] = [
        ("Window", .window), ("Reveal", .windowReveal), ("NE corner", .corner),
        ("Cold wall", .externalWall), ("Behind furniture", .behindFurniture),
        ("Ceiling", .ceiling), ("Floor join", .floorWallJunction)
    ]

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                if store.rooms.isEmpty {
                    EmptyStateView(icon: "house", title: "No rooms yet",
                                   message: "Add a room in the Damp Map tab first, then log readings here.")
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: Theme.Space.m) {
                            livePreview
                            roomSection
                            pointSection
                            valuesSection
                            timeSection
                            ActionButton(title: "Save Reading", systemImage: "checkmark.circle.fill", kind: .cyan) {
                                save()
                            }
                            .disabled(!canSave)
                            .opacity(canSave ? 1 : 0.5)
                            DisclaimerBanner()
                        }
                        .padding(Theme.Space.m)
                        .padding(.bottom, 30)
                    }
                }
            }
            .navigationBarTitle("Add Reading", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { dismiss() }
                                    .foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear(perform: initialiseOnce)
    }

    // MARK: - Live preview

    private var livePreview: some View {
        Card(tint: result.level.color.opacity(0.6)) {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dew point").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                        Text(unit.format(c: result.dewPointC))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.cyan)
                    }
                    Spacer()
                    RiskBadge(level: result.level)
                }
                HStack(spacing: 10) {
                    StatTile(title: "Surface", value: unit.format(c: surfaceC), icon: "thermometer.snowflake", tint: Theme.blue)
                    StatTile(title: "Margin", value: unit.formatDelta(c: result.marginC), icon: "arrow.up.arrow.down", tint: result.marginC <= 0 ? Theme.danger : Theme.ok)
                    StatTile(title: "Surface RH", value: "\(Int(result.surfaceRH))%", icon: "humidity.fill", tint: result.surfaceRH >= 80 ? Theme.risk : Theme.cyan)
                }
                Text(result.level.verdict)
                    .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Sections

    private var roomSection: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Room", systemImage: "house.fill")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.rooms) { room in
                            ChoiceChip(title: room.name, icon: room.kind.icon,
                                       selected: roomID == room.id, color: Theme.blue) {
                                roomID = room.id
                            }
                        }
                    }
                }
            }
        }
    }

    private var pointSection: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Measurement point", systemImage: "mappin.and.ellipse")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(pointPresets, id: \.0) { preset in
                            ChoiceChip(title: preset.0, selected: pointLabel == preset.0, color: Theme.cyan) {
                                pointLabel = preset.0
                                surfaceType = preset.1
                            }
                        }
                    }
                }
                TextField("Point name (e.g. NE corner)", text: $pointLabel)
                    .font(Theme.body(15)).foregroundColor(Theme.textPrimary)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))

                Text("Surface type").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SurfaceType.allCases) { t in
                            ChoiceChip(title: t.short, icon: t.icon, selected: surfaceType == t, color: Theme.blue) {
                                surfaceType = t
                            }
                        }
                    }
                }
            }
        }
    }

    private var valuesSection: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Measurements", systemImage: "gauge.medium")
                HStack(spacing: 12) {
                    NumberField(title: "Air temperature", unit: unit.symbol, value: $airDisplay,
                                range: unit == .celsius ? -10...45 : 14...113, step: unit == .celsius ? 0.5 : 1, tint: Theme.blue)
                    NumberField(title: "Surface temp", unit: unit.symbol, value: $surfaceDisplay,
                                range: unit == .celsius ? -20...45 : -4...113, step: unit == .celsius ? 0.5 : 1, tint: Theme.cyan)
                }
                LabeledSlider(title: "Air humidity", value: $rh, range: 0...100, step: 1, unit: "%", tint: Theme.cyan)
                if !store.data.measureSource.measuresSurface {
                    Text("Tip: \(store.data.measureSource.precisionNote)")
                        .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var timeSection: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "When & notes", systemImage: "clock")
                DatePicker("Time", selection: $date)
                    .font(Theme.body(14)).accentColor(Theme.cyan)
                TextField("Optional note", text: $note)
                    .font(Theme.body(15)).foregroundColor(Theme.textPrimary)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            }
        }
    }

    // MARK: - Actions

    private func initialiseOnce() {
        guard !didInit else { return }
        didInit = true
        roomID = preselectedRoomID ?? store.rooms.first?.id
        airDisplay = round2(unit.fromC(21))
        surfaceDisplay = round2(unit.fromC(14))
    }

    private func round2(_ v: Double) -> Double { (v * 2).rounded() / 2 }

    private func save() {
        guard let roomID = roomID, canSave else { return }
        let reading = Reading(date: date, pointLabel: trimmedLabel, surfaceType: surfaceType,
                              airC: airC, airRH: rh, surfaceC: surfaceC, note: note)
        store.addReading(to: roomID, reading)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }

    private func dismiss() { presentationMode.wrappedValue.dismiss() }
}
