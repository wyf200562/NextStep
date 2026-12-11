import Foundation

nonisolated struct StatusHistoryRowModel: Identifiable, Hashable {
    let id: UUID
    let fromStatus: ApplicationStatus?
    let toStatus: ApplicationStatus
    let changedAt: Date
    let note: String?

    private let calendar: Calendar
    private let locale: Locale

    init(
        id: UUID,
        fromStatus: ApplicationStatus?,
        toStatus: ApplicationStatus,
        changedAt: Date,
        note: String?,
        calendar: Calendar,
        locale: Locale = Locale(identifier: "zh_CN")
    ) {
        self.id = id
        self.fromStatus = fromStatus
        self.toStatus = toStatus
        self.changedAt = changedAt
        self.note = note
        self.calendar = calendar
        self.locale = locale
    }

    var transitionText: String {
        let from = fromStatus?.displayName ?? "创建"
        return "\(from) → \(toStatus.displayName)"
    }

    var noteText: String? {
        guard let note else { return nil }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var timeText: String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = locale
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter.string(from: changedAt)
    }
}
