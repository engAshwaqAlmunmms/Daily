import SwiftUI
import WidgetKit

struct HomeView: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    @Environment(\.openTask) private var openTask
    @Environment(AppPreferences.self) private var preferences
    var model: HomeViewModel

    var body: some View {
        let log = model.log
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                TimelineView(.everyMinute) { context in
                    ScreenHeader(title: model.greeting(at: context.date), subtitle: text.fullDate(model.today)) {
                        EmptyView()
                    }
                }
                .padding(.bottom, 8)

                if log.isEmpty {
                    EmptyDayView(copy: .make(for: model.today, today: model.today), style: .hero) {
                        openTask(.new(model.today))
                    }
                } else {
                    SummaryCard(log: log)
                    listHeader(log)
                    TaskListSection(
                        entries: log.entries,
                        day: model.today,
                        mover: model.isManualOrder ? model : nil
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private func listHeader(_ log: DayLog) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(log.isAllDone ? "كل المهام مكتملة" : text.remaining(log.remaining.count))
                    .font(.heading(21, relativeTo: .title2))
                    .foregroundStyle(palette.ink)
                    .contentTransition(.numericText())
                    .accessibilityAddTraits(.isHeader)
                Text(log.isAllDone ? "بقية اليوم لك" : "لإنجازها اليوم")
                    .font(.body(15))
                    .foregroundStyle(palette.mutedInk)
            }
            Spacer(minLength: 8)
            Menu {
                Picker("الترتيب", selection: ordering) {
                    ForEach(TaskOrdering.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(palette.ink)
                    .frame(width: 44, height: 44)
                    .overlay(Circle().strokeBorder(palette.ink.opacity(0.35), lineWidth: 1))
            }
            .accessibilityLabel("ترتيب المهام")
        }
        .padding(.top, 20)
        .padding(.bottom, 6)
        .padding(.horizontal, 4)
    }

    private var ordering: Binding<TaskOrdering> {
        Binding(
            get: { preferences.ordering },
            set: { value in
                withAnimation(.snappy) { preferences.ordering = value }
                WidgetCenter.shared.reloadAllTimelines()
            }
        )
    }
}

/// بطاقة إنجاز اليوم: كبسولة لكل مهمة.
struct SummaryCard: View {
    @Environment(\.arabicText) private var text
    var log: DayLog

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(log.isAllDone ? "يوم مكتمل" : "إنجاز اليوم")
                        .font(.heading(19))
                    Text("\(text.number(log.completed.count)) من \(text.number(log.total))")
                        .font(.body(16))
                        .contentTransition(.numericText())
                }
                Spacer(minLength: 8)
                if log.isAllDone {
                    SoftballMark(size: 64, fill: Palette.white, seam: Palette.charcoal)
                        .overlay(Circle().strokeBorder(Palette.charcoal, lineWidth: 2))
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Text(text.percent(log.percent))
                        .font(.display(46, relativeTo: .largeTitle))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                }
            }
            PillGrid(
                pills: log.pills(limit: 28),
                columns: log.total <= 4 ? log.total : (log.total <= 10 ? 5 : 7),
                color: Palette.charcoal,
                pillHeight: log.total <= 10 ? 22 : 16,
                spacing: 6
            )
        }
        .foregroundStyle(Palette.charcoal)
        .padding(22)
        .background(Palette.lemon, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("إنجاز اليوم")
        .accessibilityValue("\(text.percent(log.percent))، \(text.completed(log.completed.count))، \(text.remaining(log.remaining.count))")
    }
}
