import Foundation

/// The gate-independent answer for one posting: grouping eligibility and internship status.
nonisolated struct JobVerdict: Sendable, Equatable {
    let eligibility: Eligibility
    /// The single source for「只看实习」and the internship count.
    let isInternship: Bool
}
