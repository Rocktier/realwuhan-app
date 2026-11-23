import Foundation
import SwiftUI

@MainActor
final class SettingsViewModel: ObservableObject {
    @AppStorage("contentVersion") private var storedContentVersion = ""
    @AppStorage("lastRefreshDate") private var storedLastRefreshDate = ""

    @Published var contentVersion = ""
    @Published var lastRefreshDate = ""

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
        // First try persisted versions from previous refreshes
        if !storedContentVersion.isEmpty {
            contentVersion = storedContentVersion
            lastRefreshDate = storedLastRefreshDate
            return
        }
        // Fall back to bundled manifest
        let manifest = await client.bundledManifest()
        if let version = manifest?.contentVersion {
            contentVersion = version
            storedContentVersion = version
        } else {
            contentVersion = await client.bundledContentVersion
            storedContentVersion = contentVersion
        }
    }

}
