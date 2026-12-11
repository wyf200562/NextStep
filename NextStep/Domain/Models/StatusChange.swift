import Foundation
import SwiftData

@Model
final class StatusChange {
    var id: UUID
    var fromStatusRaw: String?
    var toStatusRaw: String
    var changedAt: Date
    var note: String?
    var application: Application?

    var fromStatus: ApplicationStatus? {
        get {
            guard let fromStatusRaw else { return nil }
            return ApplicationStatus(rawValue: fromStatusRaw)
        }
        set { fromStatusRaw = newValue?.rawValue }
    }

    var toStatus: ApplicationStatus {
        get { ApplicationStatus(rawValue: toStatusRaw) ?? .wishlist }
        set { toStatusRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        fromStatus: ApplicationStatus? = nil,
        toStatus: ApplicationStatus,
        changedAt: Date,
        note: String? = nil
    ) {
        self.id = id
        self.fromStatusRaw = fromStatus?.rawValue
        self.toStatusRaw = toStatus.rawValue
        self.changedAt = changedAt
        self.note = note
    }
}
