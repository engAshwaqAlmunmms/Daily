import Foundation

/// رسائل الأيام الفارغة. القاعدة: ترحيب أو دعوة، بلا لوم ولا «٠٪»، وبصيغة لا تفترض جنس المستخدم.
struct EmptyDayCopy: Equatable, Sendable {
    var title: String
    var message: String
    /// nil عندما لا معنى للإضافة، كالأيام الماضية.
    var action: String?

    private static let todayOptions = [
        EmptyDayCopy(title: "يومك صفحة جديدة", message: "فكرة واحدة صغيرة تكفي للبداية.", action: "إضافة مهمة"),
        EmptyDayCopy(title: "مساحة هادئة لليوم", message: "الوقت مناسب لشيء بسيط يستحق الاهتمام.", action: "إضافة مهمة"),
        EmptyDayCopy(title: "اليوم مفتوح لأي فكرة", message: "كل ما يخطر على البال مكانه هنا.", action: "إضافة مهمة")
    ]

    static func make(for day: DayKey, today: DayKey) -> EmptyDayCopy {
        if day < today {
            return EmptyDayCopy(title: "يوم هادئ", message: "لا مهام هنا، والراحة جزء من الإيقاع.", action: nil)
        }
        if day > today {
            return EmptyDayCopy(title: "مساحة لخطط قادمة", message: "هذا اليوم جاهز لأي مهمة تناسبه.", action: "إضافة مهمة لهذا اليوم")
        }
        // تتغير الرسالة من يوم إلى آخر وتثبت خلال اليوم نفسه.
        return todayOptions[day.day % todayOptions.count]
    }
}
