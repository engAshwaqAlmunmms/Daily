import Foundation
import Observation
import SwiftUI

enum Appearance: String, CaseIterable {
    case dark
    case light
    case system

    var title: String {
        switch self {
        case .dark: return "داكن"
        case .light: return "فاتح"
        case .system: return "الجهاز"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

/// إعدادات المستخدم. تُحفظ في App Group حتى تقرأها الـ Widgets.
@MainActor
@Observable
final class AppPreferences {
    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: SettingsKey.appearance) }
    }
    var digits: DigitStyle {
        didSet { defaults.set(digits.rawValue, forKey: SettingsKey.digits) }
    }
    var ordering: TaskOrdering {
        didSet { defaults.set(ordering.rawValue, forKey: SettingsKey.ordering) }
    }
    var userName: String {
        didSet { defaults.set(userName, forKey: SettingsKey.userName) }
    }
    var remindersEnabled: Bool {
        didSet { defaults.set(remindersEnabled, forKey: SettingsKey.remindersEnabled) }
    }
    /// كم دقيقة قبل الموعد.
    var reminderLead: Int {
        didSet { defaults.set(reminderLead, forKey: SettingsKey.reminderLead) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    var text: ArabicText { ArabicText(digits: digits) }

    init(defaults: UserDefaults = SharedStore.defaults) {
        self.defaults = defaults
        appearance = Appearance(rawValue: defaults.string(forKey: SettingsKey.appearance) ?? "") ?? .dark
        digits = DigitStyle(rawValue: defaults.string(forKey: SettingsKey.digits) ?? "") ?? .arabic
        ordering = TaskOrdering(rawValue: defaults.string(forKey: SettingsKey.ordering) ?? "") ?? .time
        userName = defaults.string(forKey: SettingsKey.userName) ?? ""
        remindersEnabled = defaults.bool(forKey: SettingsKey.remindersEnabled)
        reminderLead = defaults.integer(forKey: SettingsKey.reminderLead)
    }
}
