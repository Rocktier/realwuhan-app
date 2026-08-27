import Foundation

@MainActor
final class FavoritesViewModel: ObservableObject {
    @Published var savedArticles: [FavoriteItem] = []
    @Published var savedPlaces: [FavoriteItem] = []
    @Published var savedTips: [FavoriteItem] = []

    private let store = FavoritesStore.shared

    func load() {
        let all = store.items
        savedArticles = all.filter { $0.type == .article }
        savedPlaces = all.filter { $0.type == .place }
        savedTips = all.filter { $0.type == .tip }
    }

    var isEmpty: Bool { store.isEmpty }
    var totalCount: Int { store.totalCount }

    func remove(_ id: String) {
        store.remove(id)
        load()
    }
}