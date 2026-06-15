import UIKit

enum PDFReport {

    /// Render a damp report PDF and return a temp file URL for sharing.
    static func render(rooms: [Room], config: RiskConfig, tempUnit: TempUnit,
                       concern: Concern, season: Season) -> URL? {
        let pageW: CGFloat = 595   // A4 @ 72dpi
        let pageH: CGFloat = 842
        let margin: CGFloat = 40
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("DampGuard-Report.pdf")

        let ink = UIColor(hex: 0x122131)
        let sub = UIColor(hex: 0x52647E)
        let accent = UIColor(hex: 0x2A6DE6)

        func attr(_ size: CGFloat, _ weight: UIFont.Weight, _ color: UIColor) -> [NSAttributedString.Key: Any] {
            [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
        }

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                func newPageIfNeeded(_ needed: CGFloat) {
                    if y + needed > pageH - margin { ctx.beginPage(); y = margin }
                }
                func draw(_ text: String, _ a: [NSAttributedString.Key: Any], indent: CGFloat = 0, gap: CGFloat = 4) {
                    let maxW = pageW - margin * 2 - indent
                    let rect = CGRect(x: margin + indent, y: y, width: maxW, height: 1000)
                    let bounding = (text as NSString).boundingRect(
                        with: CGSize(width: maxW, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: a, context: nil)
                    newPageIfNeeded(bounding.height + gap)
                    let r2 = CGRect(x: margin + indent, y: y, width: maxW, height: bounding.height)
                    (text as NSString).draw(in: r2, withAttributes: a)
                    _ = rect
                    y += bounding.height + gap
                }
                func rule() {
                    newPageIfNeeded(12)
                    let path = UIBezierPath()
                    path.move(to: CGPoint(x: margin, y: y))
                    path.addLine(to: CGPoint(x: pageW - margin, y: y))
                    UIColor(hex: 0xD8E3F0).setStroke(); path.lineWidth = 0.8; path.stroke()
                    y += 12
                }

                // Header
                draw("Damp Guard — Damp & Condensation Report", attr(20, .bold, ink), gap: 2)
                draw("Generated \(Formatters.dateTime(Date()))", attr(10, .regular, sub), gap: 2)
                draw("Focus: \(concern.short)   ·   Season: \(season.label)", attr(10, .regular, sub))
                rule()

                // Summary
                let totalReadings = rooms.reduce(0) { $0 + $1.readings.count }
                let totalMould = rooms.reduce(0) { $0 + $1.activeMould.count }
                let worst = rooms.max { $0.dampIndex(config: config) < $1.dampIndex(config: config) }
                draw("Summary", attr(15, .semibold, accent))
                draw("Rooms monitored: \(rooms.count)    Readings: \(totalReadings)    Active mould spots: \(totalMould)", attr(11, .regular, ink))
                if let worst = worst {
                    draw("Worst room: \(worst.name) — damp index \(worst.dampIndex(config: config))/100 (\(worst.level(config: config).label))", attr(11, .regular, ink))
                }
                rule()

                // Per-room
                for room in rooms {
                    newPageIfNeeded(80)
                    draw("\(room.name)  ·  \(room.kind.label)", attr(14, .semibold, ink), gap: 3)
                    draw("Damp index \(room.dampIndex(config: config))/100 — \(room.level(config: config).label).  Target RH \(Int(room.targetRH))%.",
                         attr(10.5, .regular, sub))

                    if room.latestPerPoint.isEmpty {
                        draw("No readings recorded.", attr(10.5, .regular, sub), indent: 12)
                    } else {
                        draw("Zones (latest per point):", attr(11, .semibold, ink), indent: 6)
                        for r in room.latestPerPoint {
                            let res = r.result(config: config)
                            let line = "• \(r.pointLabel) [\(r.surfaceType.short)]: surface \(tempUnit.format(c: r.surfaceC)), dew point \(tempUnit.format(c: res.dewPointC)), margin \(tempUnit.formatDelta(c: res.marginC)) → \(res.level.label)"
                            draw(line, attr(10, .regular, ink), indent: 12, gap: 3)
                        }
                    }

                    if !room.activeMould.isEmpty {
                        draw("Mould:", attr(11, .semibold, ink), indent: 6)
                        for m in room.activeMould {
                            draw("• \(m.pointLabel): \(Int(m.areaCm2)) cm², \(m.severity.label), \(m.treatment.label)", attr(10, .regular, ink), indent: 12, gap: 3)
                        }
                    }
                    if !room.openFixes.isEmpty {
                        draw("Recommended fixes:", attr(11, .semibold, ink), indent: 6)
                        for f in room.openFixes {
                            draw("• \(f.title) — \(f.detail)", attr(10, .regular, ink), indent: 12, gap: 3)
                        }
                    }
                    rule()
                }

                draw("Disclaimer: results are indicative. For reliable diagnosis use a calibrated thermo-hygrometer and an IR surface thermometer (pyrometer).",
                     attr(9, .regular, sub))
            }
            return url
        } catch {
            return nil
        }
    }
}
