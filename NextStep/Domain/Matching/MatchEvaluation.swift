import Foundation

/// One `evaluate(jobs:)` answer: why matching is in this state plus the per-job results, empty
/// unless `.ready`; the availability contract lives in `docs/adr/0007-match-providing-single-seam.md`.
nonisolated struct MatchEvaluation: Sendable, Equatable {
    let availability: MatchAvailability
    /// Keyed by `JobPosting.identityKey`.
    let results: [String: MatchResult]
}
