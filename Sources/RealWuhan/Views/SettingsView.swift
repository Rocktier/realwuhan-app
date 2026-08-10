import SwiftUI

@available(iOS 15.0, macOS 11.0, *)
struct SettingsView: View {
    @AppStorage("contentVersion") private var contentVersion = ""
    @AppStorage("packageVersion") private var packageVersion = ""
    @AppStorage("lastRefreshDate") private var lastRefreshDate = ""

    @StateObject private var networkMonitor = NetworkMonitor.shared
    @State private var errorMessage: String?
    @State private var isRefreshing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignSystem.Space.xl) {
                    contentSection
                    aboutSection
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .modernListBackground()
            .dsOfflineBanner(isOnline: networkMonitor.isOnline, message: offlineStatusMessage)
            .refreshable { await refreshContent() }
            .task {
                let manifest = ContentClient.bundledManifest()
                contentVersion = manifest?.contentVersion ?? ContentClient.bundledContentVersion
                packageVersion = manifest?.cities.first?.version ?? "—"
            }
        }
    }

    private var offlineStatusMessage: String {
        networkMonitor.isOnline ? "" : "Offline: changes will sync when connected"
    }

    // MARK: - Content section

    @ViewBuilder
    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            DesignSystem.sectionLabel("Content freshness")

            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                Text("Refresh from realwuhan.com when you have connectivity. The app keeps a cached copy for offline use.")
                    .font(DesignSystem.Typeface.subheadline)
                    .foregroundStyle(DesignSystem.textSecondary)

                Button {
                    Task { await refreshContent() }
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Refresh now")
                    }
                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(DesignSystem.accent)

                if !lastRefreshDate.isEmpty {
                    HStack(spacing: DesignSystem.Space.xs) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(DesignSystem.warmGreen)
                        Text("Last refreshed \(lastRefreshDate)")
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                }

                if let errorMessage {
                    HStack(spacing: DesignSystem.Space.xs) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(DesignSystem.warmRed)
                        Text(errorMessage)
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.warmRed)
                    }
                }
            }
            .padding(DesignSystem.Space.lg)

            Divider().overlay(DesignSystem.divider).padding(.leading, DesignSystem.Space.lg)

            VStack(spacing: 0) {
                settingsRow(title: "Content version", value: contentVersion)
                Divider().overlay(DesignSystem.divider).padding(.leading, DesignSystem.Space.lg)
                settingsRow(title: "Package version", value: packageVersion)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                .fill(DesignSystem.card)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                        .stroke(DesignSystem.divider, lineWidth: 0.5)
                )
        )
    }

    private func settingsRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(DesignSystem.textPrimary)
            Spacer()
            Text(value)
                .foregroundStyle(DesignSystem.textSecondary)
        }
        .font(DesignSystem.Typeface.subheadline)
        .padding(.vertical, 12)
        .padding(.horizontal, DesignSystem.Space.lg)
    }

    // MARK: - About

    @ViewBuilder
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            DesignSystem.sectionLabel("About")

            VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                Text("RealWuhan")
                    .font(DesignSystem.Typeface.headline)
                    .foregroundStyle(DesignSystem.textPrimary)
                Text("An offline city companion for travelers in Wuhan. Content is refreshed from realwuhan.com when available, then cached for offline use.")
                    .font(DesignSystem.Typeface.subheadline)
                    .foregroundStyle(DesignSystem.textSecondary)
            }
            .padding(DesignSystem.Space.lg)
        }
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                .fill(DesignSystem.card)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                        .stroke(DesignSystem.divider, lineWidth: 0.5)
                )
        )
    }

    // MARK: - Refresh

    @MainActor
    private func refreshContent() async {
        isRefreshing = true
        errorMessage = nil
        do {
            let manifest = try await ContentClient.fetchManifest()
            contentVersion = manifest.contentVersion
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            formatter.locale = Locale(identifier: "en_US_POSIX")
            lastRefreshDate = formatter.string(from: Date())

            // Save content incrementally so partial failures don't lose data
            if let articles = try? await ContentClient.fetchArticles() {
                try? await CacheStore.saveArticles(articles)
            }
            if let places = try? await ContentClient.fetchPlaces() {
                try? await CacheStore.savePlaces(places)
            }
            if let tips = try? await ContentClient.fetchTips() {
                try? await CacheStore.saveTips(tips)
            }

            if let summary = manifest.cities.first {
                packageVersion = summary.version
            }
            errorMessage = nil
        } catch {
            errorMessage = "Refresh failed: \(error.localizedDescription)"
        }
        isRefreshing = false
    }
}
