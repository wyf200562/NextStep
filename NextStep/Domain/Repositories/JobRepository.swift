import Foundation

@MainActor
protocol JobRepository: AnyObject {
    func cachedJobs() throws -> [JobPosting]
    func refreshDiscover(query: JobQuery) async -> RefreshOutcome
    func importManual(_ input: ManualJobInput) async throws -> JobPosting
    func lastRefreshAt(for source: JobIntakeMethod) -> Date?
}
