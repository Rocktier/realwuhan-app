import SwiftUI

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var manifest: ContentManifest?
    @Published var bundledContentVersion = "?"
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var remoteRefreshDate: Date?
    @Published var packageVersion: String?

    @Published var appVersion: String = {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }()

    let packageViewModel: PackageViewModel

    var featuredArticle: ArticleSummary? {
        manifest?.latestArticles.first ?? (try? FileCacheStore.shared.loadArticles())?.first
    }

    var isOnline: Bool {
        NetworkMonitor.shared.isOnline
    }

    private let articleRepo: ArticleRepository
    private let client: ContentClient

    init(
        client: ContentClient = ContentClient.shared,
        articleRepo: ArticleRepository = RemoteArticleRepository(
            client: ContentClient.shared,
            cache: FileCacheStore.shared
        ),
        packageViewModel: PackageViewModel? = nil
    ) {
        self.client = client
        self.articleRepo = articleRepo
        self.packageViewModel = packageViewModel ?? PackageViewModel()
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await client.fetchManifest()
            self.manifest = result
            await applyVersions(from: result)
            self.remoteRefreshDate = Date()
            UserDefaults.standard.set(self.remoteRefreshDate, forKey: "remoteContentDate")
            self.errorMessage = nil
        } catch {
            self.manifest = await client.bundledManifest()
            await applyVersions(from: manifest)
            self.remoteRefreshDate = nil
            UserDefaults.standard.removeObject(forKey: "remoteContentDate")
            self.errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func applyVersions(from manifest: ContentManifest?) async {
        self.bundledContentVersion = await client.bundledContentVersion
        self.packageVersion = manifest?.cities.first?.version
    }
}

struct HomeView: View {
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @StateObject private var viewModel = HomeViewModel()
    @StateObject private var searchVM = SearchViewModel()
    @StateObject private var favStore = FavoritesStore.shared
    @StateObject private var favVM = FavoritesViewModel()
    @Binding var tabSelection: ContentView.Tab

    var body: some View {
        NavigationStack {
            if searchVM.searchText.isEmpty {
                homeContent
            } else {
                searchResultsView
            }
        }
        .searchable(text: $searchVM.searchText, prompt: "Search articles, places, tips…")
        .task { await searchVM.load() }
    }

    @ViewBuilder
    private var searchResultsView: some View {
        let results = searchVM.search(searchVM.searchText)
        List {
            if !results.articles.isEmpty {
                Section("Articles") {
                    ForEach(results.articles) { article in
                        NavigationLink {
                            ArticleDetailView(article: article)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(article.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                    .lineLimit(1)
                                Text(article.summary)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            if !results.places.isEmpty {
                Section("Places") {
                    ForEach(results.places) { place in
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

                    statusSection

                    offlinePackageSection

                    bookmarksSection
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl)
            }
            .navigationTitle("Pocket Wuhan")
            .modernListBackground()
            .dsOfflineBanner(isOnline: networkMonitor.isOnline, message: "Offline — showing bundled city data")
            .refreshable { await viewModel.load() }
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.load() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .medium))
                    }
                    .tint(DesignSystem.accent)
                    .dsDisabledOpacity(viewModel.isLoading)
                    .accessibilityLabel("Refresh content")
                }
                #endif
            }
            .task { await viewModel.load() }
    }

    // MARK: - Featured

    @ViewBuilder
    private func featuredCard(_ article: ArticleSummary) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text("FEATURED")
                .font(DesignSystem.Typeface.overline)
                .tracking(1.6)
                .foregroundStyle(DesignSystem.textTertiary)

            Text(article.title)
                .font(DesignSystem.Typeface.title2)
                .foregroundStyle(DesignSystem.textPrimary)
                .lineLimit(3)

            Text(article.summary)
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
                .lineLimit(3)

            HStack(spacing: DesignSystem.Space.sm) {
                Text(FormattingHelpers.shortDateString(from: article.publishedAt))
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.textTertiary)

                if let url = ContentClient.shared.canonicalURL(for: article) {
                    Link(destination: url) {
                        HStack(spacing: 4) {
                            Text("Read on realwuhan.com")
                            Image(systemName: "arrow.up.right")
                        }
                        .font(DesignSystem.Typeface.caption.weight(.medium))
                        .foregroundStyle(DesignSystem.textTertiary)
                    }
                }
            }
            .padding(.top, DesignSystem.Space.xs)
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
                .frame(height: 200)
                .clipped()
                .overlay(
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.55)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                )
            VStack(alignment: .leading, spacing: 4) {
                Text("WUHAN · CHINA")
                    .font(.caption2.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.85))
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

