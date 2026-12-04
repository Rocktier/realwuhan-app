import SwiftUI

@MainActor
final class SurvivalViewModel: ObservableObject {
    @Published var tips: [Tip] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchQuery = ""
    private let repository: TipRepository

    init(repository: TipRepository = BundledTipRepository(
        client: .shared,
        cache: .shared
    )) {
        self.repository = repository
    }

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

    func loadBundled() async {
        tips = (try? await repository.offlineFirstTips()) ?? []
        errorMessage = nil
    }

    func load() async { await loadBundled() }
}

struct SurvivalView: View {
    @StateObject private var viewModel = SurvivalViewModel()
    @StateObject private var metroVM = MetroViewModel()
    @StateObject private var phraseVM = PhrasebookViewModel()
    @StateObject private var favStore = FavoritesStore.shared
    @StateObject private var internetVM = InternetGuideViewModel()
    @StateObject private var foodVM = FoodGuideViewModel()
    @StateObject private var weatherVM = WeatherGuideViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: DesignSystem.Space.xl) {
                    scenarioGrid(proxy: proxy)
                    metroSection.id("metro")
                    phrasesSection
                    internetSection.id("internet")
                    foodSection
                    budgetSection
                    weatherSection.id("weather")
                    emergencyContactsSection.id("emergency")
                    currencySection.id("currency")
                    packingSection
                    eventsSection
                    cultureSection
                    tipsSection
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl + 56)
            }
            }
            .navigationTitle("Survival")
            .modernListBackground()
            #if os(iOS)
            .searchable(text: $viewModel.searchQuery, placement: .navigationBarDrawer, prompt: "Search tips")
            #else
            .searchable(text: $viewModel.searchQuery, prompt: "Search tips")
            #endif
            .task { await viewModel.load() }
            .task { metroVM.load() }
            .task { phraseVM.load() }
            .task { internetVM.load() }
            .task { foodVM.load() }
            .task { weatherVM.load() }
        }
    }

    // MARK: - Scenario grid

    /// Four arrival-day jobs, one tap away. The page still holds every other
    /// tool below; this only removes the scroll hunt for the first hour in
    /// China.
    private func scenarioGrid(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Start here")

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: DesignSystem.Space.sm),
                          GridItem(.flexible(), spacing: DesignSystem.Space.sm)],
                spacing: DesignSystem.Space.sm
            ) {
                scenarioTile("Arrival & SIM", icon: "wifi", anchor: "internet", proxy: proxy)
                scenarioTile("Pay & Money", icon: "creditcard", anchor: "currency", proxy: proxy)
                scenarioTile("Metro & Taxi", icon: "tram.fill", anchor: "metro", proxy: proxy)
                scenarioTile("Emergency & SOS", icon: "sos", anchor: "emergency", proxy: proxy)
            }
        }
    }

    private func scenarioTile(
        _ title: String,
        icon: String,
        anchor: String,
        proxy: ScrollViewProxy
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(anchor, anchor: .top)
            }
        } label: {
            HStack(spacing: DesignSystem.Space.sm) {
                Image(systemName: icon)
                    .font(.body.weight(.medium))
                    .foregroundStyle(DesignSystem.accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(DesignSystem.accentLight))
                Text(title)
                    .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                    .foregroundStyle(DesignSystem.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, DesignSystem.Space.md)
            .padding(.vertical, DesignSystem.Space.sm)
            .nothingCard(cornerRadius: DesignSystem.Radius.md)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Jumps to this section")
    }

    // MARK: - Metro section

    @ViewBuilder
    private var metroSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Transport")

            if metroVM.isLoading {
                HStack {
                    ProgressView().tint(DesignSystem.accent)
                    Text("Loading metro…")
                        .font(DesignSystem.Typeface.caption)
                        .foregroundStyle(DesignSystem.textSecondary)
                }
                .padding(.vertical, DesignSystem.Space.sm)
            } else if let error = metroVM.errorMessage {
                Text(error)
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.warmRed)
                    .padding(.vertical, DesignSystem.Space.sm)
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    ForEach(metroVM.lines) { line in
                        NavigationLink {
                            metroLineDetail(line)
                        } label: {
                            HStack {
                                Circle()
                                    .fill(line.color)
                                    .frame(width: 12, height: 12)
                                Text(line.name)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Text(line.nameZh)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                Spacer()
                                Text("\(line.stations.count) stations")
                                    .font(DesignSystem.Typeface.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            }
        }
    }

    @ViewBuilder
    private func metroLineDetail(_ line: MetroLine) -> some View {
        List {
            Section {
                ForEach(line.stations) { station in
                    HStack {
                        Circle()
                            .fill(line.color)
                            .frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(station.name)
                                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                .foregroundStyle(DesignSystem.textPrimary)
                            Text(station.nameZh)
                                .font(DesignSystem.Typeface.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                        }
                        Spacer()
                        if station.isInterchange {
                            Image(systemName: "arrow.triangle.swap")
                                .font(.caption2)
                                .foregroundStyle(DesignSystem.warmAmber)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                HStack {
                    Circle().fill(line.color).frame(width: 16, height: 16)
                    Text("\(line.name) \(line.nameZh)")
                        .font(DesignSystem.Typeface.headline)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(line.name)
    }

    // MARK: - Phrases section

    @ViewBuilder
    private var phrasesSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Phrasebook")

            if phraseVM.isLoading {
                HStack {
                    ProgressView().tint(DesignSystem.accent)
                    Text("Loading phrases…")
                        .font(DesignSystem.Typeface.caption)
                        .foregroundStyle(DesignSystem.textSecondary)
                }
                .padding(.vertical, DesignSystem.Space.sm)
            } else if let error = phraseVM.errorMessage {
                Text(error)
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.warmRed)
                    .padding(.vertical, DesignSystem.Space.sm)
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    ForEach(phraseVM.categories) { category in
                        NavigationLink {
                            phraseCategoryDetail(category)
                        } label: {
                            HStack {
                                Image(systemName: category.icon)
                                    .font(.subheadline)
                                    .foregroundStyle(DesignSystem.accent)
                                    .frame(width: 28)
                                Text(category.name)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Spacer()
                                let count = phraseVM.phrases.filter { $0.category == category.id }.count
                                Text("\(count)")
                                    .font(DesignSystem.Typeface.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            }
        }
    }

    @ViewBuilder
    private func phraseCategoryDetail(_ category: PhraseCategory) -> some View {
        let phrases = phraseVM.phrases.filter { $0.category == category.id }
        List {
            ForEach(phrases) { phrase in
                VStack(alignment: .leading, spacing: 4) {
                    Text(phrase.english)
                        .font(DesignSystem.Typeface.subheadline.weight(.medium))
                        .foregroundStyle(DesignSystem.textPrimary)
                    HStack(spacing: 8) {
                        Text(phrase.chinese)
                            .font(DesignSystem.Typeface.subheadline)
                            .foregroundStyle(DesignSystem.textSecondary)
                        Text(phrase.pinyin)
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.textTertiary)
                    }
                }
                .padding(.vertical, 4)
                .swipeActions {
                    Button {
                        phraseVM.speak(phrase)
                    } label: {
                        Label("Speak", systemImage: "speaker.wave.2.fill")
                    }
                    .tint(DesignSystem.accent)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(category.name)
    }

    // MARK: - Internet Guide section

    @ViewBuilder
    private var internetSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Internet Guide")

            if internetVM.isLoading {
                HStack {
                    ProgressView().tint(DesignSystem.accent)
                    Text("Loading guide…")
                        .font(DesignSystem.Typeface.caption)
                        .foregroundStyle(DesignSystem.textSecondary)
                }
                .padding(.vertical, DesignSystem.Space.sm)
            } else if let error = internetVM.errorMessage {
                Text(error)
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.warmRed)
                    .padding(.vertical, DesignSystem.Space.sm)
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    ForEach(internetVM.sections) { section in
                        NavigationLink {
                            internetGuideSectionDetail(section)
                        } label: {
                            HStack {
                                Image(systemName: section.icon)
                                    .font(.subheadline)
                                    .foregroundStyle(DesignSystem.accent)
                                    .frame(width: 28)
                                Text(section.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Spacer()
                                let count = section.items.count
                                Text("\(count)")
                                    .font(DesignSystem.Typeface.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            }
        }
    }

    @ViewBuilder
    private func internetGuideSectionDetail(_ section: InternetGuideSection) -> some View {
        List {
            ForEach(section.items) { item in
                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    Text(item.title)
                        .font(DesignSystem.Typeface.headline)
                        .foregroundStyle(DesignSystem.textPrimary)

                    if let subtitle = item.subtitle {
                        Text(subtitle)
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.textTertiary)
                    }

                    Text(item.body)
                        .font(DesignSystem.Typeface.subheadline)
                        .foregroundStyle(DesignSystem.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let steps = item.steps, !steps.isEmpty {
                        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                            Text("Steps:")
                                .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                                .foregroundStyle(DesignSystem.textPrimary)
                            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                                HStack(alignment: .top, spacing: DesignSystem.Space.sm) {
                                    Text("\(index + 1).")
                                        .font(DesignSystem.Typeface.subheadline)
                                        .foregroundStyle(DesignSystem.accent)
                                        .frame(width: 20, alignment: .leading)
                                    Text(step)
                                        .font(DesignSystem.Typeface.subheadline)
                                        .foregroundStyle(DesignSystem.textSecondary)
                                }
                            }
                        }
                        .padding(.top, DesignSystem.Space.xs)
                    }
                }
                .padding(.vertical, DesignSystem.Space.sm)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(section.title)
    }

    // MARK: - Food Guide section

    @ViewBuilder
    private var foodSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Food Guide")

            if foodVM.isLoading {
                HStack {
                    ProgressView().tint(DesignSystem.accent)
                    Text("Loading food guide…")
                        .font(DesignSystem.Typeface.caption)
                        .foregroundStyle(DesignSystem.textSecondary)
                }
                .padding(.vertical, DesignSystem.Space.sm)
            } else if let error = foodVM.errorMessage {
                Text(error)
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.warmRed)
                    .padding(.vertical, DesignSystem.Space.sm)
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    ForEach(foodVM.sections) { section in
                        NavigationLink {
                            foodSectionDetail(section)
                        } label: {
                            HStack {
                                Image(systemName: section.icon)
                                    .font(.subheadline)
                                    .foregroundStyle(DesignSystem.accent)
                                    .frame(width: 28)
                                Text(section.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Spacer()
                                let count = section.items.count
                                Text("\(count)")
                                    .font(DesignSystem.Typeface.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(DesignSystem.textTertiary)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignSystem.Space.lg)
                .nothingCard()
            }
        }
    }

    @ViewBuilder
    private func foodSectionDetail(_ section: FoodSection) -> some View {
        List {
            ForEach(section.items) { item in
                VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    HStack {
                        Text(item.title)
                            .font(DesignSystem.Typeface.headline)
                            .foregroundStyle(DesignSystem.textPrimary)
                        Spacer()
                        if let price = item.priceRange {
                            Text(price)
                                .font(DesignSystem.Typeface.caption)
                                .foregroundStyle(DesignSystem.warmAmber)
                        }
                    }

                    if let subtitle = item.subtitle {
                        Text(subtitle)
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.textTertiary)
                    }

                    if let spice = item.spiceLevel {
                        HStack(spacing: DesignSystem.Space.xs) {
                            Image(systemName: "flame.fill")
                                .font(.caption2)
                                .foregroundStyle(spiceColor(spice))
                            Text(spice)
                                .font(DesignSystem.Typeface.caption2)
                                .foregroundStyle(spiceColor(spice))
                        }
                    }

                    Text(item.body)
                        .font(DesignSystem.Typeface.subheadline)
                        .foregroundStyle(DesignSystem.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let tips = item.tips, !tips.isEmpty {
                        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                            Text("Tips:")
                                .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                                .foregroundStyle(DesignSystem.textPrimary)
                            ForEach(Array(tips.enumerated()), id: \.offset) { index, tip in
                                HStack(alignment: .top, spacing: DesignSystem.Space.sm) {
                                    Text("\(index + 1).")
                                        .font(DesignSystem.Typeface.subheadline)
                                        .foregroundStyle(DesignSystem.accent)
                                        .frame(width: 20, alignment: .leading)
                                    Text(tip)
                                        .font(DesignSystem.Typeface.subheadline)
                                        .foregroundStyle(DesignSystem.textSecondary)
                                }
                            }
                        }
                        .padding(.top, DesignSystem.Space.xs)
                    }
                }
                .padding(.vertical, DesignSystem.Space.sm)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(section.title)
    }

    // MARK: - Budget section

    @ViewBuilder
    private var budgetSection: some View {
        BudgetCalculatorView()
    }

    // MARK: - Weather section

    @ViewBuilder
    private var weatherSection: some View {
        WeatherGuideView()
    }

    // MARK: - Emergency Contacts section

    @ViewBuilder
    private var emergencyContactsSection: some View {
        EmergencyContactsView()
    }

    // MARK: - Currency Converter section

    @ViewBuilder
    private var currencySection: some View {
        CurrencyConverterView()
    }

    // MARK: - Packing Checklist section

    @ViewBuilder
    private var packingSection: some View {
        PackingChecklistView()
    }

    // MARK: - Events Calendar section

    @ViewBuilder
    private var eventsSection: some View {
        EventsCalendarView()
    }

    // MARK: - Culture Tips section

    @ViewBuilder
    private var cultureSection: some View {
        CultureTipsView()
    }

    // MARK: - Tips section

    @ViewBuilder
    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Survival Tips")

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
    }

    // MARK: - Tip card

    @ViewBuilder
    private func tipCard(_ tip: Tip) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            HStack(alignment: .firstTextBaseline) {
                Text(tip.title)
                    .font(DesignSystem.Typeface.headline)
                    .foregroundStyle(DesignSystem.textPrimary)
                Spacer()
                Button {
                    favStore.toggle(FavoriteItem(
                        id: tip.id,
                        type: .tip,
                        title: tip.title,
                        summary: tip.body,
                        dateSaved: Date()
                    ))
                } label: {
                    Image(systemName: favStore.isSaved(tip.id) ? "star.fill" : "star")
                        .font(.caption)
                        .foregroundStyle(favStore.isSaved(tip.id) ? DesignSystem.warmAmber : DesignSystem.textTertiary)
                }
                .buttonStyle(.plain)
                priorityBadge(tip.priority)
            }

            tipBodyWithPhoneLinks(tip.body)

            Label(tip.category.capitalized, systemImage: categoryIcon(tip.category))
                .font(DesignSystem.Typeface.caption)
                .foregroundStyle(DesignSystem.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Space.lg)
        .nothingCard()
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
        let normalized = priority.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.isEmpty {
            EmptyView()
        } else {
            Text(normalized == "high" ? "High" : "Helpful")
                .font(DesignSystem.Typeface.caption2.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(DesignSystem.surfaceMuted)
                )
                .foregroundStyle(DesignSystem.textTertiary)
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
            Image(systemName: "shield")
                .font(.largeTitle)
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No survival tips yet")
                .font(DesignSystem.Typeface.headline)
                .foregroundStyle(DesignSystem.textPrimary)
            Text("Guides are bundled in this app.")
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Space.xxl)
    }

    private var searchEmptyState: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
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

    private func spiceColor(_ level: String) -> Color {
        switch level {
        case "None": return .gray
        case "Mild": return DesignSystem.warmAmber
        case "Medium": return DesignSystem.warmRed
        case "Spicy": return .red
        default: return DesignSystem.textSecondary
        }
    }
}
