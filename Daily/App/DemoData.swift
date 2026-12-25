#if DEBUG
import Foundation

/// بيانات لاختبارات الواجهة ولقطات الشاشة فقط، في الذاكرة وبعيداً عن بيانات المستخدم.
/// لا تُضمَّن في نسخة Release.
@MainActor
enum DemoData {
    static func launchState() -> AppLaunch.State? {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-uiTesting"),
              let container = try? SharedStore.makeContainer(inMemory: true) else { return nil }
        let suite = "daily.ui-testing"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let preferences = AppPreferences(defaults: defaults)
        if arguments.contains("-light") { preferences.appearance = .light }

        let repository = TaskRepository(container: container)
        if arguments.contains("-seed") { try? seed(repository) }
        return .ready(TaskStore(repository: repository, reloadWidgets: {}), preferences, ReminderService())
    }

    /// يحاكي ثلاثة أسابيع من الاستخدام عبر الدوال الحقيقية نفسها.
    static func seed(_ repository: TaskRepository, now: Date = Date()) throws {
        let today = DayKey(now)
        let titles = ["قراءة كتاب", "ممارسة الرياضة", "مراجعة الميزانية", "ترتيب المكتب", "اتصال بالعائلة"]
        for offset in stride(from: -20, through: -1, by: 1) {
            let day = today.adding(days: offset)
            let date = day.startDate().addingTimeInterval(9 * 3600)
            try repository.rollOver(today: day, now: date)
            // يوم راحة كل أسبوع حتى تظهر الأيام الفارغة.
            guard offset % 7 != 0 else { continue }
            for index in 0..<(3 + abs(offset) % 3) {
                let task = try repository.add(TaskDraft(title: titles[index], day: day), now: date)
                let isLeftForToday = offset == -1 && index == 1
                if !isLeftForToday, (index + abs(offset)) % 4 != 0 {
                    try repository.setCompleted(task.id, true, today: day, now: date.addingTimeInterval(3600))
                }
            }
            // ما بقي يُنجز في صباح اليوم التالي، ما عدا آخر يومين.
            if offset < -2 {
                let next = day.adding(days: 1)
                try repository.rollOver(today: next, now: date.addingTimeInterval(24 * 3600))
                for task in try repository.fetchAll() where !task.isCompleted {
                    try repository.setCompleted(task.id, true, today: next, now: date.addingTimeInterval(25 * 3600))
                }
            }
        }
        try repository.rollOver(today: today, now: now)

        let samples: [(String, String, Int?, TaskPriority, Bool)] = [
            ("مشي نصف ساعة", "", 7 * 60, .normal, true),
            ("اجتماع الفريق الأسبوعي", "مراجعة خطة الإطلاق", 10 * 60 + 30, .high, false),
            ("إنهاء عرض المشروع", "", 13 * 60, .normal, false),
            ("شراء مستلزمات البيت", "", nil, .normal, true)
        ]
        for sample in samples {
            let draft = TaskDraft(title: sample.0, details: sample.1, day: today, minutes: sample.2, priority: sample.3)
            let task = try repository.add(draft, now: now)
            if sample.4 { try repository.setCompleted(task.id, true, today: today, now: now) }
        }
        try repository.add(TaskDraft(title: "موعد الأسنان", day: today.adding(days: 1), minutes: 16 * 60), now: now)
    }
}
#endif
