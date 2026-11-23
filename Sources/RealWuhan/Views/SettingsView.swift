import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()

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
            .modernListBackground()
            .dsOfflineBanner(isOnline: viewModel.isOnline, message: offlineStatusMessage)
            .task { await viewModel.loadInitialVersions() }
        }
    }

    private var offlineStatusMessage: String {
        viewModel.isOnline ? "" : "Offline: changes will sync when connected"
    }

    // MARK: - Content section

    @ViewBuilder
    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            DesignSystem.sectionLabel("Content freshness")

            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                Text("All articles, maps and audio are bundled in the app for offline use.")
                    .font(DesignSystem.Typeface.subheadline)
                    .foregroundStyle(DesignSystem.textSecondary)
            }
            .padding(DesignSystem.Space.lg)

            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                settingsRow(title: "Content version", value: viewModel.contentVersion)
            }
            .padding(DesignSystem.Space.lg)
            .nothingCard(cornerRadius: DesignSystem.Radius.md)
        }
    }

    private func settingsRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
            Spacer()
            Text(value)
                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                .foregroundStyle(DesignSystem.textSecondary)
        }
    }

    // MARK: - About

    @ViewBuilder
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("About")

            VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                Text("Pocket Wuhan")
                    .font(DesignSystem.Typeface.headline)
                    .foregroundStyle(DesignSystem.textPrimary)
                Text("An offline city companion for travelers in Wuhan. Content is refreshed from realwuhan.com when available, then cached for offline use.")
                    .font(DesignSystem.Typeface.body)
                    .foregroundStyle(DesignSystem.textSecondary)
            }
            .padding(DesignSystem.Space.lg)
            .nothingCard()
        }
    }
}
