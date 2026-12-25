import Foundation

/// منطق تجديد اليوم. دوال نقية بلا تخزين ولا ساعة داخلية، فيمكن اختبارها وتشغيلها
/// من التطبيق أو من الـ Widget بالنتيجة نفسها.
///
/// لا يعتمد على العمل عند منتصف الليل: يُستدعى متى ما قُرئت البيانات، والنتيجة واحدة
/// سواء مرّ يوم أو شهر، وسواء استُدعي مرة أو مئة مرة.
enum DayRolloverEngine {
    struct Outcome: Equatable {
        /// المهام التي تغيّرت فقط، وهي وحدها التي تحتاج حفظاً.
        var changed: [DailyTask] = []
    }

    static func roll(_ tasks: [DailyTask], today: DayKey, now: Date) -> Outcome {
        var outcome = Outcome()
        for task in tasks {
            let updated = roll(task, today: today, now: now)
            if updated != task {
                outcome.changed.append(updated)
            }
        }
        return outcome
    }

    static func roll(_ task: DailyTask, today: DayKey, now: Date) -> DailyTask {
        guard !task.isCompleted, !task.isArchived else { return task }
        var task = undoFutureCarryOvers(task, today: today)

        guard task.scheduledDay < today else { return task }
        let from = task.scheduledDay
        // المهمة تغادر اليوم الواحد مرة واحدة فقط.
        task.carryOvers.removeAll { $0.from == from }
        task.carryOvers.append(CarryOver(from: from, to: today, carriedAt: now))
        task.scheduledDay = today
        task.lastCarriedOverAt = now
        return task
    }

    /// إذا رجع التاريخ إلى الوراء (سفر غرباً بعد منتصف الليل أو تصحيح ساعة الجهاز)
    /// فالترحيل الذي حصل إلى يوم لم يأتِ بعد يُلغى أو يُقصّر إلى اليوم الحالي.
    private static func undoFutureCarryOvers(_ task: DailyTask, today: DayKey) -> DailyTask {
        var task = task
        while let last = task.carryOvers.max(by: { $0.to < $1.to }),
              last.to > today,
              last.to == task.scheduledDay {
            task.carryOvers.removeAll { $0 == last }
            if last.from < today {
                task.carryOvers.append(CarryOver(from: last.from, to: today, carriedAt: last.carriedAt))
                task.scheduledDay = today
            } else {
                task.scheduledDay = last.from
            }
            task.lastCarriedOverAt = task.carryOvers.map(\.carriedAt).max()
        }
        return task
    }
}
