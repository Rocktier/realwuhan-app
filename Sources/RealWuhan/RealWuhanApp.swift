import SwiftUI

@main
struct RealWuhanApp: App {
    @StateObject private var networkMonitor = NetworkMonitor.shared

    var body: some Scene {
        WindowGroup {
                ContentView()
                .environmentObject(networkMonitor)
                .tint(DesignSystem.accent)
                .task { ContentClient.bootstrapOfflineCacheOnce() }
        }
    }
}
