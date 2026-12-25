import SwiftUI
import WidgetKit

@main
struct DailyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        HomeScreenWidget()
        LockScreenWidget()
    }
}

struct TodayEntry: TimelineEntry {
    var date: Date
    var data: TodayWidgetData
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: Date(), data: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        if context.isPreview {
            completion(TodayEntry(date: Date(), data: .sample))
        } else {
            completion(entries(now: Date())[0])
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let now = Date()
        let nextMidnight = DayKey(now).adding(days: 1).startDate()
        completion(Timeline(entries: entries(now: now), policy: .after(nextMidnight)))
    }

    /// قراءة فقط. الترحيل يُحسب في الذاكرة هنا، ويحفظه التطبيق أو زر الإكمال.
    private func entries(now: Date) -> [TodayEntry] {
        let text = ArabicText.current
        do {
            let tasks = try TaskRepository.shared().fetchAll()
            return TodayTimeline.pages(tasks: tasks, now: now, ordering: .current).map {
                TodayEntry(date: $0.date, data: TodayWidgetData(log: $0.log, text: text))
            }
        } catch {
            let empty = DayLog(day: DayKey(now), entries: [])
            return [TodayEntry(date: now, data: TodayWidgetData(log: empty, text: text, isUnavailable: true))]
        }
    }
}

struct HomeScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyHome", provider: TodayProvider()) { entry in
            HomeWidgetEntryView(data: entry.data)
        }
        .configurationDisplayName("مهام اليوم")
        .description("المتبقي من مهام اليوم ونسبة الإنجاز، مع إكمال المهام مباشرة.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyLock", provider: TodayProvider()) { entry in
            LockWidgetEntryView(data: entry.data)
        }
        .configurationDisplayName("إنجاز اليوم")
        .description("عدد المهام المتبقية ونسبة الإنجاز على شاشة القفل.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

private struct HomeWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var data: TodayWidgetData

    var body: some View {
        Group {
            switch family {
            case .systemSmall: SmallWidgetView(data: data)
            case .systemMedium: MediumWidgetView(data: data)
            default: LargeWidgetView(data: data)
            }
        }
        .containerBackground(for: .widget) {
            family == .systemMedium ? WidgetTheme.white.background : WidgetTheme.charcoal.background
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .arabicEnvironment(data.text)
        .widgetURL(destination.url)
    }

    /// ضغطة على Widget فارغ تفتح لوحة الإضافة مباشرة.
    private var destination: DeepLink {
        data.log.isEmpty && !data.isUnavailable ? .add : .today
    }
}

private struct LockWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var data: TodayWidgetData

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: CircularLockView(data: data)
            case .accessoryRectangular: RectangularLockView(data: data)
            default: InlineLockView(data: data)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
        .arabicEnvironment(data.text)
        .widgetURL(DeepLink.today.url)
    }
}
