import SwiftUI

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var manifest: ContentManifest?
    @Published var bundledContentVersion = ContentClient.bundledContentVersion
    @Published var isPackageInstalled = false
    @Published var isLoading = false
    @Published var isUpdating = false
    @Published var errorMessage: String?
    @Published var remoteRefreshDate: Date?
    @Published var packageVersion: String?
    @Published var downloadProgress: Double = 0
    @Published var downloadProgressLabel = ""

    @Published var appVersion: String = {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }()

    var featuredArticle: ArticleSummary? {
        manifest?.latestArticles.first ?? (try? CacheStore.loadArticles())?.first
    }

    var isOnline: Bool {
        NetworkMonitor.shared.isOnline
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await ContentClient.fetchManifest()
            self.manifest = result
            applyVersions(from: result)
            isPackageInstalled = PackageManager.isPackageInstalled(for: result.cities.first?.id ?? "wuhan")
            self.remoteRefreshDate = Date()
            UserDefaults.standard.set(self.remoteRefreshDate, forKey: "remoteContentDate")
        } catch {
            self.manifest = ContentClient.bundledManifest()
            applyVersions(from: manifest)
            isPackageInstalled = PackageManager.isPackageInstalled(for: manifest?.cities.first?.id ?? "wuhan")
            self.remoteRefreshDate = nil
            UserDefaults.standard.removeObject(forKey: "remoteContentDate")
            errorMessage = error.localizedDescription
        }
    }

    func downloadPackage() async {
        guard let manifest, let summary = manifest.cities.first else { return }
        isUpdating = true
        downloadProgress = 0
        downloadProgressLabel = ""
        defer { isUpdating = false }
        do {
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(summary.id)-package.zip")
            try await PackageManager.downloadPackage(from: summary.downloadURL, to: tempURL, progress: { [weak self] fraction in
                guard let self else { return }
                Task { @MainActor in
                    self.downloadProgress = min(max(fraction, 0), 1)
                    self.downloadProgressLabel = "Downloading… \(Int(self.downloadProgress * 100))%"
                }
            })
            self.downloadProgress = 1
            self.downloadProgressLabel = "Installing…"
            if let checksum = summary.checksum, !PackageManager.verifyChecksum(for: tempURL, expected: checksum) {
                errorMessage = "Package checksum mismatch. Please try again."
                return
            }
            self.downloadProgressLabel = "Finishing…"
            try await PackageManager.installPackage(from: tempURL, for: summary.id)
            isPackageInstalled = true
            downloadProgress = 0
            downloadProgressLabel = ""
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            isPackageInstalled = PackageManager.isPackageInstalled(for: manifest.cities.first?.id ?? summary.id)
        }
    }

    func removePackage() async {
        let cityId = manifest?.cities.first?.id ?? "wuhan"
        isUpdating = true
        defer { isUpdating = false }
        PackageManager.removeInstalledPackage(for: cityId)
        isPackageInstalled = false
        errorMessage = nil
    }

    @MainActor
    private func applyVersions(from manifest: ContentManifest?) {
        self.bundledContentVersion = ContentClient.bundledContentVersion
        self.packageVersion = manifest?.cities.first?.version
    }
}

