import SwiftUI

/// تفاصيل المهمة ورحلتها بين الأيام.
struct TaskDetailView: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openTask) private var openTask
    @Environment(TaskStore.self) private var store
    var taskID: UUID

    var body: some View {
        Group {
            if let task = store.task(taskID) {
                content(task)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .foregroundStyle(palette.ink)
        .background(palette.background.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(36)
    }

    private func content(_ task: DailyTask) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                CircleButton(icon: "xmark", label: "إغلاق") { dismiss() }
                Spacer()
                if !task.isArchived {
                    CircleButton(icon: "trash", label: "حذف المهمة") {
                        dismiss()
                        withAnimation(.snappy) { store.delete(task.id) }
                    }
                    CircleButton(icon: "pencil", label: "تعديل المهمة") { openTask(.edit(task.id)) }
                }
            }
            .padding(20)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.title)
                            .font(.display(24))
                            .accessibilityAddTraits(.isHeader)
                        Text(summary(task))
                            .font(.body(16))
                            .foregroundStyle(palette.mutedInk)
                        if !task.details.isEmpty {
                            Text(task.details)
                                .font(.body(17))
                                .padding(.top, 6)
                        }
                    }
                    JourneyView(steps: steps(task))
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }

            if !task.isArchived {
                PrimaryButton(title: task.isCompleted ? "إلغاء الإكمال" : "إكمال المهمة") {
                    withAnimation(.snappy) { store.setCompleted(task.id, !task.isCompleted) }
                    if !task.isCompleted { dismiss() }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
    }

    private func summary(_ task: DailyTask) -> String {
        let day = task.completedDay ?? task.scheduledDay
        var parts = [text.relativeDate(day, today: store.today)]
        if let minutes = task.scheduledMinutes { parts.append(text.time(minutes: minutes)) }
        if task.priority == .high { parts.append("أولوية عالية") }
        return parts.joined(separator: " · ")
    }

    private func steps(_ task: DailyTask) -> [JourneyView.Step] {
        var steps = [
            JourneyView.Step(title: "خُطّط لها", detail: text.fullDate(task.originalDay), state: .open)
        ]
        for carryOver in task.carryOvers {
            let span = carryOver.from.days(until: carryOver.to)
            let suffix = span > 1 ? " (بعد \(text.days(span)))" : ""
            steps.append(JourneyView.Step(
                title: "رُحّلت من \(text.weekday(carryOver.from)) إلى \(text.weekday(carryOver.to))",
                detail: text.shortDate(carryOver.to) + suffix,
                state: .carried
            ))
        }
        if let completedDay = task.completedDay {
            let time = task.completedAt.map { "، \(text.time($0))" } ?? ""
            steps.append(JourneyView.Step(title: "أُنجزت", detail: text.fullDate(completedDay) + time, state: .done))
        }
        return steps
    }
}

private struct JourneyView: View {
    struct Step: Hashable {
        var title: String
        var detail: String
        var state: PillState
    }

    @Environment(\.palette) private var palette
    var steps: [Step]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 4) {
                        TaskPill(state: step.state, color: palette.accentInk)
                            .frame(width: 28, height: 14)
                        if index < steps.count - 1 {
                            Rectangle().fill(Palette.gray).frame(width: 1)
                                .frame(maxHeight: .infinity)
                        }
                    }
                    .padding(.top, 5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title).font(.strong(16))
                        Text(step.detail)
                            .font(.body(14))
                            .foregroundStyle(palette.mutedInk)
                    }
                    .padding(.bottom, 16)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
