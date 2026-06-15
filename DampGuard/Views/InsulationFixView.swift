import SwiftUI

struct InsulationFixView: View {
    @EnvironmentObject var store: AppStore
    @State private var roomID: UUID?

    private var config: RiskConfig { store.config }
    private var room: Room? { store.room(roomID) ?? store.rooms.first }
    private var currency: String { store.data.costBook.currencySymbol }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "square.3.layers.3d", title: "No rooms",
                                       message: "Add rooms and readings to get fix recommendations.")
                    } else {
                        roomPicker
                        if let room = room {
                            suggestionsSection(room)
                            trackedSection(room)
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Insulation & Fix", displayMode: .large)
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

    @ViewBuilder private func suggestionsSection(_ room: Room) -> some View {
        let suggestions = AdvisorEngine.suggestedFixes(for: room, config: config, currency: currency)
            .filter { sug in !room.fixes.contains { $0.title == sug.title } }
        if suggestions.isEmpty {
            Card {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.ok)
                    Text(room.fixes.isEmpty ? "No high-risk zones in \(room.name) right now." : "All suggested fixes are already on your list.")
                        .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Recommended", subtitle: "Tap to add to your plan", systemImage: "lightbulb.fill")
                ForEach(suggestions) { fix in
                    Button(action: {
                        store.addFix(to: room.id, fix)
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }) { fixRow(fix, added: false) }
                        .buttonStyle(PressableStyle())
                }
            }
        }
    }

    @ViewBuilder private func trackedSection(_ room: Room) -> some View {
        if !room.fixes.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Your fix plan", subtitle: "\(room.openFixes.count) open", systemImage: "checklist")
                ForEach(room.fixes) { fix in
                    HStack(spacing: 12) {
                        Button(action: { store.toggleFix(fix, in: room.id) }) {
                            Image(systemName: fix.done ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22)).foregroundColor(fix.done ? Theme.ok : Theme.textMuted)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(fix.title).font(Theme.semibold(14))
                                .foregroundColor(fix.done ? Theme.textMuted : Theme.textPrimary)
                                .strikethrough(fix.done)
                            Text("+\(Formatters.decimal(store.tempUnit.deltaFromC(fix.expectedMarginGainC), digits: 1))\(store.tempUnit.symbol) margin · ~\(currency)\(Formatters.int(Int(fix.estCost)))")
                                .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        }
                        Spacer()
                        Image(systemName: fix.kind.icon).foregroundColor(fix.kind.color)
                        Button(action: { store.deleteFix(fix, from: room.id) }) {
                            Image(systemName: "xmark.circle.fill").foregroundColor(Theme.textMuted)
                        }
                    }
                    .padding(Theme.Space.s + 2)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surface))
                }
            }
        }
    }

    private func fixRow(_ fix: FixItem, added: Bool) -> some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(fix.kind.color.opacity(0.16)).frame(width: 40, height: 40)
                    Image(systemName: fix.kind.icon).foregroundColor(fix.kind.color).font(.system(size: 17, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(fix.title).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                    Text(fix.detail).font(Theme.caption(12)).foregroundColor(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Pill(text: "+\(Formatters.decimal(store.tempUnit.deltaFromC(fix.expectedMarginGainC), digits: 1))\(store.tempUnit.symbol)", color: Theme.ok)
                        Pill(text: "~\(currency)\(Formatters.int(Int(fix.estCost)))", color: Theme.cyan)
                    }
                }
                Spacer()
                Image(systemName: "plus.circle.fill").foregroundColor(Theme.cyan).font(.system(size: 20))
            }
        }
    }
}
