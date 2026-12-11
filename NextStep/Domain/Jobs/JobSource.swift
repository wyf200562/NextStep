import Foundation

nonisolated protocol JobSource: Sendable {
    var intakeMethod: JobIntakeMethod { get }

    func loadJobs() async throws -> [JobPostingDraft]
}
