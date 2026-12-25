import SwiftUI

/// اليوم الفارغ: خيط الكرة يعبر البطاقة وتستقر الكرة في طرفه.
struct EmptyDayView: View {
    enum Style {
        /// بطاقة ليمونية كبيرة في الصفحة الرئيسية.
        case hero
        /// بطاقة بإطار في التقويم والسجل.
        case quiet
    }

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0

    var copy: EmptyDayCopy
    var style: Style
    var onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                SeamThread(color: ink, progress: progress)
                GeometryReader { proxy in
                    SoftballMark(
                        size: ballSize,
                        fill: style == .hero ? Palette.white : Palette.lemon,
                        seam: Palette.charcoal
                    )
                    .overlay(Circle().strokeBorder(Palette.charcoal, lineWidth: 2))
                    .rotationEffect(.degrees(Double(1 - progress) * -260))
                    .position(x: proxy.size.width * 0.30, y: proxy.size.height * 0.66)
                    .scaleEffect(progress > 0 ? 1 : 0.6)
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            .frame(height: style == .hero ? 190 : 120)
            .clipped()

            VStack(alignment: .leading, spacing: 6) {
                Text(copy.title)
                    .font(.display(style == .hero ? 26 : 19))
                Text(copy.message)
                    .font(.body(style == .hero ? 17 : 15))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .padding(.horizontal, 24)

            if let action = copy.action {
                PrimaryButton(
                    title: action,
                    icon: "plus",
                    fill: style == .hero ? Palette.charcoal : Palette.lemon,
                    ink: style == .hero ? Palette.white : Palette.charcoal,
                    action: onAdd
                )
                .padding(.horizontal, 20)
                .padding(.top, 22)
            }
        }
        .foregroundStyle(ink)
        .padding(.bottom, style == .hero ? 20 : 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if style == .hero {
                RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.lemon)
            } else {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Palette.gray.opacity(0.5), lineWidth: 1)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: style == .hero ? 32 : 28, style: .continuous))
        .onAppear {
            if reduceMotion {
                progress = 1
            } else {
                withAnimation(.easeOut(duration: 1.1)) { progress = 1 }
            }
        }
    }

    private var ink: Color { style == .hero ? Palette.charcoal : palette.ink }
    private var ballSize: CGFloat { style == .hero ? 84 : 52 }
}
