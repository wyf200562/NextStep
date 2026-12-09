import Foundation

/// The gate-independent answer for one posting: grouping eligibility and internship status.
nonisolated struct JobVerdict: Sendable, Equatable {
    let eligibility: Eligibility
    /// The single source for「只看实习」and the internship count.
    let isInternship: Bool
}

nonisolated extension Dictionary where Key == String, Value == JobVerdict {
    /// The「只看实习」answer for `job`; a posting without a verdict is not an internship.
    func isInternship(_ job: JobPosting) -> Bool {
        self[job.identityKey]?.isInternship == true
    }
}
