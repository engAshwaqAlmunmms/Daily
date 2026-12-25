import AppIntents
import SwiftUI
import WidgetKit

/// محتوى الـ Widgets. موجود في Shared حتى تستطيع الاختبارات رسمه كصور،
/// أما التسجيل والجدول الزمني ففي هدف DailyWidgets.
struct TodayWidgetData {
    var log: DayLog
    var text: ArabicText
    /// تعذّرت القراءة، كأن يكون التطبيق لم يُفتح بعد إعادة تشغيل الجهاز.
    var isUnavailable = false

    var copy: EmptyDayCopy { .make(for: log.day, today: log.day) }

    /// عناوين بديلة عن المهام في معرض الـ Widgets قبل إضافتها.
    static var sample: TodayWidgetData {
        let day = DayKey(Date())
        let titles = [("قراءة كتاب", true), ("ممارسة الرياضة", false), ("إنهاء مشروع", false), ("ترتيب المكتب", true)]
        let entries = titles.map { title, isDone in
            DayLog.Entry(
                task: DailyTask(title: title, scheduledDay: day, isCompleted: isDone, originalDay: day),
                status: isDone ? .completed : .pending
            )
        }
        return TodayWidgetData(
            log: DayLog(day: day, entries: entries.sorted { !$0.isCompleted && $1.isCompleted }),
            text: .current
        )
    }
}

/// ألوان الـ Widget ثابتة حسب نوعه، لا حسب وضع الجهاز.
struct WidgetTheme {
    var background: Color
    var ink: Color
    var muted: Color
    var accent: Color

    static let charcoal = WidgetTheme(
        background: Palette.charcoal, ink: Palette.white, muted: Palette.gray, accent: Palette.lemon
    )
    static let white = WidgetTheme(
        background: Palette.white, ink: Palette.charcoal, muted: Palette.charcoal, accent: Palette.charcoal
    )
}

// MARK: الشاشة الرئيسية

struct SmallWidgetView: View {
    var data: TodayWidgetData
    private let theme = WidgetTheme.charcoal

