import SwiftUI

struct BookmarksListView: View {
    @StateObject private var favStore = FavoritesStore.shared
    @StateObject private var favVM = FavoritesViewModel()

    var body: some View {
        List {
            if !favVM.savedArticles.isEmpty {
                Section("Articles") {
                    ForEach(favVM.savedArticles) { item in
                        HStack {
                            Image(systemName: "book")
                                .font(.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Text(item.summary)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                    .lineLimit(1)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                favStore.remove(item.id)
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            if !favVM.savedPlaces.isEmpty {
                Section("Places") {
                    ForEach(favVM.savedPlaces) { item in
                        HStack {
                            Image(systemName: "mappin")
                                .font(.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Text(item.summary)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                    .lineLimit(1)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                favStore.remove(item.id)
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            if !favVM.savedTips.isEmpty {
                Section("Tips") {
                    ForEach(favVM.savedTips) { item in
                        HStack {
                            Image(systemName: "lightbulb")
                                .font(.caption)
                                .foregroundStyle(DesignSystem.textTertiary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Text(item.summary)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textTertiary)
                                    .lineLimit(1)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                favStore.remove(item.id)
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            if favStore.isEmpty {
                ContentUnavailableView(
                    "No Bookmarks",
                    systemImage: "star",
                    description: Text("Tap the star icon on articles, places, or tips to save them here.")
                )
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .modernListBackground()
        #endif
        .navigationTitle("Bookmarks")
        .onAppear { favVM.load() }
        .onChange(of: favStore.items.count) { _ in favVM.load() }
    }
}