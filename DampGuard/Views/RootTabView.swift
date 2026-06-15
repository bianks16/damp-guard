import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var selection: AppTab = .map
    @State private var showAddReading = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch selection {
                case .map:
                    NavigationView { DampMapView(showAddReading: $showAddReading) }
                        .navigationViewStyle(StackNavigationViewStyle())
                case .tools:
                    NavigationView { ToolsHubView() }
                        .navigationViewStyle(StackNavigationViewStyle())
                case .trend:
                    NavigationView { TrendGraphView() }
                        .navigationViewStyle(StackNavigationViewStyle())
                case .activity:
                    NavigationView { HistoryView() }
                        .navigationViewStyle(StackNavigationViewStyle())
                case .settings:
                    NavigationView { SettingsView() }
                        .navigationViewStyle(StackNavigationViewStyle())
                }
            }
            .padding(.bottom, 52)   // keep content clear of the tab bar

            CustomTabBar(selection: $selection)
        }
        .sheet(isPresented: $showAddReading) {
            AddReadingView(preselectedRoomID: nil)
                .environmentObject(store)
        }
    }
}
