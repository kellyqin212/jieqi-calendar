import Foundation
import JieqiCore
import UserNotifications

/// 界面用的备注库。读写走本地 JSON，提醒走系统闹钟或本地通知。
@MainActor
final class NoteLibrary: ObservableObject {
    @Published private(set) var revision = 0
    @Published var permissionHint: String?
    @Published var alarmDenied = false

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

    func refreshAlarmAuthorization() async {
        alarmDenied = await AlarmReminderSupport.authorizationDenied()
    }

    /// 保存备注。若打开了提醒且系统尚未询问，这时才请求闹钟或通知权限。
    /// 闹钟被拒绝时改用时效性通知；通知也被拒绝时仍保存文字，并给出提示。
    @discardableResult
    func save(_ note: DayNote, wantsReminder: Bool) async -> DayNote {
        var stored = note
        var delivery = ReminderDelivery.none
        if wantsReminder, stored.reminderAt != nil {
            switch stored.reminderStyle {
            case .notification:
                if await reminders.ensureNotificationAuthorization() {
                    delivery = .notification(timeSensitive: false)
                    permissionHint = nil
                } else {
                    stored.reminderAt = nil
                    permissionHint = "系统没有打开通知。备注已经保存，只是到时不会提醒。"
                }
            case .alarm:
                if AlarmReminderSupport.isSupported, await AlarmReminderSupport.requestAuthorization() {
                    delivery = .alarm
                    alarmDenied = false
                    permissionHint = nil
                } else if await reminders.ensureNotificationAuthorization() {
                    delivery = .notification(timeSensitive: true)
                    if AlarmReminderSupport.isSupported {
                        alarmDenied = true
                        permissionHint = AlarmReminderSupport.deniedFallbackHint
                    } else {
                        permissionHint = nil
                    }
                } else {
                    stored.reminderAt = nil
                    permissionHint = "系统没有打开通知。备注已经保存，只是到时不会提醒。"
                }
            }
        } else {
            stored.reminderAt = nil
        }
        let saved = store.upsert(stored)
        let scheduled = await reminders.sync(saved, delivery: delivery)
        if saved.hasReminder, saved.reminderStyle == .alarm, delivery == .alarm, !scheduled {
            if await reminders.ensureNotificationAuthorization() {
                _ = await reminders.sync(saved, delivery: .notification(timeSensitive: true))
                permissionHint = "系统闹钟没有排上。到点后会改用高优先级通知提醒。"
            } else {
                var fallback = saved
                fallback.reminderAt = nil
                let cleared = store.upsert(fallback)
                await reminders.cancel(id: cleared.id)
                permissionHint = "系统没有打开通知。备注已经保存，只是到时不会提醒。"
                revision += 1
                return cleared
            }
        }
        revision += 1
        return store.note(id: saved.id) ?? saved
    }

    func delete(_ note: DayNote) async {
        store.delete(id: note.id)
        await reminders.cancel(id: note.id)
        revision += 1
    }
}

enum ReminderDelivery: Equatable {
    case none
    case alarm
    case notification(timeSensitive: Bool)
}

/// 本地通知和系统闹钟。标识用备注 id，改时间、改方式和删除都能对上。
final class ReminderScheduler {
    private let center = UNUserNotificationCenter.current()

    func ensureNotificationAuthorization() async -> Bool {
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

    @discardableResult
    func sync(_ note: DayNote, delivery: ReminderDelivery) async -> Bool {
        await cancel(id: note.id)
        guard let fire = note.reminderAt, fire > Date() else { return true }
        switch delivery {
        case .none:
            return true
        case .alarm:
            return await AlarmReminderSupport.schedule(note, at: fire)
        case .notification(let timeSensitive):
            return await scheduleNotification(note, fire: fire, timeSensitive: timeSensitive)
        }
    }

    func cancel(id: UUID) async {
        AlarmReminderSupport.cancel(id: id)
        let identifier = identifier(id)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    private func scheduleNotification(_ note: DayNote, fire: Date, timeSensitive: Bool) async -> Bool {
        let content = UNMutableNotificationContent()
        content.title = "素历"
        content.body = note.text
        content.sound = .default
        if timeSensitive {
            content.interruptionLevel = .timeSensitive
        }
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
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    private func identifier(_ id: UUID) -> String {
        "suishi.note.\(id.uuidString)"
    }
}
