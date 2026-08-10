import SwiftUI

@available(iOS 14.0, macOS 10.15, *)
@main
struct RealWuhanApp: App {
    @StateObject private var networkMonitor = NetworkMonitor.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(networkMonitor)
                .transition(.opacity)
                .task {
                    ContentClient.bootstrapOfflineCacheOnce()
                }
                .tint(DesignSystem.accent)
        }
    }
}
