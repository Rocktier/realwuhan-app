import Foundation
import SwiftUI

@MainActor
final class SettingsViewModel: ObservableObject {
    @AppStorage("contentVersion") private var storedContentVersion = ""
    @AppStorage("packageVersion") private var storedPackageVersion = ""
    @AppStorage("lastRefreshDate") private var storedLastRefreshDate = ""

    @Published var contentVersion = ""
    @Published var packageVersion = ""
    @Published var lastRefreshDate = ""
    @Published var isRefreshing = false
    @Published var errorMessage: String?

    private let networkMonitor: any NetworkMonitoring
    private let client: ContentClient
    private let articleRepo: any ArticleRepository
    private let placeRepo: any PlaceRepository
    private let tipRepo: any TipRepository

    init(
        networkMonitor: any NetworkMonitoring = NetworkMonitor.shared,
        client: ContentClient = ContentClient.shared,
        articleRepo: any ArticleRepository = RemoteArticleRepository(
            client: ContentClient.shared,
            cache: FileCacheStore.shared
        ),
        placeRepo: any PlaceRepository = RemotePlaceRepository(
            client: ContentClient.shared,
            cache: FileCacheStore.shared
        ),
        tipRepo: any TipRepository = RemoteTipRepository(
            client: ContentClient.shared,
            cache: FileCacheStore.shared
        )
    ) {
        self.networkMonitor = networkMonitor
        self.client = client
        self.articleRepo = articleRepo
        self.placeRepo = placeRepo
        self.tipRepo = tipRepo
    }

    var isOnline: Bool { networkMonitor.isOnline }

    func loadInitialVersions() async {
        let manifest = await client.bundledManifest()
        if let version = manifest?.contentVersion {
            contentVersion = version
            storedContentVersion = version
        } else {
            contentVersion = await client.bundledContentVersion
            storedContentVersion = contentVersion
        }
        packageVersion = manifest?.cities.first?.version ?? "—"
        storedPackageVersion = packageVersion
    }

    func refreshContent() async {
        isRefreshing = true
        errorMessage = nil
        do {
            let manifest = try await client.fetchManifest()
            contentVersion = manifest.contentVersion
            storedContentVersion = manifest.contentVersion
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            formatter.locale = Locale(identifier: "en_US_POSIX")
            lastRefreshDate = formatter.string(from: Date())
            storedLastRefreshDate = lastRefreshDate

            // Save content incrementally so partial failures don't lose data
            _ = try? await articleRepo.fetchLatestArticles()
            _ = try? await placeRepo.fetchPlaces()
            _ = try? await tipRepo.fetchTips()

            if let summary = manifest.cities.first {
                packageVersion = summary.version
                storedPackageVersion = summary.version
            }
            errorMessage = nil
        } catch {
            errorMessage = "Refresh failed: \(error.localizedDescription)"
        }
        isRefreshing = false
    }
}