            HStack(spacing: DesignSystem.Space.md) {
                quickTile(icon: "book", title: "Stories", subtitle: "City guides", tab: .stories)
                quickTile(icon: "mappin.and.ellipse", title: "Places", subtitle: "Landmarks", tab: .places)
                quickTile(icon: "backpack", title: "Survival", subtitle: "Arrival tips", tab: .survival)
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
                    .font(.title2)
                    .foregroundStyle(DesignSystem.accent)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(DesignSystem.accentLight)
                    )
                Text(title)
                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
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

    @ViewBuilder
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("App status")

            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                statusRow(title: "App version", value: viewModel.appVersion)
                statusRow(title: "Content version", value: viewModel.bundledContentVersion)
                statusRow(
                    title: "Sync status",
                    value: viewModel.isOnline ? "Synced" : "Offline",
                    tint: viewModel.isOnline ? DesignSystem.warmGreen : DesignSystem.textTertiary
                )
                if let pkg = viewModel.packageVersion {
                    statusRow(title: "City package", value: pkg)
                }
            }
            .padding(DesignSystem.Space.lg)
            .nothingCard()
        }
    }

    @ViewBuilder
    private func statusRow(title: String, value: String, tint: Color = DesignSystem.textSecondary) -> some View {
        HStack {
            Text(title)
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
            Spacer()
            Text(value)
                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                .foregroundStyle(tint)
        }
    }

    // MARK: - Offline package

    @ViewBuilder
    private var offlinePackageSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Offline package")

            if viewModel.packageViewModel.isInstalled {
                VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                    HStack(spacing: DesignSystem.Space.md) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(DesignSystem.warmGreen)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Package installed")
                                .font(DesignSystem.Typeface.headline)
                                .foregroundStyle(DesignSystem.textPrimary)
                            if let v = viewModel.packageVersion {
                                Text("Version \(v)")
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                        }
                        Spacer()
                    }

                    Button(role: .destructive) {
                        viewModel.packageViewModel.remove()
                    } label: {
                        Text("Remove package")
                            .font(DesignSystem.Typeface.subheadline.weight(.medium))
                    }
                    .disabled(viewModel.packageViewModel.isDownloading)
                    .buttonStyle(.plain)
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                    VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                        Text("Download Wuhan package")
                            .font(DesignSystem.Typeface.headline)
                            .foregroundStyle(DesignSystem.textPrimary)
                    Text("Stories, places, and survival tips available without mobile data.")
                        .font(DesignSystem.Typeface.body)
                        .foregroundStyle(DesignSystem.textSecondary)

                    if !networkMonitor.isOnline {
                        Text("Connect to Wi-Fi or cellular to download.")
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.warmAmber)
                            .padding(.top, DesignSystem.Space.xs)
                    }
                    }

                    Button {
                        guard let summary = viewModel.manifest?.cities.first else { return }
                        Task { await viewModel.packageViewModel.download(from: summary.downloadURL, checksum: summary.checksum) }
                    } label: {
                        HStack {
                            if viewModel.packageViewModel.isDownloading {
                                ProgressView(value: viewModel.packageViewModel.downloadProgress)
                                    .tint(.black)
                            } else {
                                Image(systemName: "arrow.down.circle.fill")
                            }
                            Text(viewModel.packageViewModel.downloadLabel.isEmpty ? "Download" : viewModel.packageViewModel.downloadLabel)
                                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.plain)
                    .tint(.black)
                    .background(
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .fill(DesignSystem.accent)
                    )
                    .disabled(viewModel.packageViewModel.isDownloading || viewModel.isLoading || !networkMonitor.isOnline)
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            }

            if let error = viewModel.packageViewModel.errorMessage {
                Text(error)
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.warmRed)
                    .padding(.top, DesignSystem.Space.xs)
            }
        }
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
