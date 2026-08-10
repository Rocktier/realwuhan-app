import SwiftUI

@MainActor
final class SurvivalViewModel: ObservableObject {
    @Published var tips: [Tip] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isOnline = false
    @Published var searchQuery = ""
    private var loadTask: Task<Void, Never>?

    deinit { loadTask?.cancel() }

    var filteredTips: [Tip] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return sortedTips }
        return sortedTips.filter { tip in
            tip.title.lowercased().contains(query) ||
            tip.body.lowercased().contains(query) ||
            tip.category.lowercased().contains(query)
        }
    }

    var hasSearchText: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var sortedTips: [Tip] {
        let order = ["high": 0, "medium": 1, "low": 2]
        return tips.sorted { (order[$0.priority.lowercased()] ?? 3) < (order[$1.priority.lowercased()] ?? 3) }
    }

    func load() async {
        await cancelScheduledLoad()
        loadTask = Task { [weak self] in
            guard let self else { return }
            await MainActor.run { self.isLoading = true }
            do {
                let remote = try await ContentClient.fetchTips()
                await MainActor.run {
                    self.tips = remote
                    self.isOnline = true
                    self.errorMessage = nil
                }
                try? await CacheStore.saveTips(remote)
            } catch {
                let cached = await ContentClient.offlineFirstTips()
                await MainActor.run {
                    self.tips = cached
                    self.isOnline = false
                    self.errorMessage = cached.isEmpty ? error.localizedDescription : nil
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
}

struct SurvivalView: View {
    @State private var viewModel = SurvivalViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignSystem.Space.md) {
                    if viewModel.isLoading && viewModel.tips.isEmpty {
                        loadingView
                    } else if let error = viewModel.errorMessage, viewModel.tips.isEmpty {
                        errorView(error: error)
                    } else if viewModel.filteredTips.isEmpty {
                        if viewModel.hasSearchText {
                            searchEmptyState
                        } else {
                            emptyState
                        }
                    } else {
                        ForEach(viewModel.filteredTips) { tip in
                            tipCard(tip)
                        }
                    }
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl)
            }
            .navigationTitle("Survival")
            .navigationBarTitleDisplayMode(.large)
            .modernListBackground()
            .dsOfflineBanner(isOnline: viewModel.isOnline, message: viewModel.isOnline ? "" : "Offline: showing cached tips")
            .searchable(text: $viewModel.searchQuery, placement: .navigationBarDrawer, prompt: "Search tips")
            .refreshable { await viewModel.load() }
            .task { await viewModel.load() }
        }
    }

    // MARK: - Tip card

    @ViewBuilder
    private func tipCard(_ tip: Tip) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text(tip.title)
                    .font(DesignSystem.Typeface.headline)
                    .foregroundStyle(DesignSystem.textPrimary)
                Spacer()
                priorityBadge(tip.priority)
            }

            tipBodyWithPhoneLinks(tip.body)

            Label(tip.category.capitalized, systemImage: categoryIcon(tip.category))
                .font(DesignSystem.Typeface.caption)
                .foregroundStyle(DesignSystem.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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

    /// Renders tip body text with tappable phone numbers for emergency calls.
    @ViewBuilder
    private func tipBodyWithPhoneLinks(_ text: String) -> some View {
        let phonePattern = #"\b(110|120|119|12395|12320)\b"#
        let regex = try? NSRegularExpression(pattern: phonePattern)
        let nsText = text as NSString
        let matches = regex?.matches(in: text, range: NSRange(location: 0, length: nsText.length)) ?? []

        if matches.isEmpty {
            Text(text)
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
        } else {
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(text)
                    .font(DesignSystem.Typeface.subheadline)
                    .foregroundStyle(DesignSystem.textSecondary)

                HStack(spacing: DesignSystem.Space.sm) {
                    ForEach(matches, id: \.range.location) { match in
                        let number = nsText.substring(with: match.range)
                        let label = emergencyLabel(for: number)
                        Button {
                            if let url = URL(string: "tel:\(number)") {
                                openURL(url)
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "phone.fill")
                                    .font(.caption2)
                                Text("\(label) \(number)")
                                    .font(DesignSystem.Typeface.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(DesignSystem.warmRed.opacity(0.12))
                            .foregroundStyle(DesignSystem.warmRed)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func emergencyLabel(for number: String) -> String {
        switch number {
        case "110": return "Police"
        case "120": return "Ambulance"
        case "119": return "Fire"
        case "12395": return "Maritime"
        case "12320": return "Health"
        default: return "Call"
        }
    }

    private func categoryIcon(_ category: String) -> String {
        switch category.lowercased() {
        case "transport": return "tram.fill"
        case "payment": return "creditcard.fill"
        case "connectivity": return "wifi"
        case "language": return "character.bubble.fill"
        case "safety": return "exclamationmark.shield.fill"
        case "health": return "cross.case.fill"
        case "gear": return "powerplug.fill"
        case "facilities": return "toilet.fill"
        default: return "tag.fill"
        }
    }

    @ViewBuilder
    private func priorityBadge(_ priority: String) -> some View {
        switch priority.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) {
        case "high":
            Text("High")
                .font(DesignSystem.Typeface.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(DesignSystem.warmRed.opacity(0.12))
                .foregroundStyle(DesignSystem.warmRed)
                .clipShape(Capsule())
        case "medium":
            Text("Helpful")
                .font(DesignSystem.Typeface.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(DesignSystem.accent.opacity(0.12))
                .foregroundStyle(DesignSystem.accent)
                .clipShape(Capsule())
        default:
            EmptyView()
        }
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            ProgressView()
                .tint(DesignSystem.accent)
            Text("Loading survival tips…")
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

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: "shield")
                .font(.system(size: 36))
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No survival tips yet")
                .font(DesignSystem.Typeface.headline)
                .foregroundStyle(DesignSystem.textPrimary)
            Text("Pull to refresh when online.")
                .font(DesignSystem.Typeface.subheadline)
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
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }
}
