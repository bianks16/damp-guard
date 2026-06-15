import SwiftUI

struct TrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

/// A lightweight line + area chart drawn with `Path` (iOS 14 safe — no Swift Charts).
struct TrendChart: View {
    let points: [TrendPoint]
    var color: Color = Theme.cyan
    var unitSuffix: String = ""
    var targetValue: Double? = nil
    var height: CGFloat = 150

    private var values: [Double] { points.map { $0.value } }
    private var minV: Double {
        let m = (values + (targetValue.map { [$0] } ?? [])).min() ?? 0
        return m - max(1, abs(m) * 0.08)
    }
    private var maxV: Double {
        let m = (values + (targetValue.map { [$0] } ?? [])).max() ?? 1
        return m + max(1, abs(m) * 0.08)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if points.count < 2 {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.bgDepth)
                    Text(points.isEmpty ? "No data yet" : "Add another reading to see a trend")
                        .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                }
                .frame(height: height)
            } else {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let pts = mappedPoints(w: w, h: h)

                    ZStack {
                        RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.bgDepth)

                        // Target dashed line
                        if let target = targetValue {
                            let y = yFor(target, h: h)
                            Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y)) }
                                .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundColor(Theme.warm.opacity(0.7))
                        }

                        // Area fill
                        areaPath(pts, w: w, h: h)
                            .fill(LinearGradient(colors: [color.opacity(0.30), color.opacity(0.02)],
                                                 startPoint: .top, endPoint: .bottom))
                        // Line
                        linePath(pts)
                            .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                        // Dots
                        ForEach(Array(pts.enumerated()), id: \.offset) { _, pt in
                            Circle().fill(color).frame(width: 6, height: 6)
                                .overlay(Circle().stroke(Theme.bgDepth, lineWidth: 1.5))
                                .position(pt)
                        }
                    }
                }
                .frame(height: height)

                HStack {
                    Text("\(Formatters.decimal(values.first ?? 0, digits: 0))\(unitSuffix) · \(Formatters.day(points.first!.date))")
                    Spacer()
                    Text("\(Formatters.decimal(values.last ?? 0, digits: 0))\(unitSuffix) · \(Formatters.day(points.last!.date))")
                }
                .font(Theme.caption(10)).foregroundColor(Theme.textMuted)
            }
        }
    }

    private func yFor(_ v: Double, h: CGFloat) -> CGFloat {
        let range = maxV - minV
        guard range > 0 else { return h / 2 }
        let t = (v - minV) / range
        return h - CGFloat(t) * h
    }

    private func mappedPoints(w: CGFloat, h: CGFloat) -> [CGPoint] {
        guard points.count > 1 else { return [] }
        return points.enumerated().map { idx, p in
            let x = CGFloat(idx) / CGFloat(points.count - 1) * w
            return CGPoint(x: x, y: yFor(p.value, h: h))
        }
    }

    private func linePath(_ pts: [CGPoint]) -> Path {
        var path = Path()
        guard let first = pts.first else { return path }
        path.move(to: first)
        for p in pts.dropFirst() { path.addLine(to: p) }
        return path
    }

    private func areaPath(_ pts: [CGPoint], w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        guard let first = pts.first, let last = pts.last else { return path }
        path.move(to: CGPoint(x: first.x, y: h))
        path.addLine(to: first)
        for p in pts.dropFirst() { path.addLine(to: p) }
        path.addLine(to: CGPoint(x: last.x, y: h))
        path.closeSubpath()
        return path
    }
}
