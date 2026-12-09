import Foundation

/// One `evaluate(jobs:)` answer: why matching is in this state plus the per-job results.
///
/// When `availability` is not `.ready`, `results` is empty.
nonisolated struct MatchEvaluation: Sendable, Equatable {
    let availability: MatchAvailability
    /// Keyed by `JobPosting.identityKey`.
    let results: [String: MatchResult]
}
