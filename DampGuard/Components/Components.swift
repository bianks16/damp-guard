import SwiftUI

// MARK: - Card

struct Card<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    var tint: Color? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .stroke(tint ?? Theme.stroke, lineWidth: tint == nil ? 1 : 1.4)
            )
            .shadow(color: Theme.shadow, radius: 12, x: 0, y: 6)
    }
}

// MARK: - Button styles

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

enum ButtonKind { case primary, cyan, risk, secondary, danger, ghost }

struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var kind: ButtonKind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.system(size: 15, weight: .semibold))
                }
                Text(title).font(Theme.semibold(16))
            }
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, fullWidth ? 0 : 22)
            .foregroundColor(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .stroke(strokeColor, lineWidth: kind == .ghost ? 1.4 : 0)
            )
            .shadow(color: shadowColor, radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle())
    }

    @ViewBuilder private var background: some View {
        switch kind {
        case .primary:   Theme.blueGradient
        case .cyan:      Theme.cyanGradient
        case .risk:      Theme.riskGradient
        case .danger:    Theme.dangerGradient
        case .secondary: Theme.secondaryBtnBg
        case .ghost:     Color.clear
        }
    }
    private var foreground: Color {
        switch kind {
        case .primary, .risk, .danger: return .white
        case .cyan:      return Color(hex: 0x06283D)
        case .secondary: return Theme.secondaryBtnText
        case .ghost:     return Theme.blue
        }
    }
    private var strokeColor: Color { kind == .ghost ? Theme.blue.opacity(0.5) : .clear }
    private var shadowColor: Color {
        switch kind {
        case .primary:   return Theme.blueGlow
        case .cyan:      return Theme.cyanGlow
        case .risk:      return Theme.riskGlow
        default:         return .clear
        }
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var trailing: AnyView? = nil

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let img = systemImage {
                        Image(systemName: img).font(.system(size: 14, weight: .bold)).foregroundColor(Theme.cyan)
                    }
                    Text(title).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                }
                if let sub = subtitle {
                    Text(sub).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                }
            }
            Spacer()
            if let trailing = trailing { trailing }
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let title: String
    let value: String
    var unit: String? = nil
    var icon: String
    var tint: Color = Theme.cyan

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundColor(tint)
                Text(title).font(Theme.caption(11)).foregroundColor(Theme.textMuted).lineLimit(1)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).font(Theme.semibold(20)).foregroundColor(Theme.textPrimary)
                if let unit = unit {
                    Text(unit).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Space.s + 2)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous).fill(Theme.surfaceAlt))
    }
}

// MARK: - Pill / chip

struct Pill: View {
    let text: String
    var color: Color = Theme.blue
    var filled: Bool = false
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon { Image(systemName: icon).font(.system(size: 10, weight: .bold)) }
            Text(text).font(Theme.caption(11))
        }
        .foregroundColor(filled ? .white : color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(filled ? color : color.opacity(0.16))
        )
    }
}

struct RiskBadge: View {
    let level: RiskLevel
    var compact: Bool = false
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: level.icon).font(.system(size: compact ? 10 : 12, weight: .bold))
            Text(compact ? level.short : level.label).font(Theme.caption(compact ? 11 : 12))
        }
        .foregroundColor(.white)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 5)
        .background(Capsule().fill(level.color))
    }
}

// MARK: - Choice chip

struct ChoiceChip: View {
    let title: String
    var icon: String? = nil
    let selected: Bool
    var color: Color = Theme.blue
    let action: () -> Void

    var body: some View {
        Button(action: {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        }) {
            HStack(spacing: 6) {
                if let icon = icon { Image(systemName: icon).font(.system(size: 13, weight: .semibold)) }
                Text(title).font(Theme.semibold(14))
            }
            .foregroundColor(selected ? .white : Theme.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule().fill(selected ? color : Theme.surfaceAlt)
            )
            .overlay(Capsule().stroke(selected ? Color.clear : Theme.stroke, lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Number field (with steppers)

struct NumberField: View {
    let title: String
    var unit: String = ""
    @Binding var value: Double
    var range: ClosedRange<Double> = -60...120
    var step: Double = 1
    var digits: Int = 1
    var tint: Color = Theme.blue

    @State private var text: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            HStack(spacing: 10) {
                stepButton("minus") { set(value - step) }
                HStack(spacing: 3) {
                    TextField("0", text: $text)
                        .keyboardType(.numbersAndPunctuation)
                        .multilineTextAlignment(.center)
                        .font(Theme.semibold(20))
                        .foregroundColor(Theme.textPrimary)
                        .onChange(of: text) { commit($0) }
                    if !unit.isEmpty {
                        Text(unit).font(Theme.medium(14)).foregroundColor(Theme.textMuted)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous).fill(Theme.surfaceAlt))
                stepButton("plus") { set(value + step) }
            }
        }
        .onAppear { text = str(value) }
        .onChange(of: value) { newVal in
            // Keep text in sync when the value is changed elsewhere (e.g. unit-aware reset).
            if Double(text.replacingOccurrences(of: ",", with: ".")).map({ abs($0 - newVal) > 0.001 }) ?? true {
                text = str(newVal)
            }
        }
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 38, height: 42)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous).fill(tint))
        }
        .buttonStyle(PressableStyle())
    }

    private func str(_ v: Double) -> String { Formatters.decimal(v, digits: digits) }
    private func clamp(_ v: Double) -> Double { min(max(v, range.lowerBound), range.upperBound) }
    private func set(_ v: Double) { value = clamp(v); text = str(value) }
    private func commit(_ s: String) {
        let cleaned = s.replacingOccurrences(of: ",", with: ".")
        if let d = Double(cleaned) { value = clamp(d) }
    }
}

// MARK: - Labeled slider

struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...100
    var step: Double = 1
    var unit: String = "%"
    var tint: Color = Theme.cyan

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                Spacer()
                Text("\(Int(value))\(unit)").font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
            }
            Slider(value: $value, in: range, step: step)
                .accentColor(tint)
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.blue.opacity(0.14)).frame(width: 84, height: 84)
                Image(systemName: icon).font(.system(size: 34, weight: .semibold)).foregroundColor(Theme.cyan)
            }
            Text(title).font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
            Text(message).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if let actionTitle = actionTitle, let action = action {
                ActionButton(title: actionTitle, systemImage: "plus", kind: .primary, fullWidth: false, action: action)
                    .padding(.top, 2)
            }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.vertical, Theme.Space.xl)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Disclaimer banner

struct DisclaimerBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill").font(.system(size: 14, weight: .bold)).foregroundColor(Theme.warm)
            Text("Indicative only. For reliable results use a thermo-hygrometer and an IR (pyrometer) surface thermometer.")
                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.Space.s + 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous).fill(Theme.warm.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous).stroke(Theme.warm.opacity(0.30), lineWidth: 1))
    }
}

// MARK: - Ring gauge (0…100 damp index)

struct RingGauge: View {
    let value: Int          // 0…100
    let level: RiskLevel
    var size: CGFloat = 120
    var lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle().stroke(Theme.stroke.opacity(0.4), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(max(0, min(100, value))) / 100)
                .stroke(level.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)
            VStack(spacing: 0) {
                Text("\(value)").font(.system(size: size * 0.30, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.textPrimary)
                Text(level.short.uppercased()).font(Theme.caption(10)).foregroundColor(level.color)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Share sheet wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
