import Foundation

/// 提醒到点后的送达方式。新建提醒默认走系统闹钟。
public enum ReminderStyle: String, Equatable, Codable, CaseIterable, Identifiable {
    case alarm
    case notification

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .alarm: return "闹钟提醒"
        case .notification: return "普通通知"
        }
    }
}

/// 用户写在某一天的备注。提醒时刻为空表示只留文字。
public struct DayNote: Equatable, Identifiable, Codable {
    public var id: UUID
    public var date: CivilDate
    public var text: String
    public var reminderAt: Date?
    public var reminderStyle: ReminderStyle
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        date: CivilDate,
        text: String,
        reminderAt: Date? = nil,
        reminderStyle: ReminderStyle = .alarm,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.text = text
        self.reminderAt = reminderAt
        self.reminderStyle = reminderStyle
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var hasReminder: Bool { reminderAt != nil }

    private enum CodingKeys: String, CodingKey {
        case id, date, text, reminderAt, reminderStyle, createdAt, updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(CivilDate.self, forKey: .date)
        text = try container.decode(String.self, forKey: .text)
        reminderAt = try container.decodeIfPresent(Date.self, forKey: .reminderAt)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        if let stored = try container.decodeIfPresent(ReminderStyle.self, forKey: .reminderStyle) {
            reminderStyle = stored
        } else if reminderAt != nil {
            // 旧版备注只有本地通知，缺字段时保持原来的送达方式。
            reminderStyle = .notification
        } else {
            reminderStyle = .alarm
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(date, forKey: .date)
        try container.encode(text, forKey: .text)
        try container.encodeIfPresent(reminderAt, forKey: .reminderAt)
        try container.encode(reminderStyle, forKey: .reminderStyle)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}

/// 本地 JSON 备注库。测试可传入临时文件。
public final class NoteStore {
    public static let fileName = "notes.json"

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var notes: [DayNote]

    public init(fileURL: URL) {
        self.fileURL = fileURL
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
        self.notes = Self.load(from: fileURL, decoder: decoder)
    }

    public static func defaultFileURL(fileManager: FileManager = .default) -> URL {
        let root = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let folder = root.appendingPathComponent("Suishi", isDirectory: true)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(fileName)
    }

    public func allNotes() -> [DayNote] {
        notes.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.createdAt < rhs.createdAt
        }
    }

    public func notes(on date: CivilDate) -> [DayNote] {
        notes.filter { $0.date == date }.sorted { $0.createdAt < $1.createdAt }
    }

    public func datesWithNotes() -> Set<CivilDate> {
        Set(notes.map(\.date))
    }

    public func note(id: UUID) -> DayNote? {
        notes.first { $0.id == id }
    }

    @discardableResult
    public func upsert(_ note: DayNote) -> DayNote {
        var stored = note
        stored.text = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
        stored.updatedAt = Date()
        if let index = notes.firstIndex(where: { $0.id == stored.id }) {
            stored.createdAt = notes[index].createdAt
            notes[index] = stored
        } else {
            notes.append(stored)
        }
        persist()
        return stored
    }

    public func delete(id: UUID) {
        notes.removeAll { $0.id == id }
        persist()
    }

    public func deleteAll(on date: CivilDate) {
        notes.removeAll { $0.date == date }
        persist()
    }

    public func reload() {
        notes = Self.load(from: fileURL, decoder: decoder)
    }

    private func persist() {
        let payload = NoteArchive(notes: notes)
        do {
            let data = try encoder.encode(payload)
            let folder = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // 本地写入失败时保留内存中的备注，避免把用户刚写下的字丢掉。
        }
    }

    private static func load(from url: URL, decoder: JSONDecoder) -> [DayNote] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        if let archive = try? decoder.decode(NoteArchive.self, from: data) {
            return archive.notes
        }
        return (try? decoder.decode([DayNote].self, from: data)) ?? []
    }
}

private struct NoteArchive: Codable {
    var notes: [DayNote]
}