    var body: some View {
        let log = data.log
        VStack(alignment: .leading, spacing: 0) {
            if log.isEmpty || data.isUnavailable {
                WidgetMessage(data: data, theme: theme)
            } else if log.isAllDone {
                SoftballMark(size: 54, fill: Palette.lemon, seam: Palette.charcoal)
                    .widgetAccentable()
                Spacer(minLength: 4)
                Text("يوم مكتمل").font(.heading(17))
                Text(data.text.completed(log.completed.count))
                    .font(.body(13))
                    .foregroundStyle(theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                Text(data.text.number(log.remaining.count))
                    .font(.display(52))
                    .foregroundStyle(theme.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                    .widgetAccentable()
                Text(log.remaining.count == 1 ? "مهمة متبقية" : "متبقية اليوم")
                    .font(.label(14))
                Spacer(minLength: 4)
                WidgetProgress(log: log, text: data.text, theme: theme)
            }
        }
        .foregroundStyle(theme.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

struct MediumWidgetView: View {
    var data: TodayWidgetData
    private let theme = WidgetTheme.white

    var body: some View {
        let log = data.log
        HStack(alignment: .top, spacing: 16) {
            if log.isEmpty || data.isUnavailable {
                WidgetMessage(data: data, theme: theme)
                Spacer(minLength: 0)
                if !data.isUnavailable { AddLink() }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text(data.text.percent(log.percent))
                        .font(.display(30))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                    Text(data.text.remaining(log.remaining.count))
                        .font(.label(13))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    PillGrid(pills: log.pills(limit: 12), columns: 3, color: theme.ink, pillHeight: 9, spacing: 4)
                }
                .frame(width: 104, alignment: .leading)
                .accessibilityElement(children: .combine)
                WidgetTaskList(entries: Array(prioritized(log).prefix(3)), data: data, theme: theme)
            }
        }
        .foregroundStyle(theme.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func prioritized(_ log: DayLog) -> [DayLog.Entry] {
        log.remaining.isEmpty ? log.completed : log.remaining
    }
}

struct LargeWidgetView: View {
    var data: TodayWidgetData
    private let theme = WidgetTheme.charcoal

    var body: some View {
        let log = data.log
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(data.text.fullDate(log.day))
                        .font(.body(13))
                        .foregroundStyle(theme.muted)
                    Text(log.isEmpty ? "مهام اليوم" : data.text.remaining(log.remaining.count))
                        .font(.heading(19))
                }
                Spacer()
                AddLink()
            }
            if log.isEmpty || data.isUnavailable {
                SeamThread(color: Palette.lemon)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(.horizontal, -16)
                WidgetMessage(data: data, theme: theme)
            } else {
                WidgetProgress(log: log, text: data.text, theme: theme)
                // ارتفاع الـ Widget الكبير يختلف بين الأجهزة، فيُعرض أكبر عدد يتسع.
                ViewThatFits(in: .vertical) {
                    list(log, limit: 7)
                    list(log, limit: 6)
                    list(log, limit: 5)
                    list(log, limit: 4)
                }
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(theme.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func list(_ log: DayLog, limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetTaskList(entries: Array(log.entries.prefix(limit)), data: data, theme: theme, isCompact: true)
            if log.total > limit {
                Text("و\(data.text.tasks(log.total - limit)) في التطبيق")
                    .font(.body(13))
                    .foregroundStyle(theme.muted)
            }
        }
    }
}

private struct WidgetTaskList: View {
    var entries: [DayLog.Entry]
    var data: TodayWidgetData
    var theme: WidgetTheme
    /// الوقت وعلامة الترحيل في السطر نفسه بدل سطر ثانٍ.
    var isCompact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(entries) { entry in
                HStack(spacing: 10) {
                    Button(intent: ToggleTaskIntent(taskID: entry.id, isCompleted: !entry.isCompleted)) {
                        BallCheckmark(isCompleted: entry.isCompleted, size: 25, outline: theme.ink)
                            .overlay {
                                if entry.isCompleted { Circle().strokeBorder(Palette.charcoal, lineWidth: 1) }
                            }
                            .widgetAccentable()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(entry.isCompleted ? "إلغاء إكمال \(entry.task.title)" : "إكمال \(entry.task.title)")

                    let layout = isCompact
                        ? AnyLayout(HStackLayout(spacing: 8))
                        : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                    layout {
                        Text(entry.task.title)
                            .font(.strong(15))
                            .strikethrough(entry.isCompleted)
                            .foregroundStyle(entry.isCompleted ? theme.muted : theme.ink)
                            .lineLimit(1)
                        if isCompact { Spacer(minLength: 0) }
                        if let caption = caption(entry) {
                            Text(caption)
                                .font(.body(12))
                                .foregroundStyle(theme.muted)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .frame(minHeight: isCompact ? 26 : 32)
            }
        }
    }

    private func caption(_ entry: DayLog.Entry) -> String? {
        guard !entry.isCompleted else { return nil }
        var parts: [String] = []
        if let minutes = entry.task.scheduledMinutes { parts.append(data.text.time(minutes: minutes)) }
        if entry.task.isCarriedOver { parts.append("مرحّلة") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private struct WidgetProgress: View {
    var log: DayLog
    var text: ArabicText
    var theme: WidgetTheme

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().strokeBorder(Palette.gray, lineWidth: 1)
                    Capsule()
                        .fill(theme.accent)
                        .frame(width: log.completed.isEmpty ? 0 : max(12, proxy.size.width * log.progress))
                        .widgetAccentable()
                }
            }
            .frame(height: 12)
            Text(text.percent(log.percent))
                .font(.strong(14))
                .contentTransition(.numericText())
        }
    }
}

/// يوم فارغ أو بيانات غير متاحة. دعوة قصيرة، بلا أصفار.
private struct WidgetMessage: View {
    var data: TodayWidgetData
    var theme: WidgetTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SoftballMark(size: 44, fill: Palette.lemon, seam: Palette.charcoal)
                .overlay(Circle().strokeBorder(Palette.charcoal, lineWidth: 1.5))
                .widgetAccentable()
                .padding(.bottom, 6)
            Text(data.isUnavailable ? "مهامك في التطبيق" : data.copy.title)
                .font(.heading(16))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(data.isUnavailable ? "ضغطة واحدة لعرضها." : data.copy.message)
                .font(.body(13))
                .foregroundStyle(theme.muted)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
    }
}

private struct AddLink: View {
    var body: some View {
        Link(destination: DeepLink.add.url) {
            Image(systemName: "plus")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Palette.charcoal)
                .frame(width: 38, height: 38)
                .background(Palette.lemon, in: Circle())
                .overlay(Circle().strokeBorder(Palette.charcoal, lineWidth: 1))
        }
        .accessibilityLabel("إضافة مهمة")
    }
}

// MARK: شاشة القفل

struct CircularLockView: View {
    var data: TodayWidgetData

    var body: some View {
        let log = data.log
        Gauge(value: log.progress) {
            Text("المهام")
        } currentValueLabel: {
            if log.isEmpty {
                Image(systemName: "plus")
            } else if log.isAllDone {
                Image(systemName: "checkmark")
            } else {
                Text(data.text.number(log.remaining.count)).font(.display(20))
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
        .accessibilityLabel(log.isEmpty ? data.copy.title : data.text.remaining(log.remaining.count))
        .accessibilityValue(log.isEmpty ? "" : data.text.percent(log.percent))
    }
}

struct RectangularLockView: View {
    var data: TodayWidgetData

    var body: some View {
        let log = data.log
        VStack(alignment: .leading, spacing: 3) {
            if log.isEmpty {
                Text(data.copy.title).font(.heading(15)).widgetAccentable()
                Text(data.copy.message).font(.body(13)).lineLimit(2)
            } else {
                HStack(spacing: 4) {
                    Text(log.isAllDone ? "يوم مكتمل" : data.text.remaining(log.remaining.count))
                        .font(.heading(15))
                        .widgetAccentable()
                    Spacer(minLength: 0)
                    Text(data.text.percent(log.percent)).font(.strong(13))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                Text(log.remaining.first?.task.title ?? data.text.completed(log.completed.count))
                    .font(.body(13))
                    .lineLimit(1)
                PillGrid(
                    pills: log.pills(limit: 8),
                    columns: min(log.total, 8),
                    color: .primary,
                    pillHeight: 8,
                    spacing: 3
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct InlineLockView: View {
    var data: TodayWidgetData

    var body: some View {
        let log = data.log
        if log.isEmpty {
            Text(data.copy.title)
        } else if log.isAllDone {
            Text("يوم مكتمل")
        } else {
            Text(verbatim: "\(data.text.remaining(log.remaining.count)) · \(data.text.percent(log.percent))")
        }
    }
}
