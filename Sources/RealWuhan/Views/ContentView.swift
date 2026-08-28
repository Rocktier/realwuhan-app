import SwiftUI

struct ContentView: View {
    @State private var selection: Tab = .home
    @StateObject private var networkMonitor = NetworkMonitor.shared

    enum Tab: Hashable {
        case home, stories, places, survival, plan, settings
    }

    var body: some View {
        TabView(selection: $selection) {
            HomeView(tabSelection: $selection)
                .tabItem { Label("Home", systemImage: "house") }
                .tag(Tab.home)

            ArticleListView()
                .tabItem { Label("Stories", systemImage: "book") }
                .tag(Tab.stories)

            PlacesView()
                .tabItem { Label("Places", systemImage: "map") }
                .tag(Tab.places)

            SurvivalView()
                .tabItem { Label("Survival", systemImage: "shield") }
                .tag(Tab.survival)

            PlanTabView()
                .tabItem { Label("Plan", systemImage: "map") }
                .tag(Tab.plan)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
        .tint(DesignSystem.accent)
        #if os(iOS)
        .onChange(of: selection) { _, _ in
            haptics(.light)
        }
        #endif
    }

    #if os(iOS)
    private func haptics(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    #endif
}
