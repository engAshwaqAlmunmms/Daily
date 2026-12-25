import SwiftUI

/// خطوط مائلة. في كل التطبيق تعني شيئاً واحداً: مهمة مرحّلة.
struct HatchShape: Shape {
    var spacing: CGFloat = 5

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x = rect.minX - rect.height
        while x < rect.maxX {
            path.move(to: CGPoint(x: x, y: rect.maxY))
            path.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
            x += spacing
        }
        return path
    }
}

enum PillState: Hashable {
    case done
    case carried
    case open
}

/// كبسولة واحدة تمثل مهمة: ممتلئة = مكتملة، مخططة = مرحّلة، مفرغة = متبقية.
struct TaskPill: View {
    var state: PillState
    var color: Color

    var body: some View {
        ZStack {
            switch state {
            case .done:
                Capsule().fill(color)
            case .carried:
                HatchShape(spacing: 4)
                    .stroke(color, lineWidth: 1.1)
                    .clipShape(Capsule())
                Capsule().strokeBorder(color, lineWidth: 1.2)
            case .open:
                Capsule().strokeBorder(color, lineWidth: 1.2)
            }
        }
        .accessibilityHidden(true)
    }
}

extension DayLog {
    /// كبسولة لكل مهمة، المكتملة أولاً. إذا زادت المهام على الحد تُعرض بالنسبة.
    func pills(limit: Int) -> [PillState] {
        guard total > 0 else { return [] }
        let done = completed.count
        let carried = remaining.filter { $0.task.isCarriedOver || $0.status != .pending }.count
        let open = total - done - carried
        if total <= limit {
            return Array(repeating: .done, count: done)
                + Array(repeating: .carried, count: carried)
                + Array(repeating: .open, count: open)
        }
        let scaledDone = min(limit - (isAllDone ? 0 : 1), done * limit / total)
        let scaledCarried = min(limit - scaledDone, carried * limit / total)
        return Array(repeating: .done, count: scaledDone)
            + Array(repeating: .carried, count: scaledCarried)
            + Array(repeating: .open, count: limit - scaledDone - scaledCarried)
    }
}

/// شبكة الإنجاز في بطاقة اليوم.
struct PillGrid: View {
    var pills: [PillState]
    var columns: Int
    var color: Color
    var pillHeight: CGFloat = 14
    var spacing: CGFloat = 5

    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns),
            spacing: spacing
        ) {
            ForEach(Array(pills.enumerated()), id: \.offset) { _, state in
                TaskPill(state: state, color: color)
                    .frame(height: pillHeight)
            }
        }
    }
}

/// خيط متموّج يمتد عبر البطاقات الفارغة، مأخوذ من خياطة الكرة.
struct ThreadShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * w, y: rect.minY + y * h)
        }
        var path = Path()
        path.move(to: point(1.05, 0.30))
        path.addCurve(to: point(0.60, 0.42), control1: point(0.86, 0.02), control2: point(0.74, 0.10))
        path.addCurve(to: point(0.30, 0.66), control1: point(0.48, 0.70), control2: point(0.46, 1.02))
        path.addCurve(to: point(-0.05, 0.50), control1: point(0.18, 0.40), control2: point(0.08, 0.36))
        return path
    }
}

struct SeamThread: View {
    var color: Color
    var progress: CGFloat = 1

    var body: some View {
        ZStack {
            ThreadShape()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            ThreadShape()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 14, dash: [2.5, 11]))
        }
        .accessibilityHidden(true)
    }
}
