import XCTest
import JieqiCore

final class NoteStoreTests: XCTestCase {
    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("suishi-notes-\(UUID().uuidString).json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL)
        super.tearDown()
    }

    func testEmptyStoreStartsWithNoNotes() {
        let store = NoteStore(fileURL: fileURL)
        XCTAssertTrue(store.allNotes().isEmpty)
        XCTAssertTrue(store.notes(on: CivilDate(year: 2026, month: 6, day: 21)).isEmpty)
        XCTAssertTrue(store.datesWithNotes().isEmpty)
    }

    func testUpsertPersistsAndReloadsFromDisk() {
        let store = NoteStore(fileURL: fileURL)
        let date = CivilDate(year: 2026, month: 6, day: 21)
        let reminder = Date(timeIntervalSince1970: 1_782_000_000)
        let saved = store.upsert(
            DayNote(date: date, text: "  夏至后去看荷花  ", reminderAt: reminder)
        )
        XCTAssertEqual(saved.text, "夏至后去看荷花")
        XCTAssertEqual(store.notes(on: date).count, 1)
        XCTAssertEqual(store.datesWithNotes(), [date])

        let reloaded = NoteStore(fileURL: fileURL)
        let notes = reloaded.notes(on: date)
        XCTAssertEqual(notes.count, 1)
        XCTAssertEqual(notes[0].id, saved.id)
        XCTAssertEqual(notes[0].text, "夏至后去看荷花")
        XCTAssertEqual(notes[0].reminderAt?.timeIntervalSince1970 ?? 0, reminder.timeIntervalSince1970, accuracy: 1)
        XCTAssertTrue(notes[0].hasReminder)
        XCTAssertEqual(notes[0].reminderStyle, .alarm)
    }

    func testNewReminderDefaultsToAlarmAndPersistsTheChosenStyle() {
        let store = NoteStore(fileURL: fileURL)
        let date = CivilDate(year: 2026, month: 6, day: 21)
        let reminder = Date(timeIntervalSince1970: 1_782_000_000)
        let created = store.upsert(DayNote(date: date, text: "夏至", reminderAt: reminder))
        XCTAssertEqual(created.reminderStyle, .alarm)

        var edited = created
        edited.reminderStyle = .notification
        store.upsert(edited)

        let reloaded = NoteStore(fileURL: fileURL)
        XCTAssertEqual(reloaded.note(id: created.id)?.reminderStyle, .notification)
        XCTAssertEqual(ReminderStyle.alarm.title, "闹钟提醒")
        XCTAssertEqual(ReminderStyle.notification.title, "普通通知")
    }

    func testLegacyJSONWithoutReminderStyleKeepsNotificationReminders() throws {
        let reminder = Date(timeIntervalSince1970: 1_782_000_000)
        let created = Date(timeIntervalSince1970: 1_780_000_000)
        let formatter = ISO8601DateFormatter()
        let payload = """
        {
          "notes": [
            {
              "id": "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE",
              "date": { "year": 2026, "month": 6, "day": 21 },
              "text": "旧版备注",
              "reminderAt": "\(formatter.string(from: reminder))",
              "createdAt": "\(formatter.string(from: created))",
              "updatedAt": "\(formatter.string(from: created))"
            },
            {
              "id": "FFFFFFFF-BBBB-CCCC-DDDD-EEEEEEEEEEEE",
              "date": { "year": 2026, "month": 6, "day": 22 },
              "text": "只留文字",
              "createdAt": "\(formatter.string(from: created))",
              "updatedAt": "\(formatter.string(from: created))"
            }
          ]
        }
        """
        try payload.data(using: .utf8)?.write(to: fileURL)
        let store = NoteStore(fileURL: fileURL)
        let reminded = store.notes(on: CivilDate(year: 2026, month: 6, day: 21))
        XCTAssertEqual(reminded.count, 1)
        XCTAssertEqual(reminded[0].text, "旧版备注")
        XCTAssertEqual(reminded[0].reminderStyle, .notification)
        XCTAssertTrue(reminded[0].hasReminder)

        let plain = store.notes(on: CivilDate(year: 2026, month: 6, day: 22))
        XCTAssertEqual(plain.count, 1)
        XCTAssertEqual(plain[0].reminderStyle, .alarm)
        XCTAssertFalse(plain[0].hasReminder)
    }

    func testADayCanKeepSeveralNotesAndDeleteOne() {
        let store = NoteStore(fileURL: fileURL)
        let date = CivilDate(year: 2026, month: 2, day: 17)
        let first = store.upsert(DayNote(date: date, text: "年夜饭"))
        let second = store.upsert(DayNote(date: date, text: "给外婆打电话"))
        XCTAssertEqual(store.notes(on: date).map(\.text), ["年夜饭", "给外婆打电话"])

        store.delete(id: first.id)
        XCTAssertEqual(store.notes(on: date).map(\.id), [second.id])

        let reloaded = NoteStore(fileURL: fileURL)
        XCTAssertEqual(reloaded.notes(on: date).map(\.text), ["给外婆打电话"])
        XCTAssertNil(reloaded.note(id: first.id))
    }

    func testUpdatingANoteKeepsTheOriginalIdentityAndCreationTime() {
        let store = NoteStore(fileURL: fileURL)
        let date = CivilDate(year: 2027, month: 1, day: 1)
        let created = store.upsert(DayNote(date: date, text: "元旦"))
        var edited = created
        edited.text = "元旦出门"
        edited.reminderAt = Date(timeIntervalSince1970: 1_798_732_800)
        let updated = store.upsert(edited)
        XCTAssertEqual(updated.id, created.id)
        XCTAssertEqual(updated.createdAt, created.createdAt)
        XCTAssertEqual(store.notes(on: date).count, 1)
        XCTAssertEqual(store.note(id: created.id)?.text, "元旦出门")
        XCTAssertTrue(store.note(id: created.id)?.hasReminder ?? false)
    }

    func testDeleteAllOnADateLeavesOtherDaysAlone() {
        let store = NoteStore(fileURL: fileURL)
        let first = CivilDate(year: 2026, month: 10, day: 1)
        let second = CivilDate(year: 2026, month: 10, day: 2)
        store.upsert(DayNote(date: first, text: "国庆"))
        store.upsert(DayNote(date: second, text: "仍在假期"))
        store.deleteAll(on: first)
        XCTAssertTrue(store.notes(on: first).isEmpty)
        XCTAssertEqual(store.notes(on: second).map(\.text), ["仍在假期"])
    }
}
