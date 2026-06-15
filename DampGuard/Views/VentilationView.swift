import SwiftUI

struct VentilationView: View {
    @EnvironmentObject var store: AppStore
    @State private var roomID: UUID?

    private var room: Room? { store.room(roomID) ?? store.rooms.first }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "wind", title: "No rooms",
                                       message: "Add a room to get a tailored ventilation and humidity plan.")
                    } else {
                        roomPicker
                        if let room = room {
                            humidityCard(room)
                            ForEach(AdvisorEngine.ventilationPlan(room: room, season: store.data.season)) { advice in
                                adviceCard(advice)
                            }
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Ventilation", displayMode: .large)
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

    private func humidityCard(_ room: Room) -> some View {
        let current = room.latestReading?.airRH
        let target = room.targetRH
        return Card(tint: Theme.cyan.opacity(0.4)) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Humidity target", subtitle: room.name, systemImage: "humidity.fill")
                HStack(spacing: 16) {
                    VStack(spacing: 2) {
                        Text("TARGET").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                        Text("\(Int(target))%").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(Theme.ok)
                    }
                    VStack(spacing: 2) {
                        Text("NOW").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                        Text(current != nil ? "\(Int(current!))%" : "—")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundColor(current != nil && current! > target ? Theme.warm : Theme.cyan)
                    }
                    Spacer()
                }
                // Bar
                GeometryReader { geo in
                    let w = geo.size.width
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.bgDepth).frame(height: 14)
                        if let current = current {
                            Capsule().fill(current > target ? Theme.warm : Theme.cyan)
                                .frame(width: max(14, w * CGFloat(min(current, 100) / 100)), height: 14)
                        }
                        // Target marker
                        Rectangle().fill(Theme.ok).frame(width: 3, height: 22)
                            .offset(x: w * CGFloat(target / 100) - 1.5)
                    }
                }
                .frame(height: 22)
                if let current = current, current > target {
                    Text("About \(Int(current - target))% above target — ventilation plus gentle heat is the quickest way down.")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func adviceCard(_ advice: Advice) -> some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(advice.tint.opacity(0.16)).frame(width: 40, height: 40)
                    Image(systemName: advice.icon).foregroundColor(advice.tint).font(.system(size: 17, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(advice.title).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                    Text(advice.detail).font(Theme.caption(13)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
