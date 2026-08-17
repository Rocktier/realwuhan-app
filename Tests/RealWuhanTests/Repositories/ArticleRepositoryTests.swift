import XCTest
@testable import RealWuhan

final class ArticleRepositoryTests: XCTestCase {
    func test_remoteArticleRepository_fetch_cachesArticles() async throws {
        let client = ContentClient.shared
        let cache = FileCacheStore.shared

        let repo = RemoteArticleRepository(client: client, cache: cache)

        let articles = try await repo.offlineFirstArticles()
        XCTAssertFalse(articles.isEmpty)

        let cached = try cache.loadArticles()
        XCTAssertFalse(cached.isEmpty)
    }
}
