import SwiftUI

@MainActor
final class ArticleListViewModel: ObservableObject {
    @Published var articles: [ArticleSummary] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isOnline = false
    @Published var searchQuery = ""
    private var loadTask: Task<Void, Never>?
    private let repository: ArticleRepository

    init(repository: ArticleRepository = RemoteArticleRepository(
        client: ContentClient.shared,
        cache: FileCacheStore.shared
    )) {
        self.repository = repository
    }

    deinit { loadTask?.cancel() }

    func loadBundled() async {
        if let cached = try? await repository.offlineFirstArticles() {
            articles = cached
        } else {
            articles = []
        }
        isOnline = false
        errorMessage = nil
    }

    func load() async {
        await cancelScheduledLoad()
        loadTask = Task { [weak self] in
            guard let self else { return }
            await MainActor.run { self.isLoading = true }
            do {
                let remote = try await repository.fetchLatestArticles()
                await MainActor.run {
                    self.articles = remote
                    self.isOnline = true
                    self.errorMessage = nil
                }
            } catch is CancellationError {
            } catch {
                let cached = try? await repository.offlineFirstArticles()
                await MainActor.run {
                    self.articles = cached ?? []
                    self.isOnline = false
                    self.errorMessage = cached?.isEmpty ?? true ? error.localizedDescription : "Offline — showing cached stories."
                }
            }
            await MainActor.run { self.isLoading = false }
        }
    }

    @MainActor
    func cancelScheduledLoad() async {
        loadTask?.cancel()
        loadTask = nil
    }

    var filteredArticles: [ArticleSummary] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return articles }
        return articles.filter { article in
            article.title.lowercased().contains(query) ||
            article.summary.lowercased().contains(query) ||
            article.tags.contains { $0.lowercased().contains(query) }
        }
    }

    var hasSearchText: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct ArticleListView: View {
    @State private var viewModel = ArticleListViewModel()
    @StateObject private var favStore = FavoritesStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignSystem.Space.md) {
                    if viewModel.isLoading && viewModel.articles.isEmpty {
                        loadingView
                    } else if let error = viewModel.errorMessage, viewModel.articles.isEmpty {
                        errorView(error: error)
                    } else if viewModel.filteredArticles.isEmpty {
                        if viewModel.hasSearchText {
                            searchEmptyState
                        } else {
                            emptyState
                        }
                    } else {
                        ForEach(viewModel.filteredArticles) { article in
                            NavigationLink {
                                ArticleDetailView(article: article)
                            } label: {
                                articleCard(article)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl)
            }
            .navigationTitle("Stories")
            .modernListBackground()
            .dsOfflineBanner(isOnline: viewModel.isOnline, message: viewModel.isOnline ? "" : "Offline: showing cached stories")
            #if os(iOS)
            .searchable(text: $viewModel.searchQuery, placement: .navigationBarDrawer, prompt: "Search stories")
            #else
            .searchable(text: $viewModel.searchQuery, prompt: "Search stories")
            #endif
            .refreshable { await viewModel.load() }
            .task { await viewModel.load() }
        }
    }

    // MARK: - Article card

    @ViewBuilder
    private func articleCard(_ article: ArticleSummary) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            HStack(alignment: .firstTextBaseline) {
                Text(article.title)
                    .font(DesignSystem.Typeface.headline)
                    .foregroundStyle(DesignSystem.textPrimary)
                    .lineLimit(2)
                Spacer()
                Button {
                    favStore.toggle(FavoriteItem(
                        id: article.id,
                        type: .article,
                        title: article.title,
                        summary: article.summary,
                        dateSaved: Date()
                    ))
                } label: {
                    Image(systemName: favStore.isSaved(article.id) ? "star.fill" : "star")
                        .font(.body)
                        .foregroundStyle(favStore.isSaved(article.id) ? DesignSystem.warmAmber : DesignSystem.textTertiary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Text(article.summary)
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
                .lineLimit(2)

            HStack(spacing: DesignSystem.Space.sm) {
                if let firstTag = article.tags.first {
                    Text(firstTag)
                        .font(DesignSystem.Typeface.caption2.weight(.medium))
                        .foregroundStyle(DesignSystem.textTertiary)
                }
                Spacer()
                Text(FormattingHelpers.shortDateString(from: article.publishedAt))
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Space.lg)
        .nothingCard()
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            ProgressView()
                .tint(DesignSystem.accent)
            Text("Loading stories…")
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }

    private func errorView(error: String) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            HStack(spacing: DesignSystem.Space.xs) {
                Image(systemName: "wifi.exclamationmark")
                    .foregroundStyle(DesignSystem.warmRed)
                Text(error)
                    .font(DesignSystem.Typeface.subheadline)
                    .foregroundStyle(DesignSystem.warmRed)
            }
            Button("Show bundled") {
                Task { await viewModel.loadBundled() }
            }
            .font(DesignSystem.Typeface.subheadline.weight(.medium))
            .tint(DesignSystem.textTertiary)
        }
        .padding(DesignSystem.Space.lg)
        .nothingCard()
    }

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: "book")
                .font(.system(size: 36))
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No stories yet")
                .font(DesignSystem.Typeface.headline)
                .foregroundStyle(DesignSystem.textPrimary)
            Text("Pull to refresh when online.")
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }

    private var searchEmptyState: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 36))
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No results")
                .font(DesignSystem.Typeface.headline)
                .foregroundStyle(DesignSystem.textPrimary)
            Text("Try a different search term.")
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }
}
