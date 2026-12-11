import Foundation
import SwiftData

@Model
final class Application {
    var id: UUID
    var companyName: String
    var roleTitle: String
    var statusRaw: String
    var createdAt: Date
    var lastModifiedAt: Date
    var deadline: Date?
    var notes: String?
    var jobURL: URL?
    var location: String?

    var jobPosting: JobPosting?

    @Relationship(deleteRule: .cascade, inverse: \InterviewRound.application)
    var interviewRounds: [InterviewRound] = []

    @Relationship(deleteRule: .cascade, inverse: \StatusChange.application)
    var statusChanges: [StatusChange] = []

    var status: ApplicationStatus {
        get { ApplicationStatus(rawValue: statusRaw) ?? .wishlist }
        set { statusRaw = newValue.rawValue }
    }

    var firstAppliedChange: StatusChange? {
        statusChanges
            .filter { $0.toStatus == .applied }
            .min { lhs, rhs in
                if lhs.changedAt != rhs.changedAt { return lhs.changedAt < rhs.changedAt }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    var appliedAt: Date? {
        firstAppliedChange?.changedAt
    }

    init(
        id: UUID = UUID(),
        companyName: String,
        roleTitle: String,
        status: ApplicationStatus = .wishlist,
        createdAt: Date,
        lastModifiedAt: Date? = nil,
        jobPosting: JobPosting? = nil,
        deadline: Date? = nil,
        notes: String? = nil,
        jobURL: URL? = nil,
        location: String? = nil
    ) {
        self.id = id
        self.companyName = companyName
        self.roleTitle = roleTitle
        self.statusRaw = status.rawValue
        self.createdAt = createdAt
        self.lastModifiedAt = lastModifiedAt ?? createdAt
        self.jobPosting = jobPosting
        self.deadline = deadline
        self.notes = notes
        self.jobURL = jobURL
        self.location = location
    }
}

extension Application {
    func deadlineAfterRecordingRound(at instant: Date) -> Date? {
        guard let deadline else { return instant }
        return min(deadline, instant)
    }
}
