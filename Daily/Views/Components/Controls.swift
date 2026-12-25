import SwiftUI

struct PrimaryButton: View {
    var title: String
    var icon: String?
    var fill: Color = Palette.lemon
    var ink: Color = Palette.charcoal
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 15, weight: .bold))
                }
                Text(title).font(.heading(16))
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(fill, in: Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

/// زر دائري بأيقونة، بمساحة لمس 44 نقطة.
struct CircleButton: View {
    @Environment(\.palette) private var palette
    var icon: String
    var label: String
    var ink: Color?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ink ?? palette.ink)
                .frame(width: 44, height: 44)
                .overlay(Circle().strokeBorder((ink ?? palette.ink).opacity(0.35), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

/// اختيار واحد من عدة خيارات قصيرة.
struct ChoiceRow<Value: Hashable>: View {
    @Environment(\.palette) private var palette
    var options: [(value: Value, title: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(.snappy(duration: 0.2)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.label(15))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(isSelected ? Palette.charcoal : palette.ink)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(isSelected ? Palette.lemon : Color.clear, in: Capsule())
                        .overlay(
                            Capsule().strokeBorder(
                                isSelected ? Palette.charcoal : Palette.gray,
                                lineWidth: isSelected && palette.isDark ? 0 : 1
                            )
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(PressableStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// مفتاح تشغيل بألوان الهوية بدل أخضر النظام.
struct LemonToggleStyle: ToggleStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.22)) { configuration.isOn.toggle() }
        } label: {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 0)
                Capsule()
                    .fill(configuration.isOn ? Palette.lemon : Color.clear)
                    .overlay(
                        Capsule().strokeBorder(
                            configuration.isOn && !palette.isDark ? Palette.charcoal : Palette.gray,
                            lineWidth: configuration.isOn && palette.isDark ? 0 : 1.5
                        )
                    )
                    .frame(width: 52, height: 31)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle()
                            .fill(configuration.isOn ? Palette.charcoal : Palette.gray)
                            .padding(5)
                    }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

struct ScreenHeader<Trailing: View>: View {
    @Environment(\.palette) private var palette
    var title: String
    var subtitle: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.display(26, relativeTo: .largeTitle))
                    .foregroundStyle(palette.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(.body(15))
                        .foregroundStyle(palette.mutedInk)
                }
            }
            Spacer(minLength: 0)
            trailing
        }
        .frame(minHeight: 56)
    }
}

/// التنقل بين الشهور أو الأسابيع. السهمان يتبعان اتجاه القراءة العربي تلقائياً.
struct PeriodSwitcher: View {
    var previousLabel: String
    var nextLabel: String
    var canGoForward = true
    var ink: Color?
    var change: (Int) -> Void

    var body: some View {
        HStack(spacing: 8) {
            CircleButton(icon: "chevron.backward", label: previousLabel, ink: ink) { change(-1) }
            CircleButton(icon: "chevron.forward", label: nextLabel, ink: ink) { change(1) }
                .opacity(canGoForward ? 1 : 0.3)
                .disabled(!canGoForward)
        }
    }
}
