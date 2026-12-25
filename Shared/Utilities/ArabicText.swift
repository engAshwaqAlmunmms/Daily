import Foundation

enum DigitStyle: String, CaseIterable, Sendable {
    case arabic
    case western

    var title: String {
        switch self {
        case .arabic: return "١٢٣"
        case .western: return "123"
        }
    }

    var locale: Locale {
        switch self {
        case .arabic: return Locale(identifier: "ar_SA@calendar=gregorian;numbers=arab")
        case .western: return Locale(identifier: "ar_SA@calendar=gregorian;numbers=latn")
        }
    }
}

/// كل نص يحتوي رقماً أو تاريخاً يمر من هنا حتى تبقى الأرقام بنمط واحد في التطبيق كله.
struct ArabicText: Sendable {
    var digits: DigitStyle

    init(digits: DigitStyle) {
        self.digits = digits
    }

    // MARK: الأرقام

    func number(_ value: Int) -> String {
        let text = String(value)
        guard digits == .arabic else { return text }
        let map: [Character: Character] = [
            "0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤",
            "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"
        ]
        return String(text.map { map[$0] ?? $0 })
    }

    func percent(_ value: Int) -> String {
        // علامة RLM تضع ٪ على يسار الرقم كما تُكتب بالعربية، حتى لو كان النص رقماً فقط.
        digits == .arabic ? "\u{200F}\(number(value))٪" : "\(value)%"
    }

    // MARK: صيغ العدد

    /// تمييز العدد: مهمة، مهمتان، ٣ مهام، ١١ مهمة.
    func tasks(_ count: Int) -> String {
        counted(count, zero: "لا مهام", one: "مهمة واحدة", two: "مهمتان", few: "مهام", many: "مهمة")
    }

    func remaining(_ count: Int) -> String {
        switch count {
        case 0: return "لم يبقَ شيء"
        case 1: return "بقيت مهمة واحدة"
        case 2: return "بقيت مهمتان"
        default: return "بقيت \(tasks(count))"
        }
    }

    func completed(_ count: Int) -> String {
        switch count {
        case 0: return "البداية بأي مهمة"
        case 1: return "أُنجزت مهمة واحدة"
        case 2: return "أُنجزت مهمتان"
        default: return "أُنجزت \(tasks(count))"
        }
    }

    func days(_ count: Int) -> String {
        counted(count, zero: "اليوم", one: "يوم واحد", two: "يومين", few: "أيام", many: "يوماً")
    }

    private func counted(_ count: Int, zero: String, one: String, two: String, few: String, many: String) -> String {
        switch count {
        case 0: return zero
        case 1: return one
        case 2: return two
        default:
            let tail = count % 100
            if (3...10).contains(tail) { return "\(number(count)) \(few)" }
            // ١٠٠ و١٠١ و١٠٢ يأتي معها المفرد المجرور: مئة يوم، مئة مهمة.
            if tail < 3 { return "\(number(count)) \(many == "يوماً" ? "يوم" : many)" }
            return "\(number(count)) \(many)"
        }
    }

    // MARK: التواريخ

    static let weekdays = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
    static let months = [
        "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
        "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"
    ]

    func weekday(_ day: DayKey) -> String {
        Self.weekdays[day.weekday - 1]
    }

    /// بلا «ال» حتى يتسع في الخلايا الضيقة.
    func shortWeekday(_ day: DayKey) -> String {
        String(weekday(day).dropFirst(2))
    }

    func month(_ day: DayKey) -> String {
        "\(Self.months[day.month - 1]) \(number(day.year))"
    }

    /// ٢٥ ديسمبر
    func shortDate(_ day: DayKey) -> String {
        "\(number(day.day)) \(Self.months[day.month - 1])"
    }

    /// ٢٠ ديسمبر – ٢٦ ديسمبر
    func range(_ first: DayKey, _ last: DayKey) -> String {
        "\u{200F}\(shortDate(first)) – \(shortDate(last))"
    }

    /// الجمعة، ٢٥ ديسمبر
    func fullDate(_ day: DayKey) -> String {
        "\(weekday(day))، \(shortDate(day))"
    }

    /// اليوم / أمس / غداً، وإلا التاريخ الكامل.
    func relativeDate(_ day: DayKey, today: DayKey) -> String {
        switch today.days(until: day) {
        case 0: return "اليوم"
        case -1: return "أمس"
        case 1: return "غداً"
        default: return fullDate(day)
        }
    }

    /// ٩:٣٠ ص
    func time(minutes: Int) -> String {
        let hour = minutes / 60
        let minute = minutes % 60
        let hour12 = hour % 12 == 0 ? 12 : hour % 12
        let minuteText = (minute < 10 ? number(0) : "") + number(minute)
        return "\(number(hour12)):\(minuteText) \(hour < 12 ? "ص" : "م")"
    }

    func time(_ date: Date, calendar: Calendar = .daily) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return time(minutes: (parts.hour ?? 0) * 60 + (parts.minute ?? 0))
    }

    // MARK: عبارات

    static func greeting(hour: Int) -> String {
        (4..<12).contains(hour) ? "صباح الخير" : "مساء الخير"
    }

    func carriedBadge(_ task: DailyTask, on day: DayKey) -> String {
        let late = task.daysLate(on: day)
        return late <= 1 ? "مرحّلة من يوم سابق" : "مرحّلة منذ \(days(late))"
    }
}
