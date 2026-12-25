import Foundation

/// مفاتيح الإعدادات المحفوظة في App Group، يقرؤها التطبيق والـ Widgets.
enum SettingsKey {
    static let digits = "digits"
    static let appearance = "appearance"
    static let userName = "userName"
    static let ordering = "ordering"
    static let remindersEnabled = "remindersEnabled"
    static let reminderLead = "reminderLead"
}

extension ArabicText {
    /// حسب اختيار المستخدم في الإعدادات.
    static var current: ArabicText {
        let raw = SharedStore.defaults.string(forKey: SettingsKey.digits) ?? ""
        return ArabicText(digits: DigitStyle(rawValue: raw) ?? .arabic)
    }
}

extension TaskOrdering {
    static var current: TaskOrdering {
        let raw = SharedStore.defaults.string(forKey: SettingsKey.ordering) ?? ""
        return TaskOrdering(rawValue: raw) ?? .time
    }
}
