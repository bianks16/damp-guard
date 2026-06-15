import SwiftUI

struct ToolsHubView: View {
    @EnvironmentObject var store: AppStore

    private struct Tool: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        let color: Color
        let destination: AnyView
    }

    private var tools: [Tool] {
        [
            Tool(title: "Dew Point", subtitle: "Calculator", icon: "drop.fill", color: Theme.cyan, destination: AnyView(DewPointView())),
            Tool(title: "Risk Zones", subtitle: "Mould map", icon: "flame.fill", color: Theme.risk, destination: AnyView(RiskZonesView())),
            Tool(title: "Surface Check", subtitle: "Coldest point", icon: "thermometer.snowflake", color: Theme.blue, destination: AnyView(SurfaceCheckView())),
            Tool(title: "Cold Bridge", subtitle: "Find leaks", icon: "thermometer.medium.slash", color: Theme.blueHi, destination: AnyView(ColdBridgeView())),
            Tool(title: "Ventilation", subtitle: "Air it out", icon: "wind", color: Theme.cyan, destination: AnyView(VentilationView())),
            Tool(title: "Insulation & Fix", subtitle: "Lower the risk", icon: "square.3.layers.3d", color: Theme.blue, destination: AnyView(InsulationFixView())),
            Tool(title: "Mould Log", subtitle: "Track spots", icon: "allergens", color: Theme.danger, destination: AnyView(MouldLogView())),
            Tool(title: "Cost Estimate", subtitle: "Materials & work", icon: "coloncurrencysign.circle.fill", color: Theme.cyan, destination: AnyView(CostView())),
            Tool(title: "Health Check", subtitle: "Home overview", icon: "stethoscope", color: Theme.ok, destination: AnyView(HealthCheckView())),
            Tool(title: "Marker Photos", subtitle: "Labelled shots", icon: "photo.on.rectangle.angled", color: Theme.blueHi, destination: AnyView(MarkerPhotoView())),
            Tool(title: "Reports", subtitle: "Export PDF", icon: "doc.text.fill", color: Theme.blue, destination: AnyView(ReportsView())),
            Tool(title: "Reminders", subtitle: "Notifications", icon: "bell.fill", color: Theme.warm, destination: AnyView(RemindersView()))
        ]
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(tools) { tool in
                            NavigationLink(destination: tool.destination) { tile(tool) }
                                .buttonStyle(PressableStyle())
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Tools", displayMode: .large)
    }

    private func tile(_ tool: Tool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(tool.color.opacity(0.16)).frame(width: 46, height: 46)
                Image(systemName: tool.icon).font(.system(size: 21, weight: .semibold)).foregroundColor(tool.color)
            }
            Text(tool.title).font(Theme.semibold(16)).foregroundColor(Theme.textPrimary)
            Text(tool.subtitle).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
        .shadow(color: Theme.shadow, radius: 8, x: 0, y: 4)
    }
}
