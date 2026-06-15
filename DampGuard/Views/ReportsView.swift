import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var store: AppStore
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var generating = false

    private var config: RiskConfig { store.config }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    summaryCard
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "doc.text", title: "Nothing to report yet",
                                       message: "Add rooms and readings, then export a full damp report as PDF.")
                    } else {
                        ForEach(store.rooms) { room in roomPreview(room) }
                        ActionButton(title: generating ? "Preparing…" : "Export PDF", systemImage: "square.and.arrow.up", kind: .cyan) {
                            export()
                        }
                        .disabled(generating)
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Reports", displayMode: .large)
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private var summaryCard: some View {
        let worst = store.worstRoom
        return Card(tint: Theme.blue.opacity(0.4)) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Damp report", subtitle: Formatters.date(Date()), systemImage: "doc.text.fill")
                HStack(spacing: 10) {
                    StatTile(title: "Rooms", value: "\(store.rooms.count)", icon: "square.grid.2x2.fill", tint: Theme.blue)
                    StatTile(title: "Readings", value: "\(store.totalReadings)", icon: "list.bullet", tint: Theme.cyan)
                    StatTile(title: "Mould", value: "\(store.totalActiveMould)", icon: "allergens", tint: store.totalActiveMould == 0 ? Theme.ok : Theme.danger)
                }
                if let worst = worst, worst.dampIndex(config: config) > 0 {
                    Text("Worst room: \(worst.name) — \(worst.level(config: config).label) (index \(worst.dampIndex(config: config))/100).")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private func roomPreview(_ room: Room) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: room.kind.icon).foregroundColor(Theme.cyan)
                    Text(room.name).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    RiskBadge(level: room.level(config: config), compact: true)
                }
                if room.latestPerPoint.isEmpty {
                    Text("No readings.").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                } else {
                    ForEach(room.latestPerPoint.prefix(4)) { p in
                        Text("• \(p.pointLabel): surface \(store.tempUnit.format(c: p.surfaceC)), dew \(store.tempUnit.format(c: p.dewPointC)), margin \(store.tempUnit.formatDelta(c: p.marginC))")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                }
                if !room.activeMould.isEmpty {
                    Text("Mould: \(room.activeMould.count) active spot\(room.activeMould.count == 1 ? "" : "s").")
                        .font(Theme.caption(11)).foregroundColor(Theme.danger)
                }
            }
        }
    }

    private func export() {
        generating = true
        DispatchQueue.global(qos: .userInitiated).async {
            let url = PDFReport.render(rooms: store.rooms, config: config, tempUnit: store.tempUnit,
                                       concern: store.data.concern, season: store.data.season)
            DispatchQueue.main.async {
                generating = false
                if let url = url {
                    shareURL = url
                    showShare = true
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
            }
        }
    }
}
