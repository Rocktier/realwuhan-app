import SwiftUI
import MapKit

@MainActor
final class PlacesViewModel: ObservableObject {
    @Published var places: [Place] = []
    @Published var isLoading = false
    @Published var isOnline = false
    @Published var errorMessage: String?
    @Published var searchQuery = ""
    @Published var selectedCategory: String?
    private var loadTask: Task<Void, Never>?
    private let repository: PlaceRepository

    init(repository: PlaceRepository = RemotePlaceRepository(
        client: ContentClient.shared,
        cache: FileCacheStore.shared
    )) {
        self.repository = repository
    }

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

    func loadBundled() async {
        if let cached = try? await repository.offlineFirstPlaces() {
            places = cached
        } else {
            places = []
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
                let remote = try await repository.fetchPlaces()
                await MainActor.run {
                    self.places = remote
                    self.isOnline = true
                    self.errorMessage = nil
                }
            } catch {
                let cached = try? await repository.offlineFirstPlaces()
                await MainActor.run {
                    self.places = cached ?? []
                    self.isOnline = false
                    self.errorMessage = cached?.isEmpty ?? true ? error.localizedDescription : "Offline — showing cached places."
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
    @State private var showMap = false
    @State private var sortByNearest = false
    @StateObject private var favStore = FavoritesStore.shared
    @StateObject private var locationService = LocationService.shared
    @Environment(\.openURL) private var openURL

    private var sortedPlaces: [Place] {
        let filtered = viewModel.filteredPlaces
        guard sortByNearest, let userLoc = locationService.userLocation else { return filtered }
        return filtered.sorted { a, b in
            guard let ca = a.coordinate, let cb = b.coordinate else { return false }
            let locA = CLLocation(latitude: ca.latitude, longitude: ca.longitude)
            let locB = CLLocation(latitude: cb.latitude, longitude: cb.longitude)
            return userLoc.distance(from: locA) < userLoc.distance(from: locB)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if showMap {
                    placesMap
                } else {
                    placesList
                }
            }
            .navigationTitle("Places")
            .modernListBackground()
            .dsOfflineBanner(isOnline: viewModel.isOnline, message: viewModel.isOnline ? "" : "Offline: showing cached places")
            #if os(iOS)
            .searchable(text: $viewModel.searchQuery, placement: .navigationBarDrawer, prompt: "Search places")
            #else
            .searchable(text: $viewModel.searchQuery, prompt: "Search places")
            #endif
            .refreshable { await viewModel.load() }
            .task { await viewModel.load() }
            .onAppear { locationService.requestPermission() }
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showMap.toggle()
                    } label: {
                        Image(systemName: showMap ? "list.bullet" : "map")
                    }
                    .tint(DesignSystem.accent)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            sortByNearest = false
                        } label: {
                            Label("Default order", systemImage: sortByNearest ? "circle" : "checkmark.circle.fill")
                        }
                        Button {
                            sortByNearest = true
                            locationService.startUpdating()
                        } label: {
                            Label("Nearest first", systemImage: sortByNearest ? "checkmark.circle.fill" : "circle")
                        }
                        .disabled(locationService.authorizationStatus == .denied)
                    } label: {
                        Image(systemName: sortByNearest ? "location.circle.fill" : "location.circle")
                    }
                    .tint(DesignSystem.accent)
                }
                #endif
            }
        }
    }

    // MARK: - Map

    private var placesMap: some View {
        WuhanOfflineMapView(places: viewModel.filteredPlaces) { place in
            selectedPlace = place
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var placesList: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Space.md) {
                if !viewModel.categories.isEmpty {
                    categoryFilter
                }

                if viewModel.isLoading && viewModel.places.isEmpty {
                    loadingView
                } else if let error = viewModel.errorMessage, viewModel.places.isEmpty {
                    errorView(error: error)
                } else if sortedPlaces.isEmpty {
                    if viewModel.hasSearchText || viewModel.selectedCategory != nil {
                        searchEmptyState
                    } else {
                        emptyState
                    }
                } else {
                    ForEach(sortedPlaces) { place in
                        placeCard(place)
                    }
                }
            }
            .padding(.horizontal, DesignSystem.Space.lg)
            .padding(.top, DesignSystem.Space.sm)
            .padding(.bottom, DesignSystem.Space.xxl)
        }
    }

    // MARK: - Category filter

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignSystem.Space.sm) {
                categoryChip(title: "All", isSelected: viewModel.selectedCategory == nil && !sortByNearest) {
                    viewModel.selectedCategory = nil
                    sortByNearest = false
                }
                if locationService.isAuthorized {
                    categoryChip(title: "Nearest", isSelected: sortByNearest) {
                        sortByNearest = true
                        viewModel.selectedCategory = nil
                    }
                }
                ForEach(viewModel.categories, id: \.self) { category in
                    categoryChip(title: category, isSelected: viewModel.selectedCategory == category && !sortByNearest) {
                        viewModel.selectedCategory = category
                        sortByNearest = false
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
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? DesignSystem.accent : DesignSystem.card)
                )
                .foregroundStyle(isSelected ? DesignSystem.textOnAccent : DesignSystem.textSecondary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Place card

    @ViewBuilder
    private func placeCard(_ place: Place) -> some View {
        Button {
            selectedPlace = place
        } label: {
            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.name)
                            .font(DesignSystem.Typeface.headline)
                            .foregroundStyle(DesignSystem.textPrimary)
                        if let nameZh = place.nameZh, !nameZh.isEmpty {
                            Text(nameZh)
                                .font(DesignSystem.Typeface.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                        }
                    }
                    Spacer()
                    Button {
                        favStore.toggle(FavoriteItem(
                            id: place.id,
                            type: .place,
                            title: place.name,
                            summary: "\(place.category) · \(place.district)",
                            dateSaved: Date()
                        ))
                    } label: {
                        Image(systemName: favStore.isSaved(place.id) ? "star.fill" : "star")
                            .font(.body)
                            .foregroundStyle(favStore.isSaved(place.id) ? DesignSystem.warmAmber : DesignSystem.textTertiary)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if place.englishFriendly == true {
                        Label("English OK", systemImage: "checkmark.seal.fill")
                            .font(DesignSystem.Typeface.caption2.weight(.medium))
                            .foregroundStyle(DesignSystem.textTertiary)
                    }
                }

                HStack(spacing: DesignSystem.Space.xs) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundStyle(DesignSystem.textTertiary)
                    Text(place.address)
                        .font(DesignSystem.Typeface.body)
                        .foregroundStyle(DesignSystem.textSecondary)
                        .lineLimit(2)
                    Spacer()
                    if let dist = distanceString(for: place) {
                        Text(dist)
                            .font(DesignSystem.Typeface.caption2.weight(.medium))
                            .foregroundStyle(DesignSystem.textTertiary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(DesignSystem.card))
                    }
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
                        .foregroundStyle(DesignSystem.textTertiary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignSystem.Space.lg)
            .nothingCard()
        }
        .buttonStyle(.plain)
        #if os(iOS)
        .navigationDestination(item: $selectedPlace) { placeDetail($0) }
        #endif
    }

    // MARK: - Payment badges

    @ViewBuilder
    private func paymentBadges(_ methods: [String]) -> some View {
        #if os(iOS)
        FlowLayout(spacing: DesignSystem.Space.xs) {
            ForEach(methods, id: \.self) { method in
                Text(method)
                    .font(DesignSystem.Typeface.caption2.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignSystem.card)
                    )
                    .foregroundStyle(DesignSystem.textTertiary)
            }
        }
        #else
        HStack(spacing: DesignSystem.Space.xs) {
            ForEach(methods, id: \.self) { method in
                Text(method)
                    .font(DesignSystem.Typeface.caption2.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignSystem.card)
                    )
                    .foregroundStyle(DesignSystem.textTertiary)
            }
        }
        #endif
    }

    private func paymentColor(for method: String) -> Color {
        switch method.lowercased() {
        case "cash": return DesignSystem.warmGreen
        case "card": return DesignSystem.accent
        case "mobile pay": return DesignSystem.warmAmber
        default: return DesignSystem.textTertiary
        }
    }

    private func distanceString(for place: Place) -> String? {
        guard let distance = locationService.distance(to: place) else { return nil }
        if distance < 1000 {
            return "\(Int(distance)) m"
        }
        return String(format: "%.1f km", distance / 1000)
    }

    // MARK: - Place detail

    @ViewBuilder
    private func placeDetail(_ place: Place) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Space.lg) {
                Text(place.category.capitalized)
                    .font(DesignSystem.Typeface.overline)
                    .tracking(1.2)
                    .foregroundStyle(DesignSystem.textTertiary)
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
                    if let ticket = place.ticket, !ticket.isEmpty {
                        Label(ticket, systemImage: "ticket")
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                    if let metro = place.metro, !metro.isEmpty {
                        Label(metro, systemImage: "tram.fill")
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                    if let timeNeeded = place.timeNeeded, !timeNeeded.isEmpty {
                        Label(timeNeeded, systemImage: "timer")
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
                            .foregroundStyle(DesignSystem.textTertiary)
                        Text(tip)
                            .font(DesignSystem.Typeface.body)
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                    .padding(DesignSystem.Space.lg)
                    .nothingCard()
                }

                Button {
                    openMapsFor(place)
                } label: {
                    Label("Open in Maps", systemImage: "map")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .tint(DesignSystem.textTertiary)
                .background(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.card)
                )
            }
            .padding(.horizontal, DesignSystem.Space.lg)
            .padding(.bottom, DesignSystem.Space.xxl)
        }
        .modernListBackground()
        .navigationTitle(place.name)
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
            Image(systemName: "map")
                .font(.system(size: 36))
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No places available")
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
            Text("Try a different search term or category.")
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }
}
#if os(iOS)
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
#endif
