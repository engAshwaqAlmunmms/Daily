import SwiftUI

/// ألوان التطبيق الأربعة، ولا لون خامس.
///
/// الوضعان متعاكسان: في الداكن بطاقات بيضاء على فحمي، وفي الفاتح بطاقات فحمية على أبيض.
/// الرمادي يُستخدم للنص على الفحمي فقط، لأن تباينه على الأبيض والليموني ضعيف للقراءة.
struct Palette: Equatable {
    static let charcoal = Color(red: 0x17 / 255, green: 0x17 / 255, blue: 0x17 / 255)
    static let lemon = Color(red: 0xF2 / 255, green: 0xF5 / 255, blue: 0x6A / 255)
    static let white = Color(red: 0xF7 / 255, green: 0xF7 / 255, blue: 0xF3 / 255)
    static let gray = Color(red: 0x88 / 255, green: 0x88 / 255, blue: 0x88 / 255)

    var isDark: Bool

    var background: Color { isDark ? Self.charcoal : Self.white }
    var ink: Color { isDark ? Self.white : Self.charcoal }
    var mutedInk: Color { isDark ? Self.gray : Self.charcoal }
    var card: Color { ink }
    var cardInk: Color { background }
    var mutedCardInk: Color { isDark ? Self.charcoal : Self.gray }
    /// الليموني على خلفية بيضاء لا يُرى، فيحل محله الفحمي.
    var accentInk: Color { isDark ? Self.lemon : Self.charcoal }
}

extension EnvironmentValues {
    var palette: Palette { Palette(isDark: colorScheme == .dark) }
}

private struct ArabicTextKey: EnvironmentKey {
    static let defaultValue = ArabicText(digits: .arabic)
}

extension EnvironmentValues {
    var arabicText: ArabicText {
        get { self[ArabicTextKey.self] }
        set { self[ArabicTextKey.self] = newValue }
    }
}

extension View {
    /// العربية واتجاه RTL ونمط الأرقام، تُطبّق على جذر كل نافذة وكل Widget.
    func arabicEnvironment(_ text: ArabicText) -> some View {
        environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, text.digits.locale)
            .environment(\.calendar, .daily)
            .environment(\.arabicText, text)
    }
}
