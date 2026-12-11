import Foundation

nonisolated struct JobVerdict: Sendable, Equatable {
    let eligibility: Eligibility
    let isInternship: Bool
}

nonisolated extension Dictionary where Key == String, Value == JobVerdict {
    func isInternship(_ job: JobPosting) -> Bool {
        self[job.identityKey]?.isInternship == true
    }
}
