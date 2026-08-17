import Foundation

actor ContentClient {
    static let shared = ContentClient()

    let session: URLSession
    nonisolated let decoder: JSONDecoder

    init(
        session: URLSession = {
            let config = URLSessionConfiguration.default
            config.urlCache = URLCache(memoryCapacity: 10_000_000, diskCapacity: 50_000_000, diskPath: "pocketwuhan-cache")
            config.requestCachePolicy = .returnCacheDataElseLoad
            return URLSession(configuration: config)
        }(),
        decoder: JSONDecoder = {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return decoder
        }()
    ) {
        self.session = session
        self.decoder = decoder
    }

    func bootstrapOfflineCacheOnce() {
        guard FileManager.default.fileExists(atPath: FileCacheStore.shared.manifestVersionFile().path) else {
            Task { await FileCacheStore.shared.seedFromBundledManifest() }
            return
        }
    }

    func offlineFirstArticles() async -> [ArticleSummary] {
        if let cached = try? FileCacheStore.shared.loadArticles(), !cached.isEmpty {
            return cached
        }
        return bundledArticles()
    }

    func offlineFirstPlaces() async -> [Place] {
        if let cached = try? FileCacheStore.shared.loadPlaces(), !cached.isEmpty {
            return cached
        }
        return bundledPlaces()
    }

    func offlineFirstTips() async -> [Tip] {
        if let cached = try? FileCacheStore.shared.loadTips(), !cached.isEmpty {
            return cached
        }
        return bundledTips()
    }

    func fetchManifest() async throws -> ContentManifest {
        let url = Config.baseURL.appendingPathComponent(Config.manifestPath)
        let (data, _) = try await session.data(from: url)
        return try decoder.decode(ContentManifest.self, from: data)
    }

    func fetchArticles() async throws -> [ArticleSummary] {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/articles.json")
        let (data, _) = try await session.data(from: url)
        return try decoder.decode([ArticleSummary].self, from: data)
    }

    func fetchPlaces() async throws -> [Place] {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/places.json")
        let (data, _) = try await session.data(from: url)
        return try decoder.decode([Place].self, from: data)
    }

    func fetchTips() async throws -> [Tip] {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/tips.json")
        let (data, _) = try await session.data(from: url)
        return try decoder.decode([Tip].self, from: data)
    }

    func fetchArticleDetail(slug: String) async throws -> Article? {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/articles/\(slug).json")
        let (data, _) = try await session.data(from: url)
        return try decoder.decode(Article.self, from: data)
    }

    var bundledContentVersion: String {
        contentVersionString(from: bundledManifest()?.contentVersion)
    }

    func bundledManifest() -> ContentManifest? {
        guard let url = latestBundledContentURL(for: "content-manifest") else { return nil }
        let data = try? Data(contentsOf: url)
        return data.flatMap { try? decoder.decode(ContentManifest.self, from: $0) }
    }

    func contentVersionString(from raw: String?) -> String {
        guard let raw else { return "?" }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "?" }
        return trimmed
    }

    func bundledArticles() -> [ArticleSummary] {
        fetchLocalWrapperList("articles.json") ?? []
    }

    func bundledPlaces() -> [Place] {
        fetchLocalWrapperList("places.json") ?? []
    }

    func bundledTips() -> [Tip] {
        fetchLocalWrapperList("tips.json") ?? []
    }

    nonisolated func canonicalURL(for article: ArticleSummary) -> URL? {
        let urlString = article.canonicalURL ?? article.website ?? article.contentURL?.absoluteString ?? "https://realwuhan.com/posts/\(article.slug).html"
        return URL(string: urlString)
    }

    nonisolated func latestBundledContentURL(for filename: String) -> URL? {
        let candidates = (try? FileManager.default.contentsOfDirectory(at: Bundle.main.resourceURL!, includingPropertiesForKeys: nil)) ?? []
        let versioned = candidates
            .filter { $0.hasDirectoryPath && $0.lastPathComponent.hasPrefix("v") }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
        for folder in versioned {
            let url = folder.appendingPathComponent(filename).appendingPathExtension("json")
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
        }
        return Bundle.main.url(forResource: filename, withExtension: "json")
    }

    private func fetchLocalWrapperList<T: Codable>(_ filename: String) -> [T]? {
        guard let url = latestBundledContentURL(for: filename) else { return nil }
        let data = try? Data(contentsOf: url)
        guard let data else { return nil }
        let wrapper = try? decoder.decode(ContentListWrapper<T>.self, from: data)
        return wrapper?.items
    }
}
