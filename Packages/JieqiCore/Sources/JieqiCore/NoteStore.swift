import Foundation

/// 用户写在某一天的备注。提醒时刻为空表示只留文字。
public struct DayNote: Equatable, Identifiable, Codable {
    public var id: UUID
    public var date: CivilDate
    public var text: String
    public var reminderAt: Date?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        date: CivilDate,
        text: String,
        reminderAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.text = text
        self.reminderAt = reminderAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var hasReminder: Bool { reminderAt != nil }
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
