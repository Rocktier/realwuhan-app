import Foundation

@available(iOS 15.0, macOS 12.0, *)
enum ContentClient {
    static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.urlCache = URLCache(memoryCapacity: 10_000_000, diskCapacity: 50_000_000, diskPath: "realwuhan-cache")
        config.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: config)
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    static func bootstrapOfflineCacheOnce() {
        guard FileManager.default.fileExists(atPath: CacheStore.manifestVersionFile().path) else {
            Task { await CacheStore.seedFromBundledManifest() }
            return
        }
    }

    static func offlineFirstArticles() async -> [ArticleSummary] {
        if let cached = try? CacheStore.loadArticles(), !cached.isEmpty {
            return cached
        }
        return bundledArticles()
    }

    static func offlineFirstPlaces() async -> [Place] {
        if let cached = try? CacheStore.loadPlaces(), !cached.isEmpty {
            return cached
        }
        return bundledPlaces()
    }

    static func offlineFirstTips() async -> [Tip] {
        if let cached = try? CacheStore.loadTips(), !cached.isEmpty {
            return cached
        }
        return bundledTips()
    }

    @available(iOS 15.0, macOS 12.0, *)
    static func fetchManifest() async throws -> ContentManifest {
        let url = Config.baseURL.appendingPathComponent(Config.manifestPath)
        let (data, _) = try await session.data(from: url)
        return try ContentClient.decoder.decode(ContentManifest.self, from: data)
    }

    @available(iOS 15.0, macOS 12.0, *)
    static func fetchArticles() async throws -> [ArticleSummary] {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/articles.json")
        let (data, _) = try await session.data(from: url)
        return try ContentClient.decoder.decode([ArticleSummary].self, from: data)
    }

    @available(iOS 15.0, macOS 12.0, *)
    static func fetchPlaces() async throws -> [Place] {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/places.json")
        let (data, _) = try await session.data(from: url)
        return try ContentClient.decoder.decode([Place].self, from: data)
    }

    @available(iOS 15.0, macOS 12.0, *)
    static func fetchTips() async throws -> [Tip] {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/tips.json")
        let (data, _) = try await session.data(from: url)
        return try ContentClient.decoder.decode([Tip].self, from: data)
    }

    @available(iOS 15.0, macOS 12.0, *)
    static func fetchArticleDetail(slug: String) async throws -> Article? {
        let url = Config.baseURL.appendingPathComponent("\(Config.contentPath)/articles/\(slug).json")
        let (data, _) = try await session.data(from: url)
        return try ContentClient.decoder.decode(Article.self, from: data)
    }

    static var bundledContentVersion: String {
        contentVersionString(from: bundledManifest()?.contentVersion)
    }

    static func bundledManifest() -> ContentManifest? {
        guard let url = latestBundledContentURL(for: "content-manifest") else { return nil }
        let data = try? Data(contentsOf: url)
        return data.flatMap { try? ContentClient.decoder.decode(ContentManifest.self, from: $0) }
    }

    static func contentVersionString(from raw: String?) -> String {
        guard let raw else { return "?" }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "?" }
        return trimmed
    }

    static func bundledArticles() -> [ArticleSummary] {
        fetchLocalWrapperList("articles.json") ?? []
    }

    static func bundledPlaces() -> [Place] {
        fetchLocalWrapperList("places.json") ?? []
    }

    static func bundledTips() -> [Tip] {
        fetchLocalWrapperList("tips.json") ?? []
    }

    static func article(from summary: ArticleSummary) -> Article {
        summary
    }

    private static func fetchLocalWrapperList<T: Codable>(_ filename: String) -> [T]? {
        guard let url = latestBundledContentURL(for: filename) else { return nil }
        let data = try? Data(contentsOf: url)
        guard let data else { return nil }
        let wrapper = try? ContentClient.decoder.decode(ContentListWrapper<T>.self, from: data)
        return wrapper?.items
    }

    static func canonicalURL(for article: ArticleSummary) -> URL? {
        let urlString = article.canonicalURL ?? article.website ?? article.contentURL?.absoluteString ?? "https://realwuhan.com/posts/\(article.slug).html"
        return URL(string: urlString)
    }

    private static func latestBundledContentURL(for filename: String) -> URL? {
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
}
