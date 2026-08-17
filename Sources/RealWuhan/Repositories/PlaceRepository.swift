import Foundation

protocol PlaceRepository {
    func fetchPlaces() async throws -> [Place]
    func offlineFirstPlaces() async throws -> [Place]
}

struct RemotePlaceRepository: PlaceRepository {
    private let client: ContentClient
    private let cache: FileCacheStore

    init(client: ContentClient, cache: FileCacheStore) {
        self.client = client
        self.cache = cache
    }

    func fetchPlaces() async throws -> [Place] {
        let places = try await client.fetchPlaces()
        try? await cache.savePlaces(places)
        return places
    }

    func offlineFirstPlaces() async throws -> [Place] {
        if let cached = try? cache.loadPlaces(), !cached.isEmpty {
            return cached
        }
        return await client.bundledPlaces()
    }
}

struct BundledPlaceRepository: PlaceRepository {
    private let client: ContentClient

    init(client: ContentClient) {
        self.client = client
    }

    func fetchPlaces() async throws -> [Place] {
        await client.bundledPlaces()
    }

    func offlineFirstPlaces() async throws -> [Place] {
        await client.bundledPlaces()
    }
}
