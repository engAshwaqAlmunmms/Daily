import SwiftUI

struct CalendarView: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    @Environment(\.openTask) private var openTask
    var model: CalendarViewModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: text.month(model.month)) {
                PeriodSwitcher(previousLabel: "الشهر السابق", nextLabel: "الشهر التالي") { value in
                    withAnimation(.snappy) { model.changeMonth(by: value) }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            DayStrip(model: model)
                .padding(.vertical, 14)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    dayHeader
                    content
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var dayHeader: some View {
        let log = model.log
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(text.relativeDate(model.selectedDay, today: model.today))
                    .font(.heading(20, relativeTo: .title2))
                    .foregroundStyle(palette.ink)
                    .accessibilityAddTraits(.isHeader)
                // اليوم الفارغ لا يُعرض عليه صفر.
                if !log.isEmpty {
                    Text("\(text.completed(log.completed.count)) من أصل \(text.number(log.total))")
                        .font(.body(15))
                        .foregroundStyle(palette.mutedInk)
                }
            }
            Spacer()
            if model.selectedDay != model.today {
                Button {
                    withAnimation(.snappy) { model.goToToday() }
                } label: {
                    Text("العودة إلى اليوم")
                        .font(.label(14))
                        .foregroundStyle(palette.ink)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .overlay(Capsule().strokeBorder(palette.ink.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(PressableStyle())
            }
        }
        .frame(minHeight: 52)
        .padding(.horizontal, 4)
    }

    @ViewBuilder
    private var content: some View {
        let log = model.log
        if log.isEmpty {
            EmptyDayView(copy: .make(for: model.selectedDay, today: model.today), style: .quiet) {
                openTask(.new(model.selectedDay))
            }
            .id(model.selectedDay)
        } else {
            TaskListSection(entries: log.entries, day: model.selectedDay)
        }
    }
}

/// شريط أيام الشهر. يبدأ من اليمين، ويتوسطه اليوم المختار.
private struct DayStrip: View {
    var model: CalendarViewModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 6) {
                    ForEach(model.days) { day in
                        DayCapsule(
                            log: model.log(for: day),
                            isSelected: day == model.selectedDay,
                            isToday: day == model.today
                        ) {
                            withAnimation(.snappy(duration: 0.25)) { model.select(day) }
                        }
                        .id(day)
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .frame(height: 104)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .onAppear { proxy.scrollTo(model.selectedDay, anchor: .center) }
            .onChange(of: model.selectedDay) { _, day in
                withAnimation(.snappy) { proxy.scrollTo(day, anchor: .center) }
            }
        }
    }
}

private struct DayCapsule: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    var log: DayLog
    var isSelected: Bool
    var isToday: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(text.shortWeekday(log.day))
                    .font(.label(12, relativeTo: .caption))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(text.number(log.day.day))
                    .font(.display(21))
                DayMarker(log: log, color: ink)
                    .frame(width: 10, height: 10)
            }
            .foregroundStyle(ink)
            .frame(width: 60, height: 100)
            .background(isSelected ? Palette.lemon : palette.card, in: Capsule())
            .overlay {
                if isToday && !isSelected {
                    Capsule().strokeBorder(palette.cardInk, lineWidth: 1.5).padding(4)
                }
            }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(isToday ? "اليوم، " : "")\(text.fullDate(log.day))")
        .accessibilityValue(log.isEmpty ? "لا مهام" : "\(text.tasks(log.total))، \(text.percent(log.percent))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var ink: Color { isSelected ? Palette.charcoal : palette.cardInk }
}

/// نقطة حالة اليوم: ممتلئة = اكتمل، حلقة تمتلئ = جزئي، بلا نقطة = يوم فارغ.
struct DayMarker: View {
    var log: DayLog
    var color: Color

    var body: some View {
        ZStack {
            if log.isAllDone {
                Circle().fill(color)
            } else if !log.isEmpty {
                Circle().strokeBorder(color, lineWidth: 1.2)
                Circle()
                    .inset(by: 2.5)
                    .trim(from: 0, to: log.progress)
                    .stroke(color, lineWidth: 5)
                    .rotationEffect(.degrees(-90))
                    .clipShape(Circle())
            }
        }
        .accessibilityHidden(true)
    }
}
