import Foundation
@testable import NextStep

/// Pure test double for the matching seam. It carries no matching rules: tests set the evaluation,
/// verdicts, and gate status, and the double only narrows them to the requested jobs.
@MainActor
final class FakeMatchProvider: MatchProviding {
    struct GateQuery: Equatable {
        let skills: [String]
        let targetRoles: [String]
    }

    var evaluation = MatchEvaluation(availability: .unavailable, results: [:])
    var verdicts: [String: JobVerdict] = [:]
    var gateStatus: ProfileGateStatus?

    /// Convenience for ready-state tests; the seam itself only knows `evaluation`.
    var results: [String: MatchResult] {
        get { evaluation.results }
        set { evaluation = MatchEvaluation(availability: .ready, results: newValue) }
    }

    private(set) var evaluateJobsCalls: [[JobPosting]] = []
    private(set) var eligibilityCalls: [[JobPosting]] = []
    private(set) var gateStatusCalls: [GateQuery] = []

    func evaluate(jobs: [JobPosting]) -> MatchEvaluation {
        evaluateJobsCalls.append(jobs)
        let keys = Set(jobs.map(\.identityKey))
        return MatchEvaluation(
            availability: evaluation.availability,
            results: evaluation.results.filter { keys.contains($0.key) }
        )
    }

    func eligibility(jobs: [JobPosting]) -> [String: JobVerdict] {
        eligibilityCalls.append(jobs)
        let keys = Set(jobs.map(\.identityKey))
        return verdicts.filter { keys.contains($0.key) }
    }

    func profileGateStatus(skills: [String], targetRoles: [String]) -> ProfileGateStatus? {
        gateStatusCalls.append(GateQuery(skills: skills, targetRoles: targetRoles))
        return gateStatus
    }
}
