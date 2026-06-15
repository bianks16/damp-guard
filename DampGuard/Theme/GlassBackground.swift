import SwiftUI

/// Reusable "fogged cold glass" backdrop: a deep blue-grey gradient with a scatter of faint
/// condensation droplets. Static and lightweight — safe to place behind any scrolling screen.
struct GlassBackground: View {
    var droplets: Bool = true

    // Deterministic droplet field (no Random → stable across redraws, allowed on iOS 14).
    private let field: [Droplet] = GlassBackground.makeField()

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            // Soft blue glow blooms for depth.
            RadialGradient(colors: [Theme.blue.opacity(0.18), .clear],
                           center: .topLeading, startRadius: 8, endRadius: 380)
                .ignoresSafeArea()
            RadialGradient(colors: [Theme.cyan.opacity(0.10), .clear],
                           center: .bottomTrailing, startRadius: 8, endRadius: 420)
                .ignoresSafeArea()

            if droplets {
                GeometryReader { geo in
                    ZStack {
                        ForEach(field) { d in
                            Circle()
                                .fill(Theme.cyan.opacity(d.opacity))
                                .frame(width: d.size, height: d.size)
                                .position(x: d.x * geo.size.width, y: d.y * geo.size.height)
                                .blur(radius: d.size > 9 ? 0.6 : 0)
                        }
                    }
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
        }
    }

    struct Droplet: Identifiable {
        let id = UUID()
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let opacity: Double
    }

    private static func makeField() -> [Droplet] {
        // A pseudo-scattered, hand-tuned set so it reads like real condensation, not a grid.
        let raw: [(CGFloat, CGFloat, CGFloat, Double)] = [
            (0.12, 0.08, 6, 0.10), (0.83, 0.05, 9, 0.08), (0.46, 0.14, 4, 0.12),
            (0.22, 0.27, 11, 0.07), (0.68, 0.20, 5, 0.11), (0.91, 0.34, 7, 0.09),
            (0.07, 0.42, 8, 0.08), (0.37, 0.39, 5, 0.12), (0.59, 0.47, 12, 0.06),
            (0.80, 0.55, 6, 0.10), (0.16, 0.61, 9, 0.08), (0.44, 0.66, 4, 0.13),
            (0.72, 0.72, 8, 0.08), (0.28, 0.80, 6, 0.10), (0.88, 0.83, 5, 0.11),
            (0.10, 0.88, 10, 0.07), (0.52, 0.90, 7, 0.09), (0.34, 0.52, 3, 0.14),
            (0.95, 0.66, 4, 0.12), (0.63, 0.33, 3, 0.13)
        ]
        return raw.map { Droplet(x: $0.0, y: $0.1, size: $0.2, opacity: $0.3) }
    }
}

/// A single animated condensation droplet that trickles down (used by splash / decorative spots).
struct TricklingDroplet: View {
    let color: Color
    let size: CGFloat
    let travel: CGFloat
    @Binding var progress: CGFloat   // 0…1

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .overlay(
                Circle().fill(Color.white.opacity(0.35))
                    .frame(width: size * 0.32, height: size * 0.32)
                    .offset(x: -size * 0.18, y: -size * 0.18)
            )
            .offset(y: travel * progress)
            .opacity(Double(1 - progress * 0.7))
    }
}
