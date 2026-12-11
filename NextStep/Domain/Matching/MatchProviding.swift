import Foundation

@MainActor
protocol MatchProviding: AnyObject {
    func evaluate(jobs: [JobPosting]) -> MatchEvaluation

    func eligibility(jobs: [JobPosting]) -> [String: JobVerdict]

    func profileGateStatus(skills: [String], targetRoles: [String]) -> ProfileGateStatus?
}
