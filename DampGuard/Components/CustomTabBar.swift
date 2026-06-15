import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case map, tools, trend, activity, settings
    var id: Int { rawValue }

    var icon: String {
        switch self {
        case .map:      return "drop.fill"
        case .tools:    return "wrench.and.screwdriver.fill"
        case .trend:    return "chart.xyaxis.line"
        case .activity: return "clock.arrow.circlepath"
        case .settings: return "gearshape.fill"
        }
    }
    var label: String {
        switch self {
        case .map:      return "Damp Map"
        case .tools:    return "Tools"
        case .trend:    return "Trend"
        case .activity: return "Activity"
        case .settings: return "Settings"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let active = selection == tab
                Button(action: {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            if active {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.blue.opacity(0.16))
                                    .frame(width: 48, height: 32)
                            }
                            Image(systemName: tab.icon)
                                .font(.system(size: 17, weight: active ? .bold : .regular))
                                .foregroundColor(active ? Theme.cyan : Theme.textMuted)
                        }
                        .frame(height: 32)
                        Text(tab.label)
                            .font(.system(size: 10, weight: active ? .semibold : .medium, design: .rounded))
                            .foregroundColor(active ? Theme.cyan : Theme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 2)
        .padding(.horizontal, 6)
        .background(
            Theme.bgSoft
                .overlay(Rectangle().fill(Theme.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
