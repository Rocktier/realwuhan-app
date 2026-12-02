import SwiftUI

/// Place detail, extracted so search results and the Plan tab can push the same
/// screen instead of duplicating the layout.
struct PlaceDetailView: View {
    let place: Place
    @Environment(\.openURL) private var openURL

    var body: some View {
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

                if let nameZh = place.nameZh, !nameZh.isEmpty {
                    Text(nameZh)
                        .font(DesignSystem.Typeface.subheadline)
                        .foregroundStyle(DesignSystem.textTertiary)
                }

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
                } else if let ticket = place.ticket, ticket.localizedCaseInsensitiveContains("free") {
                    // Free parks, museums and campuses have no payment step at
                    // all; inventing "Cash / Card" here would be made up data.
                    Label("Free entry, no payment needed", systemImage: "ticket")
                        .font(DesignSystem.Typeface.caption.weight(.medium))
                        .foregroundStyle(DesignSystem.river)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(DesignSystem.riverSoft))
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
                    openMaps(for: place)
                } label: {
                    Label("Open in Maps", systemImage: "map")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .tint(DesignSystem.textTertiary)
                .background(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.surfaceMuted)
                )
            }
            .padding(.horizontal, DesignSystem.Space.lg)
            .padding(.bottom, DesignSystem.Space.xxl)
        }
        .modernListBackground()
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func paymentBadges(_ methods: [String]) -> some View {
        #if os(iOS)
        FlowLayout(spacing: DesignSystem.Space.xs) {
            ForEach(methods, id: \.self) { method in
                badge(method)
            }
        }
        #else
        HStack(spacing: DesignSystem.Space.xs) {
            ForEach(methods, id: \.self) { method in
                badge(method)
            }
        }
        #endif
    }

    private func badge(_ method: String) -> some View {
        Text(method)
            .font(DesignSystem.Typeface.caption2.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(DesignSystem.surfaceMuted)
            )
            .foregroundStyle(DesignSystem.textSecondary)
    }

    /// Uses coordinates when available (more reliable inside China), falls back
    /// to a name search.
    private func openMaps(for place: Place) {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "maps.apple.com"

        var queryItems: [URLQueryItem] = []
        if let coord = place.coordinate {
            queryItems.append(URLQueryItem(name: "ll", value: "\(coord.latitude),\(coord.longitude)"))
        }
        if let encoded = place.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            queryItems.append(URLQueryItem(name: "q", value: encoded))
        }
        components.queryItems = queryItems

        if let url = components.url {
            openURL(url)
        }
    }
}
