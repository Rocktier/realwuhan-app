import SwiftUI

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var manifest: ContentManifest?
    @Published var bundledContentVersion = "?"
    @Published var isLoading = false
    @Published var errorMessage: String?

    @Published var appVersion: String = {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }()

    var featuredArticle: ArticleSummary? {
        manifest?.latestArticles.first ?? (try? FileCacheStore.shared.loadArticles())?.first
    }

    private let client: ContentClient

    init(client: ContentClient = ContentClient.shared) {
        self.client = client
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        let manifest = await client.bundledManifest()
        self.manifest = manifest
        await applyVersions(from: manifest)
    }

    @MainActor
    private func applyVersions(from manifest: ContentManifest?) async {
        self.bundledContentVersion = await client.bundledContentVersion
    }
}

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @StateObject private var searchVM = SearchViewModel()
    @StateObject private var favStore = FavoritesStore.shared
    @StateObject private var favVM = FavoritesViewModel()
    @Binding var tabSelection: ContentView.Tab
    @State private var results = SearchViewModel.SearchResults(articles: [], places: [], tips: [])

    var body: some View {
        NavigationStack {
            if searchVM.searchText.isEmpty {
                homeContent
            } else {
                searchResultsView
            }
        }
        .searchable(text: $searchVM.searchText, prompt: "Search articles, places, tips…")
        .task {
            await searchVM.load()
            results = searchVM.search(searchVM.searchText)
        }
        .onChange(of: searchVM.searchText) { _, newValue in
            results = searchVM.search(newValue)
        }
    }

    @ViewBuilder
    private var searchResultsView: some View {
        List {
            if !results.articles.isEmpty {
                Section("Articles") {
                    ForEach(results.articles) { article in
                        NavigationLink {
                            ArticleDetailView(article: article)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(article.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                    .lineLimit(2)
                                if let excerpt = searchVM.excerpt(for: article, matching: searchVM.searchText) {
                                    Text(excerpt)
                                        .font(DesignSystem.Typeface.caption)
                                        .foregroundStyle(DesignSystem.textSecondary)
                                        .lineLimit(2)
                                } else {
                                    Text(article.summary)
                                        .font(DesignSystem.Typeface.caption)
                                        .foregroundStyle(DesignSystem.textTertiary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                }
            }
            if !results.places.isEmpty {
                Section("Places") {
                    ForEach(results.places) { place in
                        NavigationLink {
                            PlaceDetailView(place: place)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.name)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Text("\(place.category) · \(place.district)")
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                        }
                    }
                }
            }
            if !results.tips.isEmpty {
                Section("Tips") {
                    ForEach(results.tips) { tip in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tip.title)
                                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                .foregroundStyle(DesignSystem.textPrimary)
                            Text(tip.body)
                                .font(DesignSystem.Typeface.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                                .lineLimit(2)
                        }
                    }
                }
            }
            if results.articles.isEmpty && results.places.isEmpty && results.tips.isEmpty {
                #if os(iOS)
                ContentUnavailableView.search(text: searchVM.searchText)
                #else
                ContentUnavailableView("No Results", systemImage: "magnifyingglass")
                #endif
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.immediately)
        #endif
    }

    private var homeContent: some View {
            ScrollView {
                VStack(spacing: DesignSystem.Space.xl) {
                    heroHeader

                    if let article = viewModel.featuredArticle {
                        featuredCard(article)
                    }

                    quickAccessSection

                    bookmarksSection

                    footerNote
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl + 56)
            }
            .navigationTitle("RealWuhan")
            .modernListBackground()
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.body.weight(.medium))
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .tint(DesignSystem.accent)
                    .accessibilityLabel("Settings")
                }
                #endif
            }
            .task { await viewModel.load() }
    }

    // MARK: - Featured

    @ViewBuilder
    private func featuredCard(_ article: ArticleSummary) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            if let cover = article.images?.first {
                BundledArticleImage(path: cover.src, alt: cover.alt)
                    .frame(maxWidth: .infinity)
                    .frame(height: 168)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.sm, style: .continuous))
                    .accessibilityHidden(true)
            }

            HStack(spacing: DesignSystem.Space.xs) {
                Rectangle()
                    .fill(DesignSystem.accent)
                    .frame(width: 18, height: 2)
                Text("FEATURED")
                    .font(DesignSystem.Typeface.overline)
                    .tracking(1.6)
                    .foregroundStyle(DesignSystem.accent)
            }

            Text(article.title)
                .font(DesignSystem.Typeface.title2)
                .foregroundStyle(DesignSystem.textPrimary)
                .lineLimit(3)

            Text(article.summary)
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
                .lineLimit(3)

            Rectangle()
                .fill(DesignSystem.divider)
                .frame(height: 0.5)
                .padding(.top, DesignSystem.Space.xs)

            HStack(spacing: DesignSystem.Space.sm) {
                Text(FormattingHelpers.shortDateString(from: article.publishedAt))
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.textTertiary)

                Spacer()

                if let url = ContentClient.shared.canonicalURL(for: article) {
                    Link(destination: url) {
                        HStack(spacing: 4) {
                            Text("Read the guide")
                            Image(systemName: "arrow.up.right")
                        }
                        .font(DesignSystem.Typeface.caption.weight(.semibold))
                        .foregroundStyle(DesignSystem.accent)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Space.lg)
        .nothingCard()
    }

    // MARK: - Hero header

    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            Image("HeroBridge")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 210)
                .clipped()
                .overlay(
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.0), location: 0.30),
                            .init(color: .black.opacity(0.72), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            VStack(alignment: .leading, spacing: 4) {
                Text("WUHAN · CHINA")
                    .font(.caption2.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.88))
                Text("The city between two rivers")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous))
        .accessibilityHidden(true)
    }

    // MARK: - Quick access

    @ViewBuilder
    private var quickAccessSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Explore")

            HStack(spacing: DesignSystem.Space.sm) {
                quickTile(icon: "book", title: "Stories", subtitle: "City guides", tab: .stories)
                quickTile(icon: "mappin.and.ellipse", title: "Places", subtitle: "Landmarks", tab: .places)
                quickTile(icon: "cross.case", title: "Survival", subtitle: "Arrival tips", tab: .survival)
            }
        }
    }

    @ViewBuilder
    private func quickTile(icon: String, title: String, subtitle: String, tab: ContentView.Tab) -> some View {
        Button {
            tabSelection = tab
        } label: {
            VStack(spacing: DesignSystem.Space.sm) {
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundStyle(DesignSystem.accent)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(DesignSystem.accentLight))
                Text(title)
                    .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                    .foregroundStyle(DesignSystem.textPrimary)
                Text(subtitle)
                    .font(DesignSystem.Typeface.caption2)
                    .foregroundStyle(DesignSystem.textTertiary)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignSystem.Space.md)
            .nothingCard(cornerRadius: DesignSystem.Radius.md)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Footer

    @ViewBuilder
    private var footerNote: some View {
        VStack(spacing: 6) {
            Text("Curated by locals · Works completely offline")
                .font(DesignSystem.Typeface.caption)
                .foregroundStyle(DesignSystem.textTertiary)
            Text("Wuhan, Hubei · v\(viewModel.appVersion) · content \(viewModel.bundledContentVersion)")
                .font(DesignSystem.Typeface.caption2)
                .foregroundStyle(DesignSystem.textTertiary.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, DesignSystem.Space.sm)
    }

    // MARK: - Bookmarks section

    @ViewBuilder
    private var bookmarksSection: some View {
        if !favStore.isEmpty {
            VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                DesignSystem.sectionLabel("Bookmarks")

                VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                    ForEach(favStore.recentItems) { item in
                        HStack(spacing: DesignSystem.Space.sm) {
                            Image(systemName: iconForFavoriteType(item.type))
                                .font(.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                    .lineLimit(1)
                                Text(item.summary)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button {
                                favStore.remove(item.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if favStore.totalCount > 5 {
                        NavigationLink {
                            BookmarksListView()
                        } label: {
                            Text("View all (\(favStore.totalCount))")
                                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                .foregroundStyle(DesignSystem.textTertiary)
                        }
                    }
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            }
        }
    }

    private func iconForFavoriteType(_ type: FavoriteItem.FavoriteType) -> String {
        switch type {
        case .article: return "book"
        case .place: return "mappin"
        case .tip: return "lightbulb"
        }
    }
}
