import Foundation
import JieqiCore
import UserNotifications

/// 界面用的备注库。读写走本地 JSON，提醒走系统通知。
@MainActor
final class NoteLibrary: ObservableObject {
    @Published private(set) var revision = 0
    @Published var permissionHint: String?

    private let store: NoteStore
    private let reminders = ReminderScheduler()

    init(store: NoteStore = NoteStore(fileURL: NoteStore.defaultFileURL())) {
        self.store = store
    }

    func notes(on date: CivilDate) -> [DayNote] {
        store.notes(on: date)
    }

    func hasNotes(on date: CivilDate) -> Bool {
        !store.notes(on: date).isEmpty
    }

    func hasReminder(on date: CivilDate) -> Bool {
        store.notes(on: date).contains(where: \.hasReminder)
    }

    func datesWithNotes() -> Set<CivilDate> {
        store.datesWithNotes()
    }

    /// 保存备注。若打开了提醒且系统尚未询问，这时才请求通知权限。
    /// 权限被拒绝时仍保存文字，并给出提示。
    @discardableResult
    func save(_ note: DayNote, wantsReminder: Bool) async -> DayNote {
        var stored = note
        if wantsReminder, stored.reminderAt != nil {
            let allowed = await reminders.ensureAuthorization()
            if !allowed {
                stored.reminderAt = nil
                permissionHint = "系统没有打开通知。备注已经保存，只是到时不会提醒。"
            } else {
                permissionHint = nil
            }
        } else {
            stored.reminderAt = nil
        }
        let saved = store.upsert(stored)
        await reminders.sync(saved)
        revision += 1
        return saved
    }

    func delete(_ note: DayNote) async {
        store.delete(id: note.id)
        await reminders.cancel(id: note.id)
        revision += 1
    }
}

/// 本地通知。标识用备注 id，改时间和删除都能对上。
final class ReminderScheduler {
    private let center = UNUserNotificationCenter.current()

    func ensureAuthorization() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    func sync(_ note: DayNote) async {
        await cancel(id: note.id)
        guard let fire = note.reminderAt, fire > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "素历"
        content.body = note.text
        content.sound = .default
        let parts = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fire
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        let request = UNNotificationRequest(
            identifier: identifier(note.id),
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancel(id: UUID) async {
        center.removePendingNotificationRequests(withIdentifiers: [identifier(id)])
        center.removeDeliveredNotifications(withIdentifiers: [identifier(id)])
    }

    private func identifier(_ id: UUID) -> String {
        "suishi.note.\(id.uuidString)"
    }
}
