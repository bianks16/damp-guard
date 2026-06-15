import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    let onComplete: () -> Void

    @State private var page = 0
    @State private var concern: Concern = .condensation
    @State private var selectedRooms: Set<RoomKind> = [.bathroom, .bedroom]
    @State private var source: MeasureSource = .hygrometer
    @State private var season: Season = .heating

    private let pageCount = 4

    var body: some View {
        ZStack {
            GlassBackground()

            VStack(spacing: 0) {
                // Top bar: Skip
                HStack {
                    Text("\(page + 1)/\(pageCount)")
                        .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Theme.medium(15))
                        .foregroundColor(Theme.textSecondary)
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.top, Theme.Space.m)

                // Pages
                ZStack {
                    pageContent
                        .id(page)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<pageCount, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? Theme.cyan : Theme.stroke)
                            .frame(width: i == page ? 26 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: page)
                    }
                }
                .padding(.vertical, 14)

                // Buttons
                HStack(spacing: 12) {
                    if page > 0 {
                        ActionButton(title: "Back", systemImage: "chevron.left", kind: .secondary, fullWidth: false) {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page -= 1 }
                        }
                    }
                    ActionButton(title: primaryTitle,
                                 systemImage: page == pageCount - 1 ? "checkmark.circle.fill" : "arrow.right",
                                 kind: page == pageCount - 1 ? .cyan : .primary) {
                        advance()
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
    }

    @ViewBuilder private var pageContent: some View {
        switch page {
        case 0: ConcernPage(selection: $concern)
        case 1: RoomsPage(selected: $selectedRooms)
        case 2: SourcePage(selection: $source)
        default: SeasonPage(selection: $season)
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Concern"
        case 1: return "Add Rooms"
        case 2: return "Set Source"
        default: return "Start Monitoring"
        }
    }

    private func advance() {
        if page < pageCount - 1 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        var kinds = Array(selectedRooms)
        if kinds.isEmpty { kinds = [.bathroom] }
        // Keep a stable, sensible order.
        kinds.sort { RoomKind.allCases.firstIndex(of: $0)! < RoomKind.allCases.firstIndex(of: $1)! }
        store.setupFromOnboarding(concern: concern, source: source, season: season, roomKinds: kinds)
        onComplete()
    }
}

// MARK: - Shared header

private struct OnboardHeader: View {
    let icon: String
    let title: String
    let subtitle: String
    var tint: Color = Theme.cyan
    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(tint.opacity(0.16)).frame(width: 70, height: 70)
                Image(systemName: icon).font(.system(size: 30, weight: .bold)).foregroundColor(tint)
            }
            Text(title).font(Theme.title(26)).foregroundColor(Theme.textPrimary)
            Text(subtitle).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Theme.Space.l)
        }
    }
}

// MARK: - Particle burst (tap interaction)

private struct BurstView: View {
    @State private var go = false
    var color: Color = Theme.cyan
    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { i in
                let angle = Double(i) / 10.0 * 2 * .pi
                Circle().fill(color).frame(width: 7, height: 7)
                    .offset(x: go ? CGFloat(cos(angle)) * 58 : 0,
                            y: go ? CGFloat(sin(angle)) * 58 : 0)
                    .opacity(go ? 0 : 1)
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.65)) { go = true } }
    }
}

// MARK: - O1 Concern (tap-to-burst)

