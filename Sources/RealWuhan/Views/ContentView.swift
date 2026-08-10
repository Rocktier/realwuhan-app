import SwiftUI

struct ContentView: View {
    @State private var selection: Tab = .home
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @Environment(\.scenePhase) private var scenePhase

    enum Tab: Hashable {
        case home, stories, places, survival, settings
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

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
        .tint(DesignSystem.accent)
        .onChange(of: selection) { _, _ in
            haptics(.light)
        }
        .onAppear {
            ContentClient.bootstrapOfflineCacheOnce()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                ContentClient.bootstrapOfflineCacheOnce()
            }
        }
    }

    private func haptics(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: style).impactOccurred()
        #endif
    }
}
