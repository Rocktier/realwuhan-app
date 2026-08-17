import SwiftUI

#if os(iOS)
@main
struct RealWuhanApp: App {
    @StateObject private var networkMonitor = NetworkMonitor.shared

    var body: some Scene {
        WindowGroup {
                ContentView()
                .environmentObject(networkMonitor)
                .tint(DesignSystem.accent)
                .task { await ContentClient.shared.bootstrapOfflineCacheOnce() }
        }
    }
}
#endif
