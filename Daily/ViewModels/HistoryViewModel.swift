import Foundation
import Observation

@MainActor
@Observable
final class HistoryViewModel {
    private(set) var selectedDay: DayKey
    private(set) var month: DayKey

    @ObservationIgnored private let store: TaskStore

    init(store: TaskStore) {
        self.store = store
        selectedDay = store.today
        month = store.today.firstOfMonth
    }

    var today: DayKey { store.today }
    var log: DayLog { store.log(for: selectedDay) }
    var week: [DayLog] {
        selectedDay.week(firstWeekday: Calendar.daily.firstWeekday).map { store.log(for: $0) }
    }

    /// خلايا الشهر، تبدأ بخانات فارغة حتى يقع اليوم الأول تحت عموده.
    var cells: [DayKey?] {
        let first = Calendar.daily.firstWeekday
        let leading = (month.weekday - first + 7) % 7
        return Array(repeating: nil, count: leading) + month.daysInMonth.map { Optional($0) }
    }

    var weekdayHeaders: [DayKey] { today.week(firstWeekday: Calendar.daily.firstWeekday) }

    /// السجل للماضي واليوم؛ المستقبل مكانه صفحة التقويم.
    var canGoForward: Bool { month < today.firstOfMonth }
    var canGoToNextWeek: Bool { (week.last?.day ?? today) < today }

    func log(for day: DayKey) -> DayLog { store.log(for: day) }
    func isSelectable(_ day: DayKey) -> Bool { day <= today }

    func select(_ day: DayKey) {
        guard isSelectable(day) else { return }
        selectedDay = day
        month = day.firstOfMonth
    }

    func changeMonth(by value: Int) {
        guard value < 0 || canGoForward else { return }
        month = month.addingMonths(value)
    }

    func changeWeek(by value: Int) {
        guard value < 0 || canGoToNextWeek else { return }
        select(min(selectedDay.adding(days: value * 7), today))
    }
}
