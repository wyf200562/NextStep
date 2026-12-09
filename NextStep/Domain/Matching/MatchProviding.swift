import Foundation

/// The single seam through which the app asks for matching.
///
/// `MatchService` reads the profile, enforces the profile gate, and calls the pure
/// `MatchingEngine`. None of these methods throw: failures are reported as availability or handled
/// by degrading inside the module. Results are always recomputed, never stored.
@MainActor
protocol MatchProviding: AnyObject {
    /// Scores the batch with one profile read. Postings omitted from `results` are not scored.
    func evaluate(jobs: [JobPosting]) -> MatchEvaluation

    /// Gate-independent grouping verdicts, always available. Keys are `JobPosting.identityKey`.
    ///
    /// With a lexicon the job-type and location rules apply; without one (or when the profile
    /// cannot be read) only the job-type and title rule applies, and location passes.
    func eligibility(jobs: [JobPosting]) -> [String: JobVerdict]

    /// Answers the profile gate for a draft. `nil` means the lexicon is unavailable.
    func profileGateStatus(skills: [String], targetRoles: [String]) -> ProfileGateStatus?
}
