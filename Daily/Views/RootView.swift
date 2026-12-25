import SwiftUI
import UIKit

enum AppTab: String, CaseIterable, Identifiable {
    case home, calendar, history, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "الرئيسية"
        case .calendar: return "التقويم"
        case .history: return "السجل"
        case .settings: return "الإعدادات"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .calendar: return "calendar"
        case .history: return "circle.grid.3x3"
        case .settings: return "gearshape"
        }
    }
}

private enum ActiveSheet: Identifiable {
    case editor(EditorMode)
    case details(UUID)

    var id: String {
        switch self {
        case .editor(let mode): return "editor-\(mode.id)"
        case .details(let id): return "details-\(id.uuidString)"
        }
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: TaskStore
    @State private var preferences: AppPreferences
    @State private var home: HomeViewModel
    @State private var calendar: CalendarViewModel
    @State private var history: HistoryViewModel
    @State private var tab: AppTab = .home
    @State private var sheet: ActiveSheet?

    private let reminders: ReminderService

    init(store: TaskStore, preferences: AppPreferences, reminders: ReminderService) {
        _store = State(initialValue: store)
        _preferences = State(initialValue: preferences)
        _home = State(initialValue: HomeViewModel(store: store, preferences: preferences))
        _calendar = State(initialValue: CalendarViewModel(store: store))
        _history = State(initialValue: HistoryViewModel(store: store))
        self.reminders = reminders
    }

    var body: some View {
        RootContent(tab: tab, home: home, calendar: calendar, history: history, reminders: reminders)
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
            .environment(store)
            .environment(preferences)
            .environment(\.openTask, open)
            .sheet(item: $sheet) { sheet in
                sheetContent(sheet)
                    .environment(store)
                    .environment(preferences)
                    .environment(\.openTask, open)
                    .arabicEnvironment(preferences.text)
                    .preferredColorScheme(preferences.appearance.colorScheme)
            }
            .alert("حدث خطأ", isPresented: errorBinding) {
                Button("حسناً") {}
            } message: {
                Text(store.errorMessage ?? "")
            }
            .preferredColorScheme(preferences.appearance.colorScheme)
            .onOpenURL(perform: handle)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refresh() }
            }
            // منتصف الليل والتطبيق مفتوح، وتغيير المنطقة الزمنية، وتعديل ساعة الجهاز.
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in refresh() }
    }

    private func refresh() {
        let previous = store.today
        withAnimation(.snappy) { store.refresh() }
        guard store.today != previous else { return }
        // من كان يتصفح «اليوم» ينتقل معه إلى اليوم الجديد.
        if calendar.selectedDay == previous { calendar.goToToday() }
        if history.selectedDay == previous { history.select(store.today) }
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            if let deletion = store.lastDeletion {
                UndoToast(
                    onUndo: { withAnimation(.snappy) { store.undoDeletion() } }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: deletion.id) {
                    try? await Task.sleep(for: .seconds(5))
                    guard !Task.isCancelled else { return }
                    withAnimation(.snappy) { store.dismissUndo(deletion) }
                }
            }
            NavigationBar(tab: $tab) {
                sheet = .editor(.new(dayForNewTask))
            }
        }
        .padding(.bottom, 6)
        .background(alignment: .bottom) { BottomFade() }
    }

    /// زر (+) يضيف إلى اليوم المعروض في التقويم، وإلى اليوم الحالي في بقية الشاشات.
    private var dayForNewTask: DayKey {
        tab == .calendar && calendar.canAdd ? calendar.selectedDay : store.today
    }

    private func open(_ route: TaskRoute) {
        switch route {
        case .new(let day):
            sheet = .editor(.new(day))
        case .details(let id):
            sheet = .details(id)
        case .edit(let id):
            if let task = store.task(id) { sheet = .editor(.edit(task)) }
        }
    }

    /// روابط الـ Widgets.
    private func handle(_ url: URL) {
        guard let link = DeepLink(url: url) else { return }
        tab = .home
        store.refresh()
        sheet = link == .add ? .editor(.new(store.today)) : nil
    }

    @ViewBuilder
    private func sheetContent(_ sheet: ActiveSheet) -> some View {
        switch sheet {
        case .editor(let mode):
            TaskEditorView(model: TaskEditorViewModel(mode: mode, store: store))
        case .details(let id):
            TaskDetailView(taskID: id)
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}

private struct RootContent: View {
    @Environment(\.palette) private var palette
    var tab: AppTab
    var home: HomeViewModel
    var calendar: CalendarViewModel
    var history: HistoryViewModel
    var reminders: ReminderService

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            switch tab {
            case .home: HomeView(model: home)
            case .calendar: CalendarView(model: calendar)
            case .history: HistoryView(model: history)
            case .settings: SettingsView(reminders: reminders)
            }
        }
    }
}

/// يُخفي المحتوى تدريجياً خلف شريط التنقل حتى لا يظهر نص مقطوع أسفله.
private struct BottomFade: View {
    @Environment(\.palette) private var palette

    var body: some View {
        LinearGradient(
            stops: [
                .init(color: palette.background.opacity(0), location: 0),
                .init(color: palette.background, location: 0.6)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: 140)
        // يمتد تحت الشريط حتى حافة الشاشة السفلية.
        .padding(.bottom, -50)
        .allowsHitTesting(false)
    }
}

/// شريط التنقل العائم، وزر الإضافة في منتصفه.
struct NavigationBar: View {
    @Binding var tab: AppTab
    var onAdd: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            item(.home)
            item(.calendar)
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Palette.charcoal)
                    .frame(width: 56, height: 56)
                    .background(Palette.lemon, in: Circle())
                    .padding(.horizontal, 6)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("إضافة مهمة")
            .accessibilityIdentifier("add-task")
            item(.history)
            item(.settings)
        }
        .padding(6)
        .background(Palette.charcoal, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.gray.opacity(0.45), lineWidth: 1))
        .padding(.horizontal, 16)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func item(_ item: AppTab) -> some View {
        let isSelected = tab == item
        return Button {
            tab = item
        } label: {
            VStack(spacing: 4) {
                Image(systemName: item.icon)
                    .symbolVariant(isSelected ? .fill : .none)
                    .font(.system(size: 19, weight: .medium))
                    .frame(height: 22)
                Text(item.title)
                    .font(.label(11, relativeTo: .caption2))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isSelected ? Palette.lemon : Palette.gray)
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("tab-\(item.rawValue)")
    }
}

private struct UndoToast: View {
    var onUndo: () -> Void

    var body: some View {
        HStack {
            Text("حُذفت المهمة")
                .font(.label(15))
                .foregroundStyle(Palette.white)
            Spacer()
            Button("تراجع", action: onUndo)
                .font(.strong(15))
                .foregroundStyle(Palette.lemon)
                .frame(minWidth: 60, minHeight: 44)
        }
        .padding(.horizontal, 20)
        .background(Palette.charcoal, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.gray.opacity(0.45), lineWidth: 1))
        .padding(.horizontal, 16)
    }
}
