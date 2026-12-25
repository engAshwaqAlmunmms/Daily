import SwiftUI

struct HistoryView: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    var model: HistoryViewModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                ScreenHeader(title: "السجل") { EmptyView() }
                WeekGridCard(model: model)
                MonthGrid(model: model)
                    .padding(.top, 20)
                daySection
                    .padding(.top, 20)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var daySection: some View {
        let log = model.log
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text(text.relativeDate(model.selectedDay, today: model.today))
                    .font(.heading(20, relativeTo: .title2))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if !log.isEmpty {
                    Text(text.percent(log.percent))
                        .font(.display(24))
                        .accessibilityLabel("نسبة الإنجاز \(text.percent(log.percent))")
                }
            }
            .foregroundStyle(palette.ink)
            .padding(.horizontal, 4)

            if log.isEmpty {
                EmptyDayView(copy: historyCopy, style: .quiet) {}
                    .id(model.selectedDay)
            } else {
                group("المكتملة", log.completed)
                group(model.selectedDay == model.today ? "المتبقية" : "انتقلت إلى اليوم التالي", log.remaining)
            }
        }
    }

    /// السجل للمراجعة، فلا يحمل زر إضافة حتى لليوم الحالي.
    private var historyCopy: EmptyDayCopy {
        var copy = EmptyDayCopy.make(for: model.selectedDay, today: model.today)
        copy.action = nil
        return copy
    }

    @ViewBuilder
    private func group(_ title: String, _ entries: [DayLog.Entry]) -> some View {
        if !entries.isEmpty {
            // verbatim: النص المركّب العادي يعزل أجزاءه فيُقرأ السطر من اليسار.
            Text(verbatim: "\(title) · \(text.number(entries.count))")
                .font(.label(15))
                .foregroundStyle(palette.mutedInk)
                .padding(.top, 8)
                .padding(.horizontal, 4)
            TaskListSection(entries: entries, day: model.selectedDay)
        }
    }
}

/// شبكة الأسبوع: عمود لكل يوم، وكبسولة لكل مهمة.
private struct WeekGridCard: View {
    @Environment(\.arabicText) private var text
    var model: HistoryViewModel

    private let rows = 5

    var body: some View {
        let week = model.week
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("إنتاجية الأسبوع")
                        .font(.heading(19))
                    if let first = week.first, let last = week.last {
                        Text(text.range(first.day, last.day))
                            .font(.body(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 4)
                PeriodSwitcher(
                    previousLabel: "الأسبوع السابق",
                    nextLabel: "الأسبوع التالي",
                    canGoForward: model.canGoToNextWeek,
                    ink: Palette.charcoal
                ) { value in
                    withAnimation(.snappy) { model.changeWeek(by: value) }
                }
            }
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(week, id: \.day) { log in
                    column(log)
                }
            }
            legend
        }
        .foregroundStyle(Palette.charcoal)
        .padding(20)
        .background(Palette.lemon, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    private func column(_ log: DayLog) -> some View {
        let isSelected = log.day == model.selectedDay
        return Button {
            withAnimation(.snappy) { model.select(log.day) }
        } label: {
            VStack(spacing: 5) {
                Spacer(minLength: 0)
                if log.isEmpty {
                    Circle()
                        .fill(Palette.charcoal)
                        .frame(width: 4, height: 4)
                        .padding(.bottom, 5)
                } else {
                    // الأحدث إنجازاً في الأسفل، كأن العمود يمتلئ.
                    ForEach(Array(log.pills(limit: rows).reversed().enumerated()), id: \.offset) { _, state in
                        TaskPill(state: state, color: Palette.charcoal)
                            .frame(height: 14)
                    }
                }
                Text(text.shortWeekday(log.day))
                    .font(isSelected ? .strong(12, relativeTo: .caption) : .body(12, relativeTo: .caption))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
                    .frame(height: 24)
                    .overlay {
                        if isSelected { Capsule().strokeBorder(Palette.charcoal, lineWidth: 1.2) }
                    }
                    .padding(.top, 3)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 124)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!model.isSelectable(log.day))
        .accessibilityLabel(text.fullDate(log.day))
        .accessibilityValue(log.isEmpty ? "لا مهام" : "\(text.completed(log.completed.count)) من \(text.number(log.total))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem(.done, "مكتملة")
            legendItem(.carried, "مرحّلة")
            legendItem(.open, "متبقية")
        }
        .accessibilityHidden(true)
    }

    private func legendItem(_ state: PillState, _ title: String) -> some View {
        HStack(spacing: 5) {
            TaskPill(state: state, color: Palette.charcoal)
                .frame(width: 20, height: 10)
            Text(title).font(.body(13, relativeTo: .caption))
        }
    }
}

private struct MonthGrid: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    var model: HistoryViewModel

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(text.month(model.month))
                    .font(.heading(20, relativeTo: .title2))
                    .foregroundStyle(palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                PeriodSwitcher(
                    previousLabel: "الشهر السابق",
                    nextLabel: "الشهر التالي",
                    canGoForward: model.canGoForward
                ) { value in
                    withAnimation(.snappy) { model.changeMonth(by: value) }
                }
            }
            .padding(.horizontal, 4)

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(model.weekdayHeaders) { day in
                    Text(text.shortWeekday(day))
                        .font(.body(12, relativeTo: .caption))
                        .foregroundStyle(palette.mutedInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.bottom, 4)
                        .accessibilityHidden(true)
                }
                ForEach(Array(model.cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        MonthCell(
                            log: model.log(for: day),
                            isSelected: day == model.selectedDay,
                            isEnabled: model.isSelectable(day)
                        ) {
                            withAnimation(.snappy(duration: 0.25)) { model.select(day) }
                        }
                    } else {
                        Color.clear.frame(height: 52)
                    }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

private struct MonthCell: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    var log: DayLog
    var isSelected: Bool
    var isEnabled: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Text(text.number(log.day.day))
                    .font(.label(16))
                    .foregroundStyle(isEnabled ? ink : Palette.gray)
                CompletionBar(log: log, track: ink, fill: isSelected ? Palette.charcoal : palette.accentInk)
                    .frame(width: 26, height: 8)
                    .opacity(isEnabled ? 1 : 0)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.lemon)
                    if !palette.isDark {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Palette.charcoal, lineWidth: 1)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(text.fullDate(log.day))
        .accessibilityValue(log.isEmpty ? "لا مهام" : "نسبة الإنجاز \(text.percent(log.percent))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var ink: Color { isSelected ? Palette.charcoal : palette.ink }
}

/// نسبة إنجاز اليوم ككبسولة صغيرة. اليوم الفارغ بلا كبسولة.
private struct CompletionBar: View {
    var log: DayLog
    var track: Color
    var fill: Color

    var body: some View {
        GeometryReader { proxy in
            if !log.isEmpty {
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(fill)
                        .frame(width: proxy.size.width * log.progress)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if !log.isAllDone {
                        Capsule().strokeBorder(track, lineWidth: 1)
                    }
                }
                .clipShape(Capsule())
            }
        }
    }
}
