import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    @ObservationIgnored private let store: TaskStore
    @ObservationIgnored private let preferences: AppPreferences

    init(store: TaskStore, preferences: AppPreferences) {
        self.store = store
        self.preferences = preferences
    }

    var today: DayKey { store.today }
    var log: DayLog { store.log(for: store.today, ordering: preferences.ordering) }
    var isManualOrder: Bool { preferences.ordering == .manual }

    func greeting(at date: Date = Date()) -> String {
        let hour = Calendar.daily.component(.hour, from: date)
        let name = preferences.userName.trimmingCharacters(in: .whitespacesAndNewlines)
        let greeting = ArabicText.greeting(hour: hour)
        return name.isEmpty ? greeting : "\(greeting)، \(name)"
    }

    /// السحب والإفلات: توضع المهمة في مكان المهمة الهدف.
    func move(_ id: UUID, onto target: UUID) {
        var ids = log.remaining.map(\.id)
        guard id != target, let from = ids.firstIndex(of: id), let to = ids.firstIndex(of: target) else { return }
        ids.remove(at: from)
        ids.insert(id, at: to)
        store.reorder(ids)
    }

    func canMove(_ id: UUID, by offset: Int) -> Bool {
        guard isManualOrder else { return false }
        let ids = log.remaining.map(\.id)
        guard let index = ids.firstIndex(of: id) else { return false }
        return ids.indices.contains(index + offset)
    }

    func move(_ id: UUID, by offset: Int) {
        let ids = log.remaining.map(\.id)
        guard canMove(id, by: offset), let index = ids.firstIndex(of: id) else { return }
        move(id, onto: ids[index + offset])
    }
}
