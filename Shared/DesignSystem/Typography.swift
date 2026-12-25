import SwiftUI

/// Alexandria للعناوين والأرقام الكبيرة، وIBM Plex Sans Arabic لبقية النصوص.
/// كل الأحجام مرتبطة بإعداد حجم الخط في الجهاز.
extension Font {
    static func display(_ size: CGFloat, relativeTo style: TextStyle = .title) -> Font {
        .custom("Alexandria-Bold", size: size, relativeTo: style)
    }

    static func heading(_ size: CGFloat, relativeTo style: TextStyle = .headline) -> Font {
        .custom("Alexandria-SemiBold", size: size, relativeTo: style)
    }

    static func body(_ size: CGFloat, relativeTo style: TextStyle = .body) -> Font {
        .custom("IBMPlexSansArabic-Regular", size: size, relativeTo: style)
    }

    static func label(_ size: CGFloat, relativeTo style: TextStyle = .subheadline) -> Font {
        .custom("IBMPlexSansArabic-Medium", size: size, relativeTo: style)
    }

    static func strong(_ size: CGFloat, relativeTo style: TextStyle = .body) -> Font {
        .custom("IBMPlexSansArabic-SemiBold", size: size, relativeTo: style)
    }
}
