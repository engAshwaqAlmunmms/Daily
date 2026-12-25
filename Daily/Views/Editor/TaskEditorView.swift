import SwiftUI

struct TaskEditorView: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    @Environment(\.dismiss) private var dismiss
    @State private var model: TaskEditorViewModel
    @FocusState private var isTitleFocused: Bool

    init(model: TaskEditorViewModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    titleFields
                    if model.canChangeDay { dayField }
                    timeField
                    priorityField
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) { saveButton }
        .background(palette.background.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .tint(palette.accentInk)
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(36)
        .onAppear { isTitleFocused = !model.isEditing }
    }

    private var header: some View {
        HStack {
            Text(model.isEditing ? "تعديل المهمة" : "مهمة جديدة")
                .font(.display(22))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            CircleButton(icon: "xmark", label: "إلغاء") { dismiss() }
                .accessibilityIdentifier("cancel")
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }

    private var titleFields: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("", text: $model.draft.title, prompt: placeholder("ما المهمة؟"), axis: .vertical)
                .font(.heading(19))
                .lineLimit(1...3)
                .focused($isTitleFocused)
                .submitLabel(.done)
                .onChange(of: model.draft.title) { _, value in
                    // زر «تم» في حقل متعدد الأسطر يضيف سطراً، فنعامله كحفظ سريع.
                    guard value.contains("\n") else { return }
                    model.draft.title = value.replacingOccurrences(of: "\n", with: "")
                    save()
                }
                .padding(18)
                .accessibilityLabel("عنوان المهمة")
                .accessibilityIdentifier("title")
            Rectangle().fill(palette.cardInk.opacity(0.15)).frame(height: 1)
            TextField("", text: $model.draft.details, prompt: placeholder("تفاصيل (اختياري)"), axis: .vertical)
                .font(.body(16))
                .lineLimit(2...6)
                .padding(18)
                .accessibilityLabel("وصف المهمة، اختياري")
        }
        .foregroundStyle(palette.cardInk)
        .tint(palette.cardInk)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func placeholder(_ value: String) -> Text {
        Text(value).foregroundStyle(Palette.gray)
    }

    private var dayField: some View {
        field("اليوم") {
            ChoiceRow(
                options: [
                    (value: model.today, title: "اليوم"),
                    (value: model.today.adding(days: 1), title: "غداً")
                ],
                selection: $model.draft.day
            )
            pickerRow(text.fullDate(model.draft.day)) {
                DatePicker(
                    "تاريخ المهمة",
                    selection: $model.date,
                    in: model.today.startDate()...,
                    displayedComponents: .date
                )
            }
        }
    }

    private var timeField: some View {
        field("الوقت") {
            Toggle(isOn: $model.hasTime.animation(.snappy)) {
                Text("تحديد وقت").font(.body(16))
            }
            .toggleStyle(LemonToggleStyle())
            if model.hasTime {
                pickerRow(text.time(minutes: model.draft.minutes ?? 0)) {
                    DatePicker("وقت المهمة", selection: $model.time, displayedComponents: .hourAndMinute)
                }
            }
        }
    }

    private var priorityField: some View {
        field("الأولوية") {
            ChoiceRow(
                options: TaskPriority.allCases.map { (value: $0, title: $0.title) },
                selection: $model.draft.priority
            )
        }
    }

    private func field<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.label(15))
                .foregroundStyle(palette.mutedInk)
            content()
        }
    }

    private func pickerRow<Picker: View>(_ value: String, @ViewBuilder picker: () -> Picker) -> some View {
        HStack {
            Text(value).font(.body(16))
            Spacer()
            picker()
                .labelsHidden()
                .datePickerStyle(.compact)
        }
        .frame(minHeight: 44)
    }

    private var saveButton: some View {
        PrimaryButton(title: "حفظ", action: save)
            .opacity(model.canSave ? 1 : 0.4)
            .disabled(!model.canSave)
            .accessibilityIdentifier("save")
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(palette.background)
    }

    private func save() {
        guard model.canSave else { return }
        let saved = withAnimation(.snappy) { model.save() }
        if saved { dismiss() }
    }
}
