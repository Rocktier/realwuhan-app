import SwiftUI

struct PlanTabView: View {
    @StateObject private var viewModel = TripViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isEmpty {
                    emptyState
                } else {
                    tripList
                }
            }
            .navigationTitle("Plan")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.showingNewTrip = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .tint(DesignSystem.accent)
                }
            }
            .sheet(isPresented: $viewModel.showingNewTrip) {
                NewTripSheet { name, start, end in
                    viewModel.createTrip(name: name, startDate: start, endDate: end)
                }
            }
            .task { viewModel.loadTrips() }
        }
    }

    private var tripList: some View {
        ScrollView {
            VStack(spacing: DesignSystem.Space.md) {
                ForEach(viewModel.trips) { trip in
                    NavigationLink(destination: TripDetailView(viewModel: viewModel, tripId: trip.id)) {
                        tripCard(trip)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, DesignSystem.Space.lg)
            .padding(.top, DesignSystem.Space.sm)
            .padding(.bottom, DesignSystem.Space.xxl + 56)
        }
        .modernListBackground()
    }

    private func tripCard(_ trip: Trip) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(trip.name)
                    .font(DesignSystem.Typeface.headline)
                    .foregroundStyle(DesignSystem.textPrimary)
                Text("\(trip.days.count) day\(trip.days.count == 1 ? "" : "s")")
                    .font(DesignSystem.Typeface.caption)
                    .foregroundStyle(DesignSystem.textSecondary)
                Text(dateRangeString(trip.startDate, trip.endDate))
                    .font(DesignSystem.Typeface.caption2)
                    .foregroundStyle(DesignSystem.textTertiary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(DesignSystem.textTertiary)
        }
        .padding(DesignSystem.Space.lg)
        .nothingCard()
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                viewModel.deleteTrip(trip.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: "map")
                .font(.system(size: 36))
                .foregroundStyle(DesignSystem.textTertiary)
            Text("No trips yet")
                .font(DesignSystem.Typeface.headline)
                .foregroundStyle(DesignSystem.textPrimary)
            Text("Create your first Wuhan itinerary!")
                .font(DesignSystem.Typeface.body)
                .foregroundStyle(DesignSystem.textSecondary)
            Button {
                viewModel.showingNewTrip = true
            } label: {
                Text("Create Trip")
                    .font(DesignSystem.Typeface.subheadline.weight(.medium))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(DesignSystem.accent)
                    )
                    .foregroundStyle(DesignSystem.textOnAccent)
            }
            .buttonStyle(.plain)
            .padding(.top, DesignSystem.Space.sm)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func dateRangeString(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
    }
}