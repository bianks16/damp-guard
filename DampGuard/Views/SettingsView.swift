import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage(DefaultsKey.themeMode) private var themeModeRaw = ThemeMode.dark.rawValue

    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var confirmReset = false
    @State private var showAddRoom = false

    private var themeMode: ThemeMode { ThemeMode(rawValue: themeModeRaw) ?? .dark }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    appearanceCard
                    unitsCard
                    riskCard
                    seasonCard
                    focusCard
                    roomsCard
                    dataCard
                    aboutCard
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Settings", displayMode: .large)
        .sheet(isPresented: $showShare) { if let url = shareURL { ShareSheet(items: [url]) } }
        .sheet(isPresented: $showAddRoom) { AddRoomSheet().environmentObject(store) }
        .alert(isPresented: $confirmReset) {
            Alert(title: Text("Reset everything?"),
                  message: Text("Deletes all rooms, readings, mould logs, photos and history. This cannot be undone."),
                  primaryButton: .destructive(Text("Reset")) {
                      store.resetAll()
                      UINotificationFeedbackGenerator().notificationOccurred(.warning)
                  },
                  secondaryButton: .cancel())
        }
    }

    // MARK: - Appearance

    private var appearanceCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Appearance", systemImage: "paintbrush.fill")
                HStack(spacing: 8) {
                    ForEach(ThemeMode.allCases) { mode in
                        ChoiceChip(title: mode.label, icon: mode.icon, selected: themeMode == mode, color: Theme.blue) {
                            themeModeRaw = mode.rawValue
                        }
                    }
                }
                Text("Changes the whole app instantly and is remembered between launches.")
                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
            }
        }
    }

    // MARK: - Units

    private var unitsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Units", systemImage: "ruler.fill")
                Text("Temperature").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                HStack(spacing: 8) {
                    ForEach(TempUnit.allCases) { u in
                        ChoiceChip(title: u.symbol, selected: store.tempUnit == u, color: Theme.cyan) { store.setTempUnit(u) }
                    }
                    Spacer()
                    Pill(text: "Humidity in % RH", color: Theme.cyan, icon: "humidity.fill")
                }
                Text("All temperatures and dew points across the app update immediately.")
                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
            }
        }
    }

    // MARK: - Risk thresholds

    private var riskCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Risk thresholds", systemImage: "slider.horizontal.3")
                HStack(spacing: 8) {
                    ForEach(RiskStrictness.allCases) { s in
                        ChoiceChip(title: s.label, selected: store.strictness == s, color: Theme.risk) { store.setStrictness(s) }
                    }
                }
                Text(store.strictness.note).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
            }
        }
    }

    // MARK: - Season

    private var seasonCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Season", systemImage: "thermometer.sun.fill")
                HStack(spacing: 8) {
                    ForEach(Season.allCases) { s in
                        ChoiceChip(title: s.label, icon: s.icon, selected: store.data.season == s, color: Theme.warm) { store.setSeason(s) }
                    }
                }
                Text(store.data.season.note).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
            }
        }
    }

    // MARK: - Focus

    private var focusCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Focus & source", systemImage: "scope")
                Text("Main concern").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(Concern.allCases) { c in
                        ChoiceChip(title: c.short, icon: c.icon, selected: store.data.concern == c, color: Theme.cyan) { store.setConcern(c) }
                    }
                }
                Text("Measure source").font(Theme.caption(12)).foregroundColor(Theme.textSecondary).padding(.top, 4)
                HStack(spacing: 8) {
                    ForEach(MeasureSource.allCases) { m in
                        ChoiceChip(title: m.label, icon: m.icon, selected: store.data.measureSource == m, color: Theme.blue) { store.setMeasureSource(m) }
                    }
                }
            }
        }
    }

    // MARK: - Rooms

    private var roomsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Rooms", subtitle: "\(store.rooms.count) monitored", systemImage: "square.grid.2x2.fill",
                              trailing: AnyView(Button(action: { showAddRoom = true }) {
                                  Image(systemName: "plus.circle.fill").foregroundColor(Theme.cyan)
                              }))
                ForEach(store.rooms) { room in
                    NavigationLink(destination: RoomDetailView(roomID: room.id)) {
                        HStack(spacing: 10) {
                            Image(systemName: room.kind.icon).foregroundColor(Theme.cyan).frame(width: 24)
                            Text(room.name).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text("\(room.readings.count) readings").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.textMuted)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(PressableStyle())
                }
                NavigationLink(destination: RemindersView()) {
                    HStack(spacing: 10) {
                        Image(systemName: "bell.fill").foregroundColor(Theme.warm).frame(width: 24)
                        Text("Reminders").font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.textMuted)
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    // MARK: - Data

    private var dataCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Backup & data", systemImage: "externaldrive.fill")
                ActionButton(title: "Export data (JSON)", systemImage: "square.and.arrow.up", kind: .secondary) {
                    if let url = store.exportFileURL() { shareURL = url; showShare = true }
                }
                if store.rooms.isEmpty {
                    ActionButton(title: "Load demo data", systemImage: "wand.and.stars", kind: .secondary) {
                        store.loadDemo()
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    }
                }
                ActionButton(title: "Reset all data", systemImage: "trash", kind: .danger) { confirmReset = true }
            }
        }
    }

    // MARK: - About

    private var aboutCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "About", systemImage: "info.circle.fill")
                HStack {
                    Text("Damp Guard").font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Text("v\(appVersion)").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                }
                Text("A dew-point and mould-risk diagnostic for your home. Enter air temperature, humidity and a surface temperature; Damp Guard computes the dew point, predicts condensation and maps mould risk.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                DisclaimerBanner()
            }
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}
