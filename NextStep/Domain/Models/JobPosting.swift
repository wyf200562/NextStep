import Foundation
import SwiftData

/// A job posting cached locally from Remotive or entered manually.
///
/// `identityKey` is the source-qualified stable identity used for upserts. Deleting a posting
/// nullifies `Application.jobPosting`; application snapshot fields remain intact.
@Model
final class JobPosting {
    var id: UUID
    var title: String
    var companyName: String
    var intakeMethodRaw: String
    var descriptionPlainText: String
    var createdAt: Date
    @Attribute(.unique) var identityKey: String
    var externalJobID: String?
    var jobURL: URL?
    var location: String?
    @Attribute(originalName: "jobType") var jobTypeRaw: String?
    var tags: [String] = []
    var publishedAt: Date?
    var salary: String?
    var companyLogoURL: URL?

    @Relationship(deleteRule: .nullify, inverse: \Application.jobPosting)
    var applications: [Application] = []

    /// Typed view over `intakeMethodRaw`.
    var intakeMethod: JobIntakeMethod {
        get { JobIntakeMethod(rawValue: intakeMethodRaw) ?? .manual }
        set { intakeMethodRaw = newValue.rawValue }
    }

    /// Typed view over `jobTypeRaw`; unrecognized legacy strings stay in the raw column.
    var jobType: JobType? {
        get { JobType.parsing(jobTypeRaw) }
        set { jobTypeRaw = newValue?.rawValue }
    }

    /// Known types get their Chinese name; unrecognized raw strings stay verbatim.
    var jobTypeDisplayName: String? {
        guard let jobTypeRaw, !jobTypeRaw.isEmpty else { return nil }
        return jobType?.displayName ?? jobTypeRaw
    }

    init(
        id: UUID = UUID(),
        identityKey: String,
        title: String,
        companyName: String,
        intakeMethod: JobIntakeMethod,
        descriptionPlainText: String,
        createdAt: Date,
        externalJobID: String? = nil,
        jobURL: URL? = nil,
        location: String? = nil,
        jobTypeRaw: String? = nil,
        tags: [String] = [],
        publishedAt: Date? = nil,
        salary: String? = nil,
        companyLogoURL: URL? = nil
    ) {
        self.id = id
        self.identityKey = identityKey
        self.title = title
        self.companyName = companyName
        self.intakeMethodRaw = intakeMethod.rawValue
        self.descriptionPlainText = descriptionPlainText
        self.createdAt = createdAt
        self.externalJobID = externalJobID
        self.jobURL = jobURL
        self.location = location
        self.jobTypeRaw = jobTypeRaw
        self.tags = tags
        self.publishedAt = publishedAt
        self.salary = salary
        self.companyLogoURL = companyLogoURL
    }
}
