import Foundation

protocol ArticleRepository {
    func fetchLatestArticles() async throws -> [ArticleSummary]
    func fetchArticleDetail(slug: String) async throws -> Article?
    func offlineFirstArticles() async throws -> [ArticleSummary]
}

struct RemoteArticleRepository: ArticleRepository {
    private let client: ContentClient
    private let cache: FileCacheStore

    init(client: ContentClient, cache: FileCacheStore) {
        self.client = client
        self.cache = cache
    }

    func fetchLatestArticles() async throws -> [ArticleSummary] {
        let articles = try await client.fetchArticles()
        try? await cache.saveArticles(articles)
        return articles
    }

    func fetchArticleDetail(slug: String) async throws -> Article? {
        try await client.fetchArticleDetail(slug: slug)
    }

    func offlineFirstArticles() async throws -> [ArticleSummary] {
        if let cached = try? cache.loadArticles(), !cached.isEmpty {
            return cached
        }
        let articles = await client.bundledArticles()
        // Warm the cache on first offline load so later launches survive without the bundle.
        if !articles.isEmpty {
            try? await cache.saveArticles(articles)
        }
        return articles
    }
}

struct BundledArticleRepository: ArticleRepository {
    private let client: ContentClient

    init(client: ContentClient) {
        self.client = client
    }

    func fetchLatestArticles() async throws -> [ArticleSummary] {
        await client.bundledArticles()
    }

    func fetchArticleDetail(slug: String) async throws -> Article? {
        guard let url = client.latestBundledContentURL(for: "articles/\(slug)") else { return nil }
        let data = try Data(contentsOf: url)
        return try client.decoder.decode(Article.self, from: data)
    }

    func offlineFirstArticles() async throws -> [ArticleSummary] {
        await client.bundledArticles()
    }
}
