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
            .refreshable { await viewModel.refreshContent() }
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
                Text("Refresh from realwuhan.com when you have connectivity. The app keeps a cached copy for offline use.")
                    .font(DesignSystem.Typeface.subheadline)
                    .foregroundStyle(DesignSystem.textSecondary)

                Button {
                    Task { await viewModel.refreshContent() }
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Refresh now")
                    }
                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                .tint(DesignSystem.textTertiary)
                .background(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                        .fill(DesignSystem.card)
                )
                .disabled(viewModel.isRefreshing)

                if !viewModel.lastRefreshDate.isEmpty {
                    HStack(spacing: DesignSystem.Space.xs) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(DesignSystem.warmGreen)
                        Text("Last refreshed \(viewModel.lastRefreshDate)")
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                }

                if let errorMessage = viewModel.errorMessage {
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

            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                settingsRow(title: "Content version", value: viewModel.contentVersion)
                settingsRow(title: "Package version", value: viewModel.packageVersion)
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
