import Foundation

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var articles: [ArticleSummary] = []
    @Published var places: [Place] = []
    @Published var tips: [Tip] = []
    @Published var searchText = ""

    func load() async {
        articles = (try? FileCacheStore.shared.loadArticles()) ?? []
        places = (try? FileCacheStore.shared.loadPlaces()) ?? []
        tips = (try? FileCacheStore.shared.loadTips()) ?? []
    }

    struct SearchResults {
        let articles: [ArticleSummary]
        let places: [Place]
        let tips: [Tip]
    }

    func search(_ query: String) -> SearchResults {
        guard !query.isEmpty else { return SearchResults(articles: [], places: [], tips: []) }
        let q = query.lowercased()
        return SearchResults(
            articles: articles.filter {
                $0.title.lowercased().contains(q) ||
                $0.summary.lowercased().contains(q) ||
                $0.tags.contains { $0.lowercased().contains(q) }
            },
            places: places.filter {
                $0.name.lowercased().contains(q) ||
                $0.category.lowercased().contains(q) ||
                $0.district.lowercased().contains(q) ||
                $0.tags.contains { $0.lowercased().contains(q) } ||
                $0.address.lowercased().contains(q)
            },
            tips: tips.filter {
                $0.title.lowercased().contains(q) ||
                $0.body.lowercased().contains(q) ||
                $0.category.lowercased().contains(q)
            }
        )
    }
}