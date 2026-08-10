import Foundation

enum CacheStore {
    static func cacheDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("cache", isDirectory: true)
    }

    static func articlesDirectory() -> URL {
        cacheDirectory().appendingPathComponent("articles", isDirectory: true)
    }

    static func articleFile(slug: String) -> URL {
        articlesDirectory().appendingPathComponent("\(slug).json")
    }

    static func save<T: Codable>(_ value: T, to fileURL: URL) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        try data.write(to: fileURL, options: .atomic)
    }

    static func load<T: Codable>(_ type: T.Type, from fileURL: URL) throws -> T {
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    static func saveArticles(_ articles: [ArticleSummary]) async throws {
        for article in articles {
            try save(article, to: articleFile(slug: article.slug))
        }
    }

    static func loadArticle(slug: String) throws -> ArticleSummary? {
        let fileURL = articleFile(slug: slug)
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        return try load(ArticleSummary.self, from: fileURL)
    }

    static func loadArticles() throws -> [ArticleSummary] {
        let directory = articlesDirectory()
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let urls = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        return urls.compactMap { url in
            try? load(ArticleSummary.self, from: url)
        }
    }

    static func savePlaces(_ places: [Place]) async throws {
        let fileURL = cacheDirectory().appendingPathComponent("places.json")
        try save(places, to: fileURL)
    }

    static func loadPlaces() throws -> [Place] {
        let fileURL = cacheDirectory().appendingPathComponent("places.json")
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        return try load([Place].self, from: fileURL)
    }

    static func saveTips(_ tips: [Tip]) async throws {
        let fileURL = cacheDirectory().appendingPathComponent("tips.json")
        try save(tips, to: fileURL)
    }

    static func loadTips() throws -> [Tip] {
        let fileURL = cacheDirectory().appendingPathComponent("tips.json")
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        return try load([Tip].self, from: fileURL)
    }

    static func manifestVersionFile() -> URL {
        cacheDirectory().appendingPathComponent("bundled-manifest-seeded.json")
    }

    static func seedFromBundledManifestIfNeeded() async {
        guard !FileManager.default.fileExists(atPath: manifestVersionFile().path) else { return }
        await seedFromBundledManifest()
    }

    @available(iOS 15.0, macOS 12.0, *)
    static func seedFromBundledManifest() async {
        let manifest = ContentClient.bundledManifest()
        let contentVersion = manifest?.contentVersion ?? ContentClient.bundledContentVersion
        let packageVersion = manifest?.cities.first?.version
        do {
            try await saveArticles(ContentClient.bundledArticles())
            try await savePlaces(ContentClient.bundledPlaces())
            try await saveTips(ContentClient.bundledTips())
            try? FileManager.default.createDirectory(at: cacheDirectory(), withIntermediateDirectories: true)
            try? "{}".write(to: manifestVersionFile(), atomically: true, encoding: .utf8)
            UserDefaults.standard.set(contentVersion, forKey: "contentVersion")
            if let packageVersion {
                UserDefaults.standard.set(packageVersion, forKey: "packageVersion")
            }
        } catch {
            print("Bundled manifest seed failed: \(error.localizedDescription)")
        }
    }
}
