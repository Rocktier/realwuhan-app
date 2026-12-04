import SwiftUI

struct ContentView: View {
    @State private var selection: Tab = ContentView.launchTab
    @AppStorage("hasSeenArrivalChecklist") private var hasSeenChecklist = false
    @State private var showingChecklist = false

    enum Tab: Hashable {
        case home, stories, places, survival, plan
    }

    /// Screenshot runs pass `-UITestTab <name>` so CI can capture every tab
    /// without driving the UI. Ignored in normal launches.
    private static var launchTab: Tab {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-UITestTab"), index + 1 < args.count else {
            return .home
        }
        switch args[index + 1].lowercased() {
        case "stories": return .stories
        case "places": return .places
        case "survival": return .survival
        case "plan": return .plan
        default: return .home
        }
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
                .tabItem { Label("Places", systemImage: "mappin.and.ellipse") }
                .tag(Tab.places)

            SurvivalView()
                .tabItem { Label("Survival", systemImage: "cross.case") }
                .tag(Tab.survival)

            PlanTabView()
                .tabItem { Label("Plan", systemImage: "suitcase") }
                .tag(Tab.plan)
        }
        .tint(DesignSystem.accent)
        .sheet(isPresented: $showingChecklist) {
            OnboardingChecklistView()
        }
        .task {
            // Screenshot runs must not be covered by the checklist sheet.
            let isUITest = ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("-UITest") }
            showingChecklist = !hasSeenChecklist && !isUITest
        }
        #if os(iOS)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarBackground(DesignSystem.surface, for: .tabBar)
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
