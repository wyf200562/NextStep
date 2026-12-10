import Foundation

/// Whether this round can produce match scores, and why not.
///
/// Reported explicitly by the matching module; an empty result set never implies a state.
nonisolated enum MatchAvailability: Equatable, Sendable {
    /// The profile gate is met; every job in the batch has a result.
    case ready
    /// The profile gate is unmet; results are empty but grouping still works.
    case profileIncomplete
    /// The lexicon is missing or the profile could not be read; results are empty.
    case unavailable
}
