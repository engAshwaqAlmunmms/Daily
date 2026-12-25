import Foundation

/// يوم تقويمي مجرد (سنة/شهر/يوم) بلا ساعة ولا منطقة زمنية.
///
/// تخزين اليوم بهذه الصورة بدل `Date` هو ما يجعل الترحيل صحيحاً عند السفر:
/// «مهمة يوم الاثنين» تبقى ليوم الاثنين مهما تغيّرت المنطقة الزمنية للجهاز.
struct DayKey: Hashable, Comparable, Codable, Sendable, Identifiable {
    /// بصيغة yyyyMMdd، مثل 20261225.
    let rawValue: Int

    var id: Int { rawValue }
    var year: Int { rawValue / 10_000 }
    var month: Int { rawValue / 100 % 100 }
    var day: Int { rawValue % 100 }

    init(rawValue: Int) {
        self.rawValue = rawValue
    }

    init(year: Int, month: Int, day: Int) {
        rawValue = year * 10_000 + month * 100 + day
    }

    init(_ date: Date, calendar: Calendar = .daily) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    static func < (lhs: DayKey, rhs: DayKey) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// بداية اليوم (منتصف الليل) في منطقة التقويم المعطى.
    func startDate(calendar: Calendar = .daily) -> Date {
        let parts = DateComponents(year: year, month: month, day: day)
        // بعض المناطق تتخطى منتصف الليل عند التوقيت الصيفي، و startOfDay يعالج ذلك.
        return calendar.startOfDay(for: calendar.date(from: parts) ?? .distantPast)
    }

    func adding(days: Int) -> DayKey {
        let calendar = Calendar.utc
        let base = startDate(calendar: calendar)
        return DayKey(calendar.date(byAdding: .day, value: days, to: base) ?? base, calendar: calendar)
    }

    func days(until other: DayKey) -> Int {
        let calendar = Calendar.utc
        return calendar.dateComponents(
            [.day],
            from: startDate(calendar: calendar),
            to: other.startDate(calendar: calendar)
        ).day ?? 0
    }

    var firstOfMonth: DayKey {
        DayKey(year: year, month: month, day: 1)
    }

    func addingMonths(_ value: Int) -> DayKey {
        let calendar = Calendar.utc
        let base = firstOfMonth.startDate(calendar: calendar)
        return DayKey(calendar.date(byAdding: .month, value: value, to: base) ?? base, calendar: calendar)
    }

    var daysInMonth: [DayKey] {
        let first = firstOfMonth
        let count = first.days(until: first.addingMonths(1))
        return (0..<count).map { first.adding(days: $0) }
    }

    /// 1 = الأحد … 7 = السبت.
    var weekday: Int {
        let calendar = Calendar.utc
        return calendar.component(.weekday, from: startDate(calendar: calendar))
    }

    /// أيام الأسبوع السبعة التي يقع فيها هذا اليوم.
    func week(firstWeekday: Int) -> [DayKey] {
        let offset = (weekday - firstWeekday + 7) % 7
        let start = adding(days: -offset)
        return (0..<7).map { start.adding(days: $0) }
    }
}

extension Calendar {
    /// التقويم الميلادي بمنطقة الجهاز الحالية. محسوب في كل مرة حتى يلتقط تغيّر المنطقة.
    static var daily: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        calendar.firstWeekday = Calendar.current.firstWeekday
        return calendar
    }

    /// للحسابات بين الأيام فقط، بلا تأثير للتوقيت الصيفي.
    static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }()
}
