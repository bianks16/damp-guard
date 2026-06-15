import SwiftUI

struct DewPointView: View {
    @EnvironmentObject var store: AppStore

    @State private var airDisplay: Double = 21
    @State private var rh: Double = 55
    @State private var surfaceDisplay: Double = 14
    @State private var didInit = false

    private var unit: TempUnit { store.tempUnit }
    private var airC: Double { unit.toC(airDisplay) }
    private var surfaceC: Double { unit.toC(surfaceDisplay) }
    private var result: DampResult {
        DewPointEngine.evaluate(airC: airC, airRH: rh, surfaceC: surfaceC, marginOffset: store.config.marginOffset)
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    bigReadout
                    scaleCard
                    inputs
                    explainer
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Dew Point", displayMode: .large)
        .onAppear {
            guard !didInit else { return }
            didInit = true
            airDisplay = (unit.fromC(21) * 2).rounded() / 2
            surfaceDisplay = (unit.fromC(14) * 2).rounded() / 2
        }
    }

    private var bigReadout: some View {
        Card(tint: result.level.color.opacity(0.55)) {
            VStack(spacing: 8) {
                Text("DEW POINT").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                Text(unit.format(c: result.dewPointC, digits: 1))
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.cyan)
                Text("Air at \(unit.format(c: airC)) / \(Int(rh))% RH condenses on any surface at or below this temperature.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    RiskBadge(level: result.level)
                    Text(result.marginC <= 0 ? "Condensation now" : "Margin \(unit.formatDelta(c: result.marginC))")
                        .font(Theme.semibold(14))
                        .foregroundColor(result.marginC <= 0 ? Theme.danger : Theme.textPrimary)
                }
                Text(result.level.verdict).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var scaleCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Surface vs dew point", systemImage: "thermometer.medium")
                DewPointScale(dewPointC: result.dewPointC, surfaceC: surfaceC, unit: unit, level: result.level)
                HStack {
                    Label(title: "Dew point", value: unit.format(c: result.dewPointC), color: Theme.cyan)
                    Spacer()
                    Label(title: "Surface", value: unit.format(c: surfaceC), color: result.marginC <= 0 ? Theme.danger : Theme.textPrimary)
                    Spacer()
                    Label(title: "Surface RH", value: "\(Int(result.surfaceRH))%", color: result.surfaceRH >= 80 ? Theme.risk : Theme.cyan)
                }
            }
        }
    }

    private struct Label: View {
        let title: String; let value: String; let color: Color
        var body: some View {
            VStack(spacing: 2) {
                Text(title).font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                Text(value).font(Theme.semibold(15)).foregroundColor(color)
            }
        }
    }

    private var inputs: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Inputs", systemImage: "slider.horizontal.3")
                HStack(spacing: 12) {
                    NumberField(title: "Air temperature", unit: unit.symbol, value: $airDisplay,
                                range: unit == .celsius ? -10...45 : 14...113, step: unit == .celsius ? 0.5 : 1, tint: Theme.blue)
                    NumberField(title: "Surface temp", unit: unit.symbol, value: $surfaceDisplay,
                                range: unit == .celsius ? -20...45 : -4...113, step: unit == .celsius ? 0.5 : 1, tint: Theme.cyan)
                }
                LabeledSlider(title: "Air humidity", value: $rh, range: 0...100, step: 1, unit: "%", tint: Theme.cyan)
            }
        }
    }

    private var explainer: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "How it works", systemImage: "info.circle.fill")
                Text("The dew point is the temperature at which the air becomes saturated (100% RH). Warm, humid air has a high dew point. Whenever a surface — a window, a cold corner, a thermal bridge — drops to the dew point or below, water condenses on it. Sustained surface humidity above ~80% lets mould grow even before visible droplets appear.")
                    .font(Theme.body(13)).foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Comparison scale

struct DewPointScale: View {
    let dewPointC: Double
    let surfaceC: Double
    let unit: TempUnit
    let level: RiskLevel

    var body: some View {
        let lo = min(dewPointC, surfaceC) - 4
        let hi = max(dewPointC, surfaceC) + 4
        let range = max(0.1, hi - lo)
        func pos(_ v: Double, _ w: CGFloat) -> CGFloat { CGFloat((v - lo) / range) * w }

        return GeometryReader { geo in
            let w = geo.size.width
            let dpX = pos(dewPointC, w)
            let sX = pos(surfaceC, w)
            ZStack(alignment: .leading) {
                // Base gradient (cold → warm)
                Capsule().fill(LinearGradient(colors: [Theme.danger, Theme.warm, Theme.cyan, Theme.blue],
                                              startPoint: .leading, endPoint: .trailing))
                    .frame(height: 14)
                // Condensation zone (left of dew point)
                Capsule().fill(Theme.danger.opacity(0.35))
                    .frame(width: max(0, dpX), height: 14)
                // Dew point marker
                marker(color: Theme.cyan, label: "DP").position(x: min(max(dpX, 8), w - 8), y: 30)
                // Surface marker
                marker(color: surfaceC <= dewPointC ? Theme.danger : .white, label: "S")
                    .position(x: min(max(sX, 8), w - 8), y: 7)
            }
        }
        .frame(height: 48)
    }

    private func marker(color: Color, label: String) -> some View {
        VStack(spacing: 1) {
            Text(label).font(.system(size: 9, weight: .bold, design: .rounded)).foregroundColor(color)
            Circle().fill(color).frame(width: 12, height: 12)
                .overlay(Circle().stroke(Theme.bgDepth, lineWidth: 1.5))
        }
    }
}
