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
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            ArticleListView()
                .tabItem { Label("Stories", systemImage: "book") }
                .tag(Tab.stories)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            PlacesView()
                .tabItem { Label("Places", systemImage: "map") }
                .tag(Tab.places)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            SurvivalView()
                .tabItem { Label("Survival", systemImage: "shield") }
                .tag(Tab.survival)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            PlanTabView()
                .tabItem { Label("Plan", systemImage: "map") }
                .tag(Tab.plan)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)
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
