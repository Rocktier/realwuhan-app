import Foundation

@MainActor
final class TripViewModel: ObservableObject {
    @Published var trips: [Trip] = []
    @Published var showingNewTrip = false

    private let store = TripStore.shared

    var isEmpty: Bool { trips.isEmpty }
    var totalCount: Int { trips.count }

    func loadTrips() {
        trips = store.trips
    }

    func createTrip(name: String, startDate: Date, endDate: Date) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let days = generateDays(from: startDate, to: endDate)
        let trip = Trip(
            id: UUID().uuidString,
            name: trimmedName,
            startDate: startDate,
            endDate: endDate,
            days: days
        )
        store.save(trip)
        trips = store.trips
    }

    func deleteTrip(_ id: String) {
        store.delete(id)
        trips = store.trips
    }

    func addPlaceToDay(tripId: String, dayId: String, placeId: String, title: String) {
        guard let tripIndex = trips.firstIndex(where: { $0.id == tripId }),
              let dayIndex = trips[tripIndex].days.firstIndex(where: { $0.id == dayId }) else { return }
        let item = TripItem(
            id: UUID().uuidString,
            placeId: placeId,
            title: title,
            note: "",
            order: trips[tripIndex].days[dayIndex].items.count
        )
        trips[tripIndex].days[dayIndex].items.append(item)
        store.save(trips[tripIndex])
    }

    func removeItemFromDay(tripId: String, dayId: String, itemId: String) {
        guard let tripIndex = trips.firstIndex(where: { $0.id == tripId }),
              let dayIndex = trips[tripIndex].days.firstIndex(where: { $0.id == dayId }) else { return }
        trips[tripIndex].days[dayIndex].items.removeAll { $0.id == itemId }
        store.save(trips[tripIndex])
    }

    func updateTripName(tripId: String, name: String) {
        guard let index = trips.firstIndex(where: { $0.id == tripId }) else { return }
        trips[index].name = name
        store.save(trips[index])
    }

    func trip(by id: String) -> Trip? {
        trips.first { $0.id == id }
    }

    private func generateDays(from start: Date, to end: Date) -> [TripDay] {
        let calendar = Calendar.current
        var days: [TripDay] = []
        var current = calendar.startOfDay(for: start)
        let endDay = calendar.startOfDay(for: end)
        while current <= endDay {
            days.append(TripDay(id: UUID().uuidString, date: current, items: []))
            current = calendar.date(byAdding: .day, value: 1, to: current) ?? current
        }
        return days
    }
}