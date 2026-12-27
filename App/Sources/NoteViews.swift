import SwiftUI
import JieqiCore

/// 某一天的备注列表。今日页、日详情和月历选中态共用。
struct DayNotesPanel: View {
    let date: CivilDate
    var compact: Bool = false

    @EnvironmentObject private var notes: NoteLibrary
    @Environment(\.colorScheme) private var scheme
    @State private var editor: NoteEditorItem?

    private var items: [DayNote] {
        _ = notes.revision
        return notes.notes(on: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 8) {
            HStack {
                Text("备注")
                    .font(.custom(Theme.serif, size: compact ? 16 : 18))
                Spacer(minLength: 8)
                Button("写下") {
                    editor = NoteEditorItem(date: date, existing: nil)
                }
                .font(.system(size: 14))
                .foregroundStyle(Theme.cinnabar(scheme))
                .accessibilityIdentifier("note-add")
            }
            if items.isEmpty {
                Text("这一天还没有备注。")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondary(scheme))
                    .accessibilityIdentifier("note-empty")
            } else if compact, let first = items.first {
                Button {
                    editor = NoteEditorItem(date: date, existing: first)
                } label: {
                    noteRow(first)
                }
                .buttonStyle(.plain)
                if items.count > 1 {
                    Text("还有 \(items.count - 1) 条")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary(scheme))
                }
            } else {
                ForEach(items) { note in
                    Button {
                        editor = NoteEditorItem(date: date, existing: note)
                    } label: {
                        noteRow(note)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("note-row-\(note.id.uuidString)")
                }
            }
        }
        .padding(compact ? 10 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .sheet(item: $editor) { item in
            NoteEditorSheet(item: item)
                .environmentObject(notes)
        }
        .alert(
            "通知未开启",
            isPresented: Binding(
                get: { notes.permissionHint != nil },
                set: { if !$0 { notes.permissionHint = nil } }
            )
        ) {
            Button("知道了", role: .cancel) { notes.permissionHint = nil }
        } message: {
            Text(notes.permissionHint ?? "")
        }
    }

    private func noteRow(_ note: DayNote) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(note.text)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.ink(scheme))
                    .multilineTextAlignment(.leading)
                    .lineLimit(compact ? 2 : 4)
                if let reminder = note.reminderAt {
                    Text(reminderLabel(reminder))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary(scheme))
                }
            }
            Spacer(minLength: 0)
            if note.hasReminder {
                Image(systemName: "bell")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.cinnabar(scheme))
                    .accessibilityLabel("有提醒")
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func reminderLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 HH:mm 提醒"
        return formatter.string(from: date)
    }
}

struct NoteEditorItem: Identifiable {
    var id: String { existing?.id.uuidString ?? "new-\(date)" }
    let date: CivilDate
    let existing: DayNote?
}

struct NoteEditorSheet: View {
    let item: NoteEditorItem

    @EnvironmentObject private var notes: NoteLibrary
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var text: String
    @State private var wantsReminder: Bool
    @State private var reminderAt: Date
    @State private var saving = false

    init(item: NoteEditorItem) {
        self.item = item
        let existing = item.existing
        _text = State(initialValue: existing?.text ?? "")
        _wantsReminder = State(initialValue: existing?.hasReminder ?? false)
        let fallback = Calendar.current.date(
            bySettingHour: 9,
            minute: 0,
            second: 0,
            of: Almanac.date(year: item.date.year, month: item.date.month, day: item.date.day)
        ) ?? Date().addingTimeInterval(3600)
        _reminderAt = State(initialValue: existing?.reminderAt ?? fallback)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(item.date.text)
                        .font(.custom(Theme.serif, size: 22))
                    TextEditor(text: $text)
                        .font(.system(size: 17))
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: horizontalSizeClass == .regular ? 180 : 140)
                        .padding(10)
                        .background(Theme.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityIdentifier("note-editor-text")
                    Toggle("到时提醒", isOn: $wantsReminder)
                        .tint(Theme.cinnabar(scheme))
                        .accessibilityIdentifier("note-reminder-toggle")
                    if wantsReminder {
                        DatePicker(
                            "提醒时间",
                            selection: $reminderAt,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.compact)
                        .accessibilityIdentifier("note-reminder-picker")
                    }
                    if item.existing != nil {
                        Button("删除这条备注", role: .destructive) {
                            Task {
                                if let existing = item.existing {
                                    await notes.delete(existing)
                                }
                                dismiss()
                            }
                        }
                        .accessibilityIdentifier("note-delete")
                    }
                }
                .padding(24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper(scheme))
            .foregroundStyle(Theme.ink(scheme))
            .navigationTitle(item.existing == nil ? "新备注" : "编辑备注")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        Task { await save() }
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || saving)
                    .accessibilityIdentifier("note-save")
                }
            }
        }
        .preferredColorScheme(.light)
        .presentationDetents(horizontalSizeClass == .regular ? [.large] : [.medium, .large])
        .presentationBackground(Theme.paperLight)
        .presentationDragIndicator(.visible)
    }

    private func save() async {
        saving = true
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = item.existing ?? DayNote(date: item.date, text: trimmed)
        var next = base
        next.text = trimmed
        next.date = item.date
        next.reminderAt = wantsReminder ? reminderAt : nil
        await notes.save(next, wantsReminder: wantsReminder)
        saving = false
        dismiss()
    }
}
