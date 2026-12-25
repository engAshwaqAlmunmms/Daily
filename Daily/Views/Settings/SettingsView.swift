import SwiftUI
import UIKit
import WidgetKit

struct SettingsView: View {
    @Environment(\.palette) private var palette
    @Environment(\.arabicText) private var text
    @Environment(\.openURL) private var openURL
    @Environment(AppPreferences.self) private var preferences
    @Environment(TaskStore.self) private var store
    @State private var isPermissionDenied = false

    var reminders: ReminderService

    var body: some View {
        @Bindable var preferences = preferences
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(title: "الإعدادات") { EmptyView() }

                section("الاسم") {
                    TextField(
                        "",
                        text: $preferences.userName,
                        prompt: Text("يظهر في التحية (اختياري)").foregroundStyle(palette.mutedInk)
                    )
                    .font(.body(17))
                    .submitLabel(.done)
                    .frame(minHeight: 44)
                    .accessibilityLabel("الاسم في التحية")
                }

                section("المظهر") {
                    ChoiceRow(
                        options: Appearance.allCases.map { (value: $0, title: $0.title) },
                        selection: $preferences.appearance
                    )
                }

                section("الأرقام") {
                    ChoiceRow(
                        options: DigitStyle.allCases.map { (value: $0, title: $0.title) },
                        selection: $preferences.digits
                    )
                }

                section("التذكيرات") {
                    Toggle(isOn: remindersBinding) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("تذكير بالمهام التي لها وقت").font(.body(17))
                            if isPermissionDenied {
                                Text("الإشعارات متوقفة من إعدادات الجهاز")
                                    .font(.body(14))
                                    .foregroundStyle(palette.mutedInk)
                            }
                        }
                    }
                    .toggleStyle(LemonToggleStyle())
                    if isPermissionDenied {
                        Button("فتح إعدادات الجهاز") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                        }
                        .font(.strong(15))
                        .foregroundStyle(palette.accentInk)
                        .frame(minHeight: 44)
                    }
                    if preferences.remindersEnabled {
                        ChoiceRow(
                            options: [
                                (value: 0, title: "في الموعد"),
                                (value: 10, title: "قبل \(text.number(10)) د"),
                                (value: 30, title: "قبل \(text.number(30)) د")
                            ],
                            selection: $preferences.reminderLead
                        )
                    }
                }

                section("الأدوات المصغرة") {
                    Text("الشاشة الرئيسية: ضغطة مطولة على مساحة فارغة، ثم «تعديل»، ثم «إضافة أداة»، ثم Daily.")
                    Text("شاشة القفل: ضغطة مطولة عليها، ثم «تخصيص»، ثم المساحة أسفل الساعة.")
                }
                .font(.body(15))
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(palette.ink)
        .onChange(of: preferences.digits) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: preferences.reminderLead) { store.refresh() }
        .onChange(of: preferences.remindersEnabled) { store.refresh() }
    }

    private var remindersBinding: Binding<Bool> {
        Binding(
            get: { preferences.remindersEnabled },
            set: { isOn in
                guard isOn else {
                    preferences.remindersEnabled = false
                    return
                }
                Task {
                    let isAllowed = await reminders.requestPermission()
                    withAnimation(.snappy) {
                        preferences.remindersEnabled = isAllowed
                        isPermissionDenied = !isAllowed
                    }
                }
            }
        )
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.label(14))
                .foregroundStyle(palette.mutedInk)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Palette.gray.opacity(0.45), lineWidth: 1)
        )
    }
}
