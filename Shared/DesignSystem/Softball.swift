import SwiftUI

/// هندسة الكرة نفسها المستخدمة في أيقونة التطبيق، بوحدة نصف القطر.
enum SoftballGeometry {
    /// مركز قوس الخياطة ونصف قطره.
    static let seamCenter: CGFloat = 1.5
    static let seamRadius: CGFloat = 1.08
    /// نصف الزاوية التي يقطع عندها القوس حافة الكرة.
    static let seamHalfAngle: Double = 41.8
    static let tilt: Double = -24
}

/// خطّا الخياطة على جانبي الكرة. يقبل `trim` لرسمهما بالتدريج.
struct SeamShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let half = SoftballGeometry.seamHalfAngle
        var path = Path()
        for side in [CGFloat(-1), 1] {
            let origin = CGPoint(x: center.x + side * SoftballGeometry.seamCenter * radius, y: center.y)
            let base = side < 0 ? 0.0 : 180.0
            let start = Angle.degrees(base - half)
            path.move(to: CGPoint(
                x: origin.x + CGFloat(cos(start.radians)) * SoftballGeometry.seamRadius * radius,
                y: origin.y + CGFloat(sin(start.radians)) * SoftballGeometry.seamRadius * radius
            ))
            path.addArc(
                center: origin,
                radius: SoftballGeometry.seamRadius * radius,
                startAngle: start,
                endAngle: .degrees(base + half),
                clockwise: false
            )
        }
        return path
    }
}

/// كرة الـ Softball المرسومة بألوان الهوية.
struct SoftballMark: View {
    var size: CGFloat
    var fill: Color
    var seam: Color
    /// من 0 إلى 1: مقدار ما خيط من الكرة.
    var seamProgress: CGFloat = 1
    var showsStitches = true

    var body: some View {
        ZStack {
            Circle().fill(fill)
            seams(width: max(1.2, size * 0.045), dash: [])
            if showsStitches {
                // خط عريض بشرطات قصيرة يعطي الغرز العمودية على مسار الخياطة.
                seams(width: size * 0.17, dash: [size * 0.034, size * 0.088])
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .rotationEffect(.degrees(SoftballGeometry.tilt))
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func seams(width: CGFloat, dash: [CGFloat]) -> some View {
        SeamShape()
            .trim(from: 0, to: seamProgress)
            .stroke(seam, style: StrokeStyle(lineWidth: width, dash: dash))
    }
}

/// مؤشر إكمال المهمة: دائرة فارغة تتحول إلى كرة تُخاط أمامك.
struct BallCheckmark: View {
    var isCompleted: Bool
    var size: CGFloat = 30
    var outline: Color
    var fill: Color = Palette.lemon
    var seam: Color = Palette.charcoal

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(outline, lineWidth: 2)
                .opacity(isCompleted ? 0 : 1)
            SoftballMark(
                size: size,
                fill: fill,
                seam: seam,
                seamProgress: isCompleted ? 1 : 0,
                showsStitches: size >= 26
            )
            .scaleEffect(isCompleted ? 1 : 0.4)
            .opacity(isCompleted ? 1 : 0)
        }
        .frame(width: size, height: size)
    }
}
