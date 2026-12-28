import Foundation
import JieqiCore
import SwiftUI

#if canImport(AlarmKit)
import AlarmKit
#endif

/// 系统闹钟只在 iOS 26 且 SDK 带 AlarmKit 时可用。更早的系统走通知降级。
enum AlarmReminderSupport {
    static var isSupported: Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            return true
        }
        #endif
        return false
    }

    static var editorExplanation: String {
        if isSupported {
            return "到点后以系统闹钟响铃，静音或专注模式下也能提醒"
        }
        return "当前系统版本不支持系统闹钟，将改用高优先级时效性通知"
    }

    static var deniedFallbackHint: String {
        "系统没有打开闹钟权限。到点后会改用高优先级通知提醒。"
    }

    static func authorizationDenied() async -> Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            return AlarmManager.shared.authorizationState == .denied
        }
        #endif
        return false
    }

    static func requestAuthorization() async -> Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            let manager = AlarmManager.shared
            switch manager.authorizationState {
            case .authorized:
                return true
            case .denied:
                return false
            case .notDetermined:
                do {
                    return try await manager.requestAuthorization() == .authorized
                } catch {
                    return false
                }
            @unknown default:
                return false
            }
        }
        #endif
        return false
    }

    /// 一次性固定时刻闹钟。只用 Alert，不做稍后提醒，因此不需要 Live Activity 小组件。
    static func schedule(_ note: DayNote, at fire: Date) async -> Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            let title = LocalizedStringResource(stringLiteral: alarmTitle(for: note))
            let alert: AlarmPresentation.Alert
            if #available(iOS 26.1, *) {
                alert = AlarmPresentation.Alert(title: title)
            } else {
                alert = AlarmPresentation.Alert(
                    title: title,
                    stopButton: AlarmButton(
                        text: "停止",
                        textColor: .white,
                        systemImageName: "stop.circle"
                    )
                )
            }
            let attributes = AlarmAttributes<NoteAlarmMetadata>(
                presentation: AlarmPresentation(alert: alert),
                metadata: NoteAlarmMetadata(),
                tintColor: Theme.cinnabar
            )
            let configuration = AlarmManager.AlarmConfiguration.alarm(
                schedule: .fixed(fire),
                attributes: attributes,
                sound: .default
            )
            do {
                _ = try await AlarmManager.shared.schedule(id: note.id, configuration: configuration)
                return true
            } catch {
                return false
            }
        }
        #endif
        return false
    }

    static func cancel(id: UUID) {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            try? AlarmManager.shared.cancel(id: id)
            try? AlarmManager.shared.stop(id: id)
        }
        #endif
    }

    private static func alarmTitle(for note: DayNote) -> String {
        let trimmed = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "素历备注" }
        if trimmed.count <= 40 { return trimmed }
        return String(trimmed.prefix(40))
    }
}

#if canImport(AlarmKit)
@available(iOS 26.0, *)
private struct NoteAlarmMetadata: AlarmMetadata {}
#endif
