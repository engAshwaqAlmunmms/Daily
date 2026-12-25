import SwiftData
import SwiftUI
import UIKit

@main
struct DailyApp: App {
    @State private var launch = AppLaunch()

    var body: some Scene {
        WindowGroup {
            Group {
                switch launch.state {
                case .ready(let store, let preferences, let reminders):
                    RootView(store: store, preferences: preferences, reminders: reminders)
                case .failed:
                    StorageErrorView { launch.retry() }
                }
            }
            .arabicEnvironment(launch.text)
        }
    }
}

/// يجهّز البيانات عند الإقلاع. إذا تعذّر فتح قاعدة البيانات تظهر رسالة واضحة،
/// ولا تُستبدل أبداً بقاعدة فارغة تُوهم المستخدم بأن مهامه ضاعت.
@MainActor
@Observable
final class AppLaunch {
    enum State {
        case ready(TaskStore, AppPreferences, ReminderService)
        case failed
    }

    private(set) var state: State = .failed

    var text: ArabicText {
        if case .ready(_, let preferences, _) = state { return preferences.text }
        return .current
    }

    init() {
        load { try SharedStore.container.get() }
    }

    func retry() {
        load { try SharedStore.makeContainer() }
    }

    private func load(_ container: () throws -> ModelContainer) {
        #if DEBUG
        if let demo = DemoData.launchState() {
            state = demo
            return
        }
        #endif
        guard let container = try? container() else {
            state = .failed
            return
        }
        let reminders = ReminderService()
        let store = TaskStore(repository: TaskRepository(container: container), reminders: reminders)
        state = .ready(store, AppPreferences(), reminders)
    }
}

struct StorageErrorView: View {
    @Environment(\.palette) private var palette
    var retry: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            SoftballMark(size: 72, fill: palette.accentInk, seam: palette.background)
            Text("تعذّر فتح مهامك")
                .font(.display(22))
            Text("البيانات محفوظة على الجهاز. قد يكون السبب امتلاء مساحة التخزين.")
                .font(.body(15))
                .multilineTextAlignment(.center)
            PrimaryButton(title: "إعادة المحاولة", action: retry)
                .padding(.top, 8)
        }
        .foregroundStyle(palette.ink)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background.ignoresSafeArea())
    }
}
