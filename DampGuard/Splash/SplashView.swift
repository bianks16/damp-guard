import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    // Lifecycle
    @State private var isVisible = true
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    // Staged reveals
    @State private var showBg = false
    @State private var dropProgress: CGFloat = 0      // 0…1 droplets trickle down
    @State private var barFill: CGFloat = 0           // 0…1 humidity bar rises
    @State private var showLogo = false
    @State private var exiting = false

    // Looping
    @State private var pulse = false

    private let paneW: CGFloat = 220
    private let paneH: CGFloat = 168

    var body: some View {
        ZStack {
            // Layer 1 — fogged cold-glass background
            LinearGradient(colors: [Color(hex: 0x131F2C), Color(hex: 0x080F18)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .opacity(showBg ? 1 : 0)

            RadialGradient(colors: [Theme.blue.opacity(showBg ? 0.22 : 0), .clear],
                           center: .center, startRadius: 10, endRadius: 360)
                .ignoresSafeArea()

            VStack(spacing: 30) {
                // Layer 2 — glass pane with droplets + humidity bar
                HStack(spacing: 16) {
                    glassPane
                    humidityBar
                }
                .frame(height: paneH)

                // Layer 3 — logo + title
                VStack(spacing: 10) {
                    ZStack {
                        Circle().fill(Theme.cyan.opacity(0.16)).frame(width: 76, height: 76)
                            .scaleEffect(pulse ? 1.12 : 0.95)
                        Image(systemName: "drop.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundColor(Theme.cyan)
                            .shadow(color: Theme.cyan.opacity(pulse ? 0.7 : 0.25), radius: pulse ? 12 : 4)
                        Image(systemName: "thermometer.medium")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.blueHi)
                            .offset(x: 22, y: -18)
                    }
                    Text("Damp Guard")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(hex: 0xE8F1FE))
                    Text("Catch the damp before the mould.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(Color(hex: 0xA6BAD2))
                }
                .opacity(showLogo ? 1 : 0)
                .scaleEffect(showLogo ? 1 : 0.85)
                .offset(y: showLogo ? 0 : 16)
            }
            .scaleEffect(exiting ? 1.14 : 1)
            .opacity(exiting ? 0 : 1)
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: - Glass pane

    private var glassPane: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x1B2D3D).opacity(0.9), Color(hex: 0x16242F).opacity(0.7)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.cyan.opacity(0.25), lineWidth: 1.2)

            // Frost streaks
            ForEach(0..<3, id: \.self) { i in
                Capsule().fill(Color.white.opacity(0.04))
                    .frame(width: 3, height: paneH * 0.7)
                    .offset(x: CGFloat(i) * 34 - 34, y: 0)
                    .rotationEffect(.degrees(8))
            }

            // Trickling droplets
            ForEach(Array(dropletSeeds.enumerated()), id: \.offset) { _, seed in
                Circle()
                    .fill(Theme.cyan.opacity(0.85))
                    .frame(width: seed.size, height: seed.size)
                    .overlay(Circle().fill(Color.white.opacity(0.4))
                                .frame(width: seed.size * 0.3, height: seed.size * 0.3)
                                .offset(x: -seed.size * 0.18, y: -seed.size * 0.18))
                    .shadow(color: Theme.cyan.opacity(0.5), radius: 3)
                    .position(x: seed.x * paneW,
                              y: seed.startY + (paneH - seed.startY) * dropProgress * seed.speed)
                    .opacity(Double(1 - dropProgress * 0.55))
            }
        }
        .frame(width: paneW, height: paneH)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private struct DropletSeed { let x: CGFloat; let startY: CGFloat; let size: CGFloat; let speed: CGFloat }
    private var dropletSeeds: [DropletSeed] {
        [
            DropletSeed(x: 0.18, startY: 16, size: 12, speed: 1.0),
            DropletSeed(x: 0.34, startY: 40, size: 8, speed: 0.8),
            DropletSeed(x: 0.52, startY: 10, size: 14, speed: 1.0),
            DropletSeed(x: 0.66, startY: 52, size: 9, speed: 0.7),
            DropletSeed(x: 0.80, startY: 24, size: 11, speed: 0.9),
            DropletSeed(x: 0.44, startY: 70, size: 7, speed: 0.6)
        ]
    }

    // MARK: - Humidity bar (rises into a red mould-risk zone)

    private var humidityBar: some View {
        ZStack(alignment: .bottom) {
            // Track with a red top zone
            RoundedRectangle(cornerRadius: 8)
                .fill(Theme.bgDepth)
            VStack(spacing: 0) {
                Rectangle().fill(Theme.danger.opacity(0.30)).frame(height: paneH * 0.28)
                Rectangle().fill(Color.clear)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // Fill
            RoundedRectangle(cornerRadius: 8)
                .fill(LinearGradient(colors: [Theme.cyan, Theme.blue, Theme.risk],
                                     startPoint: .bottom, endPoint: .top))
                .frame(height: paneH * barFill)
        }
        .frame(width: 22, height: paneH)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.stroke, lineWidth: 1))
    }

    // MARK: - Coordinator

    private func start() {
        isVisible = true
        withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { pulse = true }

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }
        if elapsed >= 0.05 && !showBg {
            withAnimation(.easeOut(duration: 0.6)) { showBg = true }
        }
        if elapsed >= 0.6 && dropProgress == 0 {
            withAnimation(.easeIn(duration: 1.1)) { dropProgress = 1 }
            withAnimation(.easeInOut(duration: 1.0)) { barFill = 0.82 }
        }
        if elapsed >= 1.4 && !showLogo {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { showLogo = true }
        }
        if elapsed >= 2.3 && !exiting {
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
        }
        if elapsed >= 2.8 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        showBg = false
        dropProgress = 0
        barFill = 0
        showLogo = false
        exiting = false
        pulse = false
        elapsed = 0
    }
}