private struct ConcernPage: View {
    @Binding var selection: Concern
    @State private var burstKey = 0
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(spacing: 18) {
            OnboardHeader(icon: "drop.fill", title: "What worries you?",
                          subtitle: "We tailor the home screen and tips to your main concern. Tap a card.")
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Concern.allCases) { item in
                    let active = item == selection
                    ZStack {
                        VStack(spacing: 10) {
                            Image(systemName: item.icon)
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(active ? .white : Theme.cyan)
                            Text(item.label)
                                .font(Theme.semibold(13)).multilineTextAlignment(.center)
                                .foregroundColor(active ? .white : Theme.textPrimary)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 20)
                        .background(
                            Group {
                                if active {
                                    RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous).fill(Theme.cyanGradient)
                                } else {
                                    RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous).fill(Theme.surface)
                                }
                            })
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                    .stroke(active ? Color.clear : Theme.stroke, lineWidth: 1))
                        if active { BurstView().id(burstKey) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = item }
                        burstKey += 1
                    }
                }
            }
            .padding(.horizontal, Theme.Space.l)
            Text(selection.focusTip).font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center).padding(.horizontal, Theme.Space.l)
            Spacer()
        }
        .padding(.top, Theme.Space.m)
    }
}

// MARK: - O2 Rooms (drag a humidity demo + multi-select)

private struct RoomsPage: View {
    @Binding var selected: Set<RoomKind>
    @State private var demoRH: CGFloat = 0.55     // 0…1 dragged

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 10)]

    private var demoColor: Color {
        if demoRH > 0.75 { return Theme.danger }
        if demoRH > 0.6 { return Theme.warm }
        return Theme.cyan
    }

    var body: some View {
        VStack(spacing: 16) {
            OnboardHeader(icon: "square.grid.2x2.fill", title: "Pick your rooms",
                          subtitle: "Drag the bar to feel how humidity climbs, then choose rooms to monitor.")

            // Draggable humidity demo
            VStack(spacing: 6) {
                HStack {
                    Text("Humidity").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    Spacer()
                    Text("\(Int(demoRH * 100))%").font(Theme.semibold(16)).foregroundColor(demoColor)
                }
                GeometryReader { geo in
                    let w = geo.size.width
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.bgDepth).frame(height: 16)
                        Capsule().fill(LinearGradient(colors: [Theme.cyan, demoColor],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(16, w * demoRH), height: 16)
                        Circle().fill(.white).frame(width: 26, height: 26)
                            .shadow(color: demoColor.opacity(0.6), radius: 5)
                            .overlay(Circle().fill(demoColor).frame(width: 12, height: 12))
                            .offset(x: max(0, w * demoRH - 13))
                            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                                demoRH = min(1, max(0, v.location.x / w))
                            })
                    }
                }
                .frame(height: 26)
                Text(demoRH > 0.6 ? "Above ~60% RH, cold surfaces start to sweat." : "A healthy room sits around 45–55% RH.")
                    .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
            }
            .padding(Theme.Space.m)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
            .padding(.horizontal, Theme.Space.l)

            // Room chips
            ScrollView(showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(Presets.onboardingRoomKinds) { kind in
                        ChoiceChip(title: kind.label, icon: kind.icon,
                                   selected: selected.contains(kind), color: Theme.blue) {
                            if selected.contains(kind) { selected.remove(kind) } else { selected.insert(kind) }
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
            }
            Text("\(selected.count) room\(selected.count == 1 ? "" : "s") selected")
                .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
            Spacer(minLength: 4)
        }
        .padding(.top, Theme.Space.m)
    }
}

// MARK: - O3 Measure source (scroll-driven parallax)

private struct OffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

private struct SourcePage: View {
    @Binding var selection: MeasureSource
    @State private var scrollY: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            // Parallax header reacts to scroll
            ZStack {
                Circle().fill(Theme.cyan.opacity(0.16))
                    .frame(width: 70 + max(0, scrollY) * 0.5, height: 70 + max(0, scrollY) * 0.5)
                Image(systemName: selection.icon)
                    .font(.system(size: 30, weight: .bold)).foregroundColor(Theme.cyan)
                    .offset(y: -scrollY * 0.15)
            }
            .frame(height: 90)
            .padding(.top, Theme.Space.m)

            Text("How will you measure?").font(Theme.title(24)).foregroundColor(Theme.textPrimary)
            Text("Scroll the options. This sets the inputs and the accuracy hint.")
                .font(Theme.body(13)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center).padding(.horizontal, Theme.Space.l).padding(.top, 4)

