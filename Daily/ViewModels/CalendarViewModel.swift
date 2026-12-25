import Foundation
import Observation

@MainActor
@Observable
final class CalendarViewModel {
    private(set) var selectedDay: DayKey
    private(set) var month: DayKey

    @ObservationIgnored private let store: TaskStore

    init(store: TaskStore) {
        self.store = store
        selectedDay = store.today
        month = store.today.firstOfMonth
    }

    var today: DayKey { store.today }
    var days: [DayKey] { month.daysInMonth }
    var log: DayLog { store.log(for: selectedDay) }
    var canAdd: Bool { selectedDay >= today }

    func log(for day: DayKey) -> DayLog { store.log(for: day) }

    func select(_ day: DayKey) {
        selectedDay = day
        month = day.firstOfMonth
    }

    func goToToday() { select(today) }

    func changeMonth(by value: Int) {
        month = month.addingMonths(value)
        let isCurrentMonth = month == today.firstOfMonth
        selectedDay = isCurrentMonth ? today : month
    }
}
