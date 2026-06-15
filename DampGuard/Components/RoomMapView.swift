import SwiftUI

/// A schematic top/elevation view of a room with colour-coded zone dots placed by surface type.
/// Each dot reflects the risk level of the latest reading at that point.
struct RoomMapView: View {
    let room: Room
    let config: RiskConfig
    var height: CGFloat = 200
    var onTap: ((Reading) -> Void)? = nil

    private var points: [Reading] { room.latestPerPoint }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // Room shell
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.bgDepth)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1.5)

                // Faint grid floor
                gridOverlay
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                // Window marker on the top wall
                RoundedRectangle(cornerRadius: 3)
                    .stroke(Theme.cyan.opacity(0.5), lineWidth: 2)
                    .frame(width: w * 0.26, height: 8)
                    .position(x: w * 0.5, y: 6)

                // Zone dots
                ForEach(Array(points.enumerated()), id: \.element.id) { idx, reading in
                    let pos = position(for: reading, index: idx, in: CGSize(width: w, height: h))
                    zoneDot(reading)
                        .position(pos)
                }

                if points.isEmpty {
                    Text("No zones yet — add a reading")
                        .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                }
            }
        }
        .frame(height: height)
    }

    private var gridOverlay: some View {
        GeometryReader { g in
            Path { p in
                let step: CGFloat = 26
                var x: CGFloat = step
                while x < g.size.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: g.size.height)); x += step }
                var y: CGFloat = step
                while y < g.size.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: g.size.width, y: y)); y += step }
            }
            .stroke(Theme.cyan.opacity(0.06), lineWidth: 1)
        }
    }

    @ViewBuilder private func zoneDot(_ reading: Reading) -> some View {
        let level = reading.level(config: config)
        Button(action: { onTap?(reading) }) {
            VStack(spacing: 3) {
                ZStack {
                    Circle().fill(level.color.opacity(0.22)).frame(width: 30, height: 30)
                    Circle().fill(level.color).frame(width: 16, height: 16)
                        .shadow(color: level.color.opacity(0.7), radius: 5)
                }
                Text(reading.pointLabel)
                    .font(Theme.caption(9)).foregroundColor(Theme.textSecondary)
                    .lineLimit(1).fixedSize()
            }
        }
        .buttonStyle(PressableStyle())
        .disabled(onTap == nil)
    }

    /// Semantic placement by surface type, nudged by occurrence index to avoid overlaps.
    private func position(for reading: Reading, index: Int, in size: CGSize) -> CGPoint {
        let w = size.width, h = size.height
        let inset: CGFloat = 34
        let nudge = CGFloat((index % 3) - 1) * 26   // -26, 0, +26 spread

        switch reading.surfaceType {
        case .window, .windowReveal:
            return CGPoint(x: w * 0.5 + nudge, y: inset)
        case .ceiling:
            return CGPoint(x: w * 0.3 + nudge, y: inset)
        case .corner:
            // cycle through the four corners
            let corners = [CGPoint(x: inset, y: inset),
                           CGPoint(x: w - inset, y: inset),
                           CGPoint(x: inset, y: h - inset),
                           CGPoint(x: w - inset, y: h - inset)]
            return corners[index % corners.count]
        case .wall, .externalWall:
            return CGPoint(x: index % 2 == 0 ? inset : w - inset, y: h * 0.5 + nudge)
        case .behindFurniture:
            return CGPoint(x: w - inset, y: h * 0.66)
        case .floorWallJunction:
            return CGPoint(x: w * 0.5 + nudge, y: h - inset)
        }
    }
}