            ScrollView(showsIndicators: false) {
                GeometryReader { g in
                    Color.clear.preference(key: OffsetKey.self, value: g.frame(in: .named("srcScroll")).minY)
                }
                .frame(height: 0)

                VStack(spacing: 12) {
                    ForEach(MeasureSource.allCases) { item in
                        let active = item == selection
                        Button(action: {
                            UISelectionFeedbackGenerator().selectionChanged()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { selection = item }
                        }) {
                            HStack(spacing: 14) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundColor(active ? .white : Theme.cyan)
                                    .frame(width: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.label).font(Theme.semibold(16))
                                        .foregroundColor(active ? .white : Theme.textPrimary)
                                    Text(item.precisionNote).font(Theme.caption(12))
                                        .foregroundColor(active ? Color.white.opacity(0.9) : Theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                                if active { Image(systemName: "checkmark.circle.fill").foregroundColor(.white) }
                            }
                            .padding(Theme.Space.m)
                            .background(
                                Group {
                                    if active {
                                        RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.blueGradient)
                                    } else {
                                        RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface)
                                    }
                                })
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .stroke(active ? Color.clear : Theme.stroke, lineWidth: 1))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.top, Theme.Space.s)
            }
            .coordinateSpace(name: "srcScroll")
            .onPreferenceChange(OffsetKey.self) { scrollY = -$0 }
        }
        .padding(.top, Theme.Space.s)
    }
}

// MARK: - O4 Season (horizontal drag selector)

private struct SeasonPage: View {
    @Binding var selection: Season
    @State private var dragX: CGFloat? = nil

    private var cases: [Season] { Season.allCases }
    private var index: Int { cases.firstIndex(of: selection) ?? 0 }

    var body: some View {
        VStack(spacing: 18) {
            OnboardHeader(icon: selection.icon, title: "Set the season",
                          subtitle: "Drag the slider across the seasons. This sets risk thresholds and reminder cadence.",
                          tint: Theme.warm)

            // Horizontal drag selector
            GeometryReader { geo in
                let w = geo.size.width
                let seg = w / CGFloat(cases.count)
                let knobX = dragX ?? (seg * (CGFloat(index) + 0.5))
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 16).fill(Theme.bgDepth)
                    // Segment labels
                    HStack(spacing: 0) {
                        ForEach(cases) { s in
                            VStack(spacing: 4) {
                                Image(systemName: s.icon).font(.system(size: 18, weight: .bold))
                                Text(s.label).font(Theme.caption(11)).multilineTextAlignment(.center)
                            }
                            .foregroundColor(s == selection ? Theme.warm : Theme.textMuted)
                            .frame(width: seg)
                        }
                    }
                    // Knob
                    Circle().fill(Theme.warm)
                        .frame(width: 54, height: 54)
                        .shadow(color: Theme.warm.opacity(0.5), radius: 8)
                        .overlay(Image(systemName: selection.icon).foregroundColor(Color(hex: 0x2A1B06)).font(.system(size: 20, weight: .bold)))
                        .position(x: min(max(knobX, 27), w - 27), y: 44)
                }
                .frame(height: 88)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        dragX = v.location.x
                        let idx = Int((v.location.x / seg).rounded(.down))
                        let clamped = min(max(idx, 0), cases.count - 1)
                        if cases[clamped] != selection {
                            UISelectionFeedbackGenerator().selectionChanged()
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selection = cases[clamped] }
                        }
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { dragX = nil }
                    })
            }
            .frame(height: 88)
            .padding(.horizontal, Theme.Space.l)

            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text(selection.label).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    Text(selection.note).font(Theme.body(13)).foregroundColor(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Image(systemName: "bell.fill").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.cyan)
                        Text(selection.reminderHint).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
            }
            .padding(.horizontal, Theme.Space.l)

            DisclaimerBanner().padding(.horizontal, Theme.Space.l)
            Spacer()
        }
        .padding(.top, Theme.Space.m)
    }
}