struct HomeView: View {
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @StateObject private var viewModel = HomeViewModel()
    @Binding var tabSelection: ContentView.Tab

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignSystem.Space.xl) {
                    if let article = viewModel.featuredArticle {
                        featuredCard(article)
                    }

                    quickAccessSection

                    statusSection

                    offlinePackageSection
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                .padding(.top, DesignSystem.Space.sm)
                .padding(.bottom, DesignSystem.Space.xxl)
            }
            .navigationTitle("Wuhan")
            .navigationBarTitleDisplayMode(.large)
            .modernListBackground()
            .dsOfflineBanner(isOnline: networkMonitor.isOnline, message: "Offline — showing bundled city data")
            .refreshable { await viewModel.load() }
            .toolbar {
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
            }
            .task { await viewModel.load() }
        }
    }

    // MARK: - Featured

    @ViewBuilder
    private func featuredCard(_ article: ArticleSummary) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            Text("FEATURED")
                .font(DesignSystem.Typeface.caption.weight(.semibold))
                .tracking(1)
                .foregroundStyle(DesignSystem.accent)

            Text(article.title)
                .font(DesignSystem.Typeface.title2)
                .foregroundStyle(DesignSystem.textPrimary)
                .lineLimit(3)

            Text(article.summary)
                .font(DesignSystem.Typeface.subheadline)
                .foregroundStyle(DesignSystem.textSecondary)
                .lineLimit(3)

            HStack(spacing: DesignSystem.Space.sm) {
                Text(FormattingHelpers.shortDateString(from: article.publishedAt))
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.textTertiary)

                if let url = ContentClient.canonicalURL(for: article) {
                    Link(destination: url) {
                        HStack(spacing: 4) {
                            Text("Read on realwuhan.com")
                            Image(systemName: "arrow.up.right")
                        }
                        .font(DesignSystem.Typeface.caption.weight(.medium))
                        .foregroundStyle(DesignSystem.accent)
                    }
                }
            }
            .padding(.top, DesignSystem.Space.xs)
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
                            .fill(DesignSystem.accent.opacity(0.1))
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
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                    .fill(DesignSystem.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                            .stroke(DesignSystem.divider, lineWidth: 0.5)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Status

    @ViewBuilder
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            DesignSystem.sectionLabel("App status")

            VStack(spacing: 0) {
                HStack {
                    Text("App version")
                    Spacer()
                    Text(viewModel.appVersion)
                        .foregroundStyle(DesignSystem.textSecondary)
                }
                .font(DesignSystem.Typeface.subheadline)
                .padding(.vertical, 12)
                .padding(.horizontal, DesignSystem.Space.md)

                Divider().overlay(DesignSystem.divider).padding(.leading, DesignSystem.Space.md)

                HStack {
                    Text("Content version")
                    Spacer()
                    Text(viewModel.bundledContentVersion)
                        .foregroundStyle(DesignSystem.textSecondary)
                }
                .font(DesignSystem.Typeface.subheadline)
                .padding(.vertical, 12)
                .padding(.horizontal, DesignSystem.Space.md)

                Divider().overlay(DesignSystem.divider).padding(.leading, DesignSystem.Space.md)

                HStack {
                    Text("Sync status")
                    Spacer()
                    Text(viewModel.isOnline ? "Synced" : "Offline")
                        .foregroundStyle(viewModel.isOnline ? DesignSystem.warmGreen : DesignSystem.textSecondary)
                }
                .font(DesignSystem.Typeface.subheadline)
                .padding(.vertical, 12)
                .padding(.horizontal, DesignSystem.Space.md)

                if let pkg = viewModel.packageVersion {
                    Divider().overlay(DesignSystem.divider).padding(.leading, DesignSystem.Space.md)
                    HStack {
                        Text("City package")
                        Spacer()
                        Text(pkg)
                            .foregroundStyle(DesignSystem.textSecondary)
                    }
                    .font(DesignSystem.Typeface.subheadline)
                    .padding(.vertical, 12)
                    .padding(.horizontal, DesignSystem.Space.md)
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
    }

    // MARK: - Offline package

    @ViewBuilder
    private var offlinePackageSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DesignSystem.sectionLabel("Offline package")

            if viewModel.isPackageInstalled {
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
                        Task { await viewModel.removePackage() }
                    } label: {
                        Text("Remove package")
                            .font(DesignSystem.Typeface.subheadline)
                    }
                    .disabled(viewModel.isUpdating)
                }
                .padding(DesignSystem.Space.lg)
            } else {
                VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                    VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                        Text("Download Wuhan package")
                            .font(DesignSystem.Typeface.headline)
                            .foregroundStyle(DesignSystem.textPrimary)
                    Text("Stories, places, and survival tips available without mobile data.")
                        .font(DesignSystem.Typeface.subheadline)
                        .foregroundStyle(DesignSystem.textSecondary)

                    if !networkMonitor.isOnline {
                        Text("Connect to Wi-Fi or cellular to download.")
                            .font(DesignSystem.Typeface.caption)
                            .foregroundStyle(DesignSystem.warmAmber)
                            .padding(.top, DesignSystem.Space.xs)
                    }
                    }

                    Button {
                        Task { await viewModel.downloadPackage() }
                    } label: {
                        HStack {
                            if viewModel.isUpdating {
                                ProgressView(value: viewModel.downloadProgress)
                                    .tint(.white)
                            } else {
                                Image(systemName: "arrow.down.circle.fill")
                            }
                            Text(viewModel.downloadProgressLabel.isEmpty ? "Download" : viewModel.downloadProgressLabel)
                                .font(DesignSystem.Typeface.subheadline.weight(.medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DesignSystem.accent)
                    .disabled(viewModel.isUpdating || viewModel.isLoading || !networkMonitor.isOnline)
                }
                .padding(DesignSystem.Space.lg)
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.warmRed)
                    .padding(.top, DesignSystem.Space.xs)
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
}
