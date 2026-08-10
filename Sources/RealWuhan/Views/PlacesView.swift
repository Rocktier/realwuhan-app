import SwiftUI

@MainActor
final class PlacesViewModel: ObservableObject {
    @Published var places: [Place] = []
    @Published var isLoading = false
    @Published var isOnline = false
    @Published var errorMessage: String?
    @Published var searchQuery = ""
    @Published var selectedCategory: String?
    private var loadTask: Task<Void, Never>?

    deinit { loadTask?.cancel() }

    var categories: [String] {
        let unique = Set(places.map { $0.category.capitalized })
        return Array(unique).sorted()
    }

    var filteredPlaces: [Place] {
        var result = places
        if let cat = selectedCategory {
            result = result.filter { $0.category.capitalized == cat }
        }
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return result }
        return result.filter { place in
            place.name.lowercased().contains(query) ||
            place.address.lowercased().contains(query) ||
            place.district.lowercased().contains(query) ||
            place.tags.contains { $0.lowercased().contains(query) } ||
            place.category.lowercased().contains(query)
        }
    }

    var hasSearchText: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func load() async {
        await cancelScheduledLoad()
        loadTask = Task { [weak self] in
            guard let self else { return }
            await MainActor.run { self.isLoading = true }
            do {
                let remote = try await ContentClient.fetchPlaces()
                await MainActor.run {
                    self.places = remote
                    self.isOnline = true
                    self.errorMessage = nil
                }
                try? await CacheStore.savePlaces(remote)
            } catch {
                let cached = (try? CacheStore.loadPlaces()) ?? ContentClient.bundledPlaces()
                await MainActor.run {
                    self.places = cached
                    self.isOnline = false
                    self.errorMessage = cached.isEmpty ? error.localizedDescription : "Offline — showing cached places."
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

struct PlacesView: View {
    @State private var viewModel = PlacesViewModel()
    @State private var selectedPlace: Place?
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignSystem.Space.md) {
                    if !viewModel.categories.isEmpty {
                        categoryFilter
                    }

                    if viewModel.isLoading && viewModel.places.isEmpty {
                        loadingView
                    } else if let error = viewModel.errorMessage, viewModel.places.isEmpty {
                        errorView(error: error)
                    } else if viewModel.filteredPlaces.isEmpty {
                        if viewModel.hasSearchText || viewModel.selectedCategory != nil {
                            searchEmptyState
                        } else {
                            emptyState
                        }
                    } else {
                        ForEach(viewModel.filteredPlaces) { place in
                            placeCard(place)
                        }
                    }
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl)
            }
            .navigationTitle("Places")
            .navigationBarTitleDisplayMode(.large)
            .modernListBackground()
            .dsOfflineBanner(isOnline: viewModel.isOnline, message: viewModel.isOnline ? "" : "Offline: showing cached places")
            .searchable(text: $viewModel.searchQuery, placement: .navigationBarDrawer, prompt: "Search places")
            .refreshable { await viewModel.load() }
            .task { await viewModel.load() }
        }
    }

    // MARK: - Category filter

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Space.sm) {
                categoryChip(title: "All", isSelected: viewModel.selectedCategory == nil) {
                    viewModel.selectedCategory = nil
                }
                ForEach(viewModel.categories, id: \.self) { category in
                    categoryChip(title: category, isSelected: viewModel.selectedCategory == category) {
                        viewModel.selectedCategory = category
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func categoryChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Typeface.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? DesignSystem.accent : DesignSystem.card)
                )
                .foregroundStyle(isSelected ? DesignSystem.textOnAccent : DesignSystem.textSecondary)
                .overlay(
                    Capsule()
                        .stroke(DesignSystem.divider, lineWidth: isSelected ? 0 : 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Place card

    @ViewBuilder
    private func placeCard(_ place: Place) -> some View {
        Button {
            selectedPlace = place
        } label: {
            VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                HStack(alignment: .firstTextBaseline) {
                    Text(place.name)
                        .font(DesignSystem.Typeface.headline)
                        .foregroundStyle(DesignSystem.textPrimary)
                    Spacer()
                    if place.englishFriendly == true {
                        Label("English OK", systemImage: "checkmark.seal.fill")
                            .font(DesignSystem.Typeface.caption2.weight(.medium))
                            .foregroundStyle(DesignSystem.accent)
                    }
                }

                HStack(spacing: DesignSystem.Space.xs) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundStyle(DesignSystem.accent)
                    Text(place.address)
                        .font(DesignSystem.Typeface.subheadline)
                        .foregroundStyle(DesignSystem.textSecondary)
                        .lineLimit(2)
                }

                HStack(spacing: DesignSystem.Space.md) {
                    if let hours = place.hours, !hours.isEmpty {
                        Label(hours, systemImage: "clock")
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.textTertiary)
                            .lineLimit(1)
                    }
                }

                if !place.paymentMethods.isEmpty {
                    paymentBadges(place.paymentMethods)
                }

                if let tip = place.localTips, !tip.isEmpty {
                    Text(tip)
                        .font(DesignSystem.Typeface.caption)
                        .foregroundStyle(DesignSystem.accent)
                        .lineLimit(2)
                }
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
        .buttonStyle(.plain)
        .navigationDestination(item: $selectedPlace) { placeDetail($0) }
    }

    // MARK: - Payment badges

    @ViewBuilder
    private func paymentBadges(_ methods: [String]) -> some View {
        FlexibleHStack(spacing: DesignSystem.Space.xs) {
            ForEach(methods, id: \.self) { method in
                Text(method)
                    .font(DesignSystem.Typeface.caption2.weight(.medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(paymentColor(for: method).opacity(0.1))
                    )
                    .foregroundStyle(paymentColor(for: method))
            }
        }
    }

    private func paymentColor(for method: String) -> Color {
        switch method.lowercased() {
        case "cash": return DesignSystem.warmGreen
        case "card": return DesignSystem.accent
        case "mobile pay": return DesignSystem.warmAmber
        default: return DesignSystem.textTertiary
        }
    }

    // MARK: - Place detail

    @ViewBuilder
    private func placeDetail(_ place: Place) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Space.lg) {
                Text(place.category.capitalized)
                    .font(DesignSystem.Typeface.caption.weight(.semibold))
                    .foregroundStyle(DesignSystem.accent)
                    .padding(.top, DesignSystem.Space.xs)

                Text(place.name)
                    .font(DesignSystem.Typeface.title2)
                    .foregroundStyle(DesignSystem.textPrimary)

                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    Label(place.address, systemImage: "mappin.circle.fill")
                        .foregroundStyle(DesignSystem.textSecondary)
                    if let hours = place.hours, !hours.isEmpty {
                        Label(hours, systemImage: "clock")
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                }
                .font(DesignSystem.Typeface.body)

                if !place.paymentMethods.isEmpty {
                    VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                        Text("Payment")
                            .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                            .foregroundStyle(DesignSystem.textPrimary)
                        paymentBadges(place.paymentMethods)
                    }
                }

                if let tip = place.localTips, !tip.isEmpty {
                    VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                        Label("Local tip", systemImage: "lightbulb.fill")
                            .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                            .foregroundStyle(DesignSystem.accent)
                        Text(tip)
                            .font(DesignSystem.Typeface.body)
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                    .padding(DesignSystem.Space.lg)
                    .background(
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                            .fill(DesignSystem.accent.opacity(0.06))
                    )
                }

                Button {
                    openMapsFor(place)
                } label: {
                    Label("Open in Maps", systemImage: "map")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(DesignSystem.accent)
            }
            .padding(.horizontal, DesignSystem.Space.lg)
            .padding(.bottom, DesignSystem.Space.xxl)
        }
        .modernListBackground()
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Opens Apple Maps using coordinates when available (more reliable in China), falls back to name search.
    private func openMapsFor(_ place: Place) {
        var urlComponents = URLComponents()
        urlComponents.scheme = "https"
        urlComponents.host = "maps.apple.com"

        var queryItems: [URLQueryItem] = []
        if let coord = place.coordinate {
            queryItems.append(URLQueryItem(name: "ll", value: "\(coord.latitude),\(coord.longitude)"))
        }
        if let encoded = place.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            queryItems.append(URLQueryItem(name: "q", value: encoded))
        }
        urlComponents.queryItems = queryItems

        if let url = urlComponents.url {
            openURL(url)
        }
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            ProgressView()
                .tint(DesignSystem.accent)
            Text("Loading places…")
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
                viewModel.places = ContentClient.bundledPlaces()
                viewModel.isOnline = false
                viewModel.errorMessage = nil
            }
            .font(DesignSystem.Typeface.subheadline.weight(.medium))
            .tint(DesignSystem.accent)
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
            Image(systemName: "map")
                .font(.system(size: 36))
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No places available")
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
            Text("Try a different search term or category.")
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }
}

// MARK: - FlexibleHStack

struct FlexibleHStack<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        FlowLayout(spacing: spacing) {
            content()
        }
    }
}

struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x: CGFloat = bounds.minX
        var y: CGFloat = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.minX + maxWidth {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
