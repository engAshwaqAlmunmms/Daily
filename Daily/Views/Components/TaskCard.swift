import SwiftUI

/// بطاقة مهمة. الشكل يتبع الحالة:
/// ليمونية = أولوية عالية، ممتلئة = عادية، مخططة الحافة = مرحّلة، مفرغة = مكتملة.
struct TaskCard: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text

    var entry: DayLog.Entry
    var day: DayKey
    /// nil في الأيام الماضية، فسجلها للعرض فقط.
    var onToggle: (() -> Void)?
    var onOpen: () -> Void

    private var task: DailyTask { entry.task }

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            checkmark
            Button(action: onOpen) {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 16)
                    .padding(.trailing, 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(accessibilityText)
            .accessibilityHint("عرض التفاصيل")
        }
        .frame(minHeight: 74)
        .background { background }
        .clipShape(shape)
        .contentShape(shape)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
    }

    private var checkmark: some View {
        Button {
            onToggle?()
        } label: {
            BallCheckmark(isCompleted: entry.isCompleted, outline: ink)
                .frame(width: 62)
                .frame(minHeight: 74)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(onToggle == nil)
        .sensoryFeedback(trigger: entry.isCompleted) { _, isCompleted in
            isCompleted ? .success : .selection
        }
        .accessibilityLabel(entry.isCompleted ? "إلغاء إكمال \(task.title)" : "إكمال \(task.title)")
        .accessibilityHidden(onToggle == nil)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(task.title)
                .font(.strong(17))
                .strikethrough(entry.isCompleted, color: mutedInk)
                .foregroundStyle(entry.isCompleted ? mutedInk : ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if !metadata.isEmpty || isCarried {
                VStack(alignment: .leading, spacing: 6) {
                    if !metadata.isEmpty {
                        Text(metadata)
                            .font(.body(14))
                            .foregroundStyle(mutedInk)
                            .lineLimit(1)
                    }
                    if isCarried { carriedBadge }
                }
            }
        }
    }

    private var carriedBadge: some View {
        HStack(spacing: 6) {
            TaskPill(state: .carried, color: ink)
                .frame(width: 22, height: 11)
            Text(carriedText)
                .font(.label(13))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    @ViewBuilder
    private var background: some View {
        if entry.isCompleted {
            shape.strokeBorder(Palette.gray.opacity(0.5), lineWidth: 1)
        } else {
            shape.fill(isHighlighted ? Palette.lemon : palette.card)
        }
    }

    private var isHighlighted: Bool { task.priority == .high && !entry.isCompleted }
    private var isCarried: Bool {
        if case .carriedAway = entry.status { return true }
        return !entry.isCompleted && task.isCarriedOver
    }

    private var carriedText: String {
        if case .carriedAway(let next) = entry.status {
            return "انتقلت إلى \(text.weekday(next))"
        }
        return text.carriedBadge(task, on: day)
    }

    private var ink: Color {
        if entry.isCompleted { return palette.ink }
        return isHighlighted ? Palette.charcoal : palette.cardInk
    }

    private var mutedInk: Color {
        if entry.isCompleted { return palette.mutedInk }
        return isHighlighted ? Palette.charcoal : palette.mutedCardInk
    }

    private var metadata: String {
        var parts: [String] = []
        if entry.isCompleted, let completedAt = task.completedAt {
            parts.append("أُنجزت \(text.time(completedAt))")
        } else if let minutes = task.scheduledMinutes {
            parts.append(text.time(minutes: minutes))
        }
        if isHighlighted { parts.append("أولوية عالية") }
        if !task.details.isEmpty, !entry.isCompleted { parts.append(task.details) }
        return parts.joined(separator: " · ")
    }

    private var accessibilityText: String {
        var parts = [task.title]
        if !metadata.isEmpty { parts.append(metadata) }
        if isCarried { parts.append(carriedText) }
        parts.append(entry.isCompleted ? "مكتملة" : "غير مكتملة")
        return parts.joined(separator: "، ")
    }
}
