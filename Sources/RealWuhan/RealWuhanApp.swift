import SwiftUI

#if os(iOS)
@main
struct RealWuhanApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(DesignSystem.accent)
                .task { await ContentClient.shared.bootstrapOfflineCacheOnce() }
        }
    }
}
#endif
