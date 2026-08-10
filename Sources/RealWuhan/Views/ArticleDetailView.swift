import SwiftUI

@MainActor
final class ArticleDetailViewModel: ObservableObject {
    @Published var article: Article?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var source: ContentSource = .unknown

    enum ContentSource { case unknown, bundled, remote }

    func load(article summary: ArticleSummary) async {
        isLoading = true
        defer { isLoading = false }

        let bundled = ContentClient.article(from: summary)
        self.article = bundled
        self.source = .bundled

        do {
            let remote = try await ContentClient.fetchArticleDetail(slug: summary.slug)
            if let remote {
                self.article = remote
                self.source = .remote
            }
            self.errorMessage = nil
        } catch {
            if bundled.bodyBlocks?.isEmpty ?? true {
                self.source = .unknown
                self.errorMessage = "Article unavailable. Open on realwuhan.com for the full text."
            } else {
                self.source = .bundled
                self.errorMessage = "Showing offline copy."
            }
        }
    }
}

struct ArticleDetailView: View {
    let article: ArticleSummary
    @State private var viewModel = ArticleDetailViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            Group {
                if viewModel.isLoading && viewModel.article == nil {
                    loadingView
                } else if let detail = viewModel.article {
                    articleContent(detail)
                } else if let error = viewModel.errorMessage {
                    errorView(error: error)
                }
            }
            .padding(.horizontal, DesignSystem.Space.lg)
            .padding(.top, DesignSystem.Space.sm)
            .padding(.bottom, DesignSystem.Space.xxl)
        }
        .navigationTitle("Story")
        .navigationBarTitleDisplayMode(.inline)
        .modernListBackground()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let url = ContentClient.canonicalURL(for: article) {
                    ShareLink(item: url)
                        .tint(DesignSystem.accent)
                }
            }
            ToolbarItem(placement: .bottomBar) {
                if let url = ContentClient.canonicalURL(for: article) {
                    Button {
                        openURL(url)
                    } label: {
                        Label("Open on realwuhan.com", systemImage: "safari")
                    }
                    .tint(DesignSystem.accent)
                }
            }
        }
        .task { await viewModel.load(article: article) }
    }

    // MARK: - Content

    @ViewBuilder
    private func articleContent(_ article: Article) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.lg) {
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(article.title)
                    .font(DesignSystem.Typeface.title2)
                    .foregroundStyle(DesignSystem.textPrimary)

                Text("Updated \(FormattingHelpers.shortDateString(from: article.updatedAt))")
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.textTertiary)
            }

            if let combined = combinedBodyText(for: article), !combined.isEmpty {
                FormattingHelpers.renderedBodyText(combined)
                    .font(DesignSystem.Typeface.body)
                    .foregroundStyle(DesignSystem.textPrimary)
                    .textSelection(.enabled)
            }

            if let url = ContentClient.canonicalURL(for: article) {
                Button {
                    openURL(url)
                } label: {
                    Label("Open on realwuhan.com", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(DesignSystem.accent)
                .padding(.top, DesignSystem.Space.md)
            }
        }
        .padding(DesignSystem.Space.lg)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                .fill(DesignSystem.card)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                        .stroke(DesignSystem.divider, lineWidth: 0.5)
                )
        )
    }

    private func combinedBodyText(for article: Article) -> String? {
        let blocks = article.bodyBlocks ?? []
        guard !blocks.isEmpty else { return nil }
        let combined = blocks.compactMap { $0.value }.joined(separator: "\n\n")
        return combined.isEmpty ? nil : combined
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            ProgressView()
                .tint(DesignSystem.accent)
            Text("Loading article…")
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
            if let url = ContentClient.canonicalURL(for: article) {
                Link("Open on realwuhan.com", destination: url)
                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                    .tint(DesignSystem.accent)
            }
        }
        .padding(DesignSystem.Space.lg)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                .fill(DesignSystem.card)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                        .stroke(DesignSystem.divider, lineWidth: 0.5)
                )
        )
    }
}
