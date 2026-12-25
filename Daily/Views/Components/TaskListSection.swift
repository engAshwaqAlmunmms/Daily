import SwiftUI

/// قائمة بطاقات ليوم واحد، بكل إجراءاتها. تُستخدم في الرئيسية والتقويم والسجل.
struct TaskListSection: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.openTask) private var openTask

    var entries: [DayLog.Entry]
    var day: DayKey
    /// موجود فقط عند تفعيل الترتيب اليدوي.
    var mover: HomeViewModel?

    var body: some View {
        ForEach(entries) { entry in
            card(for: entry)
                .contextMenu { menu(for: entry) }
                .modifier(ReorderModifier(id: entry.id, mover: entry.isCompleted ? nil : mover))
                .transition(.asymmetric(insertion: .opacity, removal: .opacity.combined(with: .scale(scale: 0.95))))
        }
    }

    private func card(for entry: DayLog.Entry) -> some View {
        TaskCard(
            entry: entry,
            day: day,
            onToggle: day < store.today ? nil : { toggle(entry) },
            onOpen: { openTask(.details(entry.id)) }
        )
    }

    private func toggle(_ entry: DayLog.Entry) {
        withAnimation(.snappy(duration: 0.45)) {
            store.setCompleted(entry.id, !entry.isCompleted)
        }
    }

    @ViewBuilder
    private func menu(for entry: DayLog.Entry) -> some View {
        if day >= store.today {
            Button(entry.isCompleted ? "إلغاء الإكمال" : "إكمال", systemImage: "circle") { toggle(entry) }
        } else if entry.isCompleted {
            Button("إعادتها إلى مهام اليوم", systemImage: "arrow.uturn.backward") { toggle(entry) }
        }
        Button("تعديل", systemImage: "pencil") { openTask(.edit(entry.id)) }
        if let mover {
            if mover.canMove(entry.id, by: -1) {
                Button("نقل لأعلى", systemImage: "arrow.up") { withAnimation { mover.move(entry.id, by: -1) } }
            }
            if mover.canMove(entry.id, by: 1) {
                Button("نقل لأسفل", systemImage: "arrow.down") { withAnimation { mover.move(entry.id, by: 1) } }
            }
        }
        Button("حذف", systemImage: "trash") {
            withAnimation(.snappy) { store.delete(entry.id) }
        }
    }
}

private struct ReorderModifier: ViewModifier {
    var id: UUID
    var mover: HomeViewModel?

    func body(content: Content) -> some View {
        if let mover {
            content
                .draggable(id.uuidString)
                .dropDestination(for: String.self) { items, _ in
                    guard let moved = items.first.flatMap(UUID.init(uuidString:)) else { return false }
                    withAnimation(.snappy) { mover.move(moved, onto: id) }
                    return true
                }
        } else {
            content
        }
    }
}

// MARK: فتح تفاصيل المهمة من أي شاشة

enum TaskRoute: Equatable {
    case details(UUID)
    case edit(UUID)
    case new(DayKey)
}

private struct OpenTaskKey: EnvironmentKey {
    static let defaultValue: (TaskRoute) -> Void = { _ in }
}

extension EnvironmentValues {
    var openTask: (TaskRoute) -> Void {
        get { self[OpenTaskKey.self] }
        set { self[OpenTaskKey.self] = newValue }
    }
}
