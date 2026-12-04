import Foundation
import Observation
import os

@Observable
@MainActor
final class JobDetailViewModel {
    enum ImportAction: Equatable {
        case importNew
        case importAgain
        case viewExisting(applicationID: UUID)
    }

    private let jobRepository: any JobRepository
    private let applicationRepository: any ApplicationRepository
    private let jobID: UUID
    private let matchProvider: (any MatchProviding)?

    private(set) var state: LoadState<JobPosting> = .idle
    private(set) var importAction: ImportAction = .importNew
    private(set) var isImporting = false
    private(set) var importErrorMessage: String?

    private(set) var matchResult: MatchResult?
    private(set) var matchAvailability: MatchAvailability = .unavailable
    private(set) var remotiveSampleCount = 0

    init(
        jobRepository: any JobRepository,
        applicationRepository: any ApplicationRepository,
        jobID: UUID,
        matchProvider: (any MatchProviding)? = nil
    ) {
        self.jobRepository = jobRepository
        self.applicationRepository = applicationRepository
        self.jobID = jobID
        self.matchProvider = matchProvider
    }

    var job: JobPosting? {
        state.value
    }

    var importRequiresConfirmation: Bool {
        importAction == .importAgain
    }

    var loadErrorMessage: String? {
        guard case .failed(let error) = state else { return nil }
        if let loadError = error as? JobDetailLoadError {
            return loadError.message
        }
        return RepositoryError.message(for: error, fallback: "加载失败，请稍后重试")
    }

    func load() {
        state = .loading
        do {
            let cachedJobs = try jobRepository.cachedJobs()
            guard let posting = cachedJobs.first(where: { $0.id == jobID }) else {
                state = .failed(JobDetailLoadError.notFound)
                remotiveSampleCount = 0
                clearMatch()
                return
            }
            remotiveSampleCount = cachedJobs.filter { $0.intakeMethod == .remotive }.count
            state = .loaded(posting)
            importAction = classifyImportAction(for: posting)
            evaluateMatch(for: posting)
        } catch {
            AppLogger.ui.error(
                "Failed to load job detail: \(error.localizedDescription, privacy: .public)"
            )
            remotiveSampleCount = 0
            state = .failed(error)
            clearMatch()
        }
    }

    @discardableResult
    func importApplication(confirmed: Bool = false) -> UUID? {
        guard case .loaded(let posting) = state, !isImporting else { return nil }
        switch importAction {
        case .viewExisting:
            return nil
        case .importAgain where !confirmed:
            return nil
        case .importNew, .importAgain:
            break
        }

        isImporting = true
        defer { isImporting = false }
        importErrorMessage = nil

        do {
            let draft = ApplicationDraft(
                companyName: posting.companyName,
                roleTitle: posting.title,
                jobURL: posting.jobURL,
                location: posting.location,
                notes: nil,
                deadline: nil
            )
            let application = try applicationRepository.createApplication(
                draft,
                initialStatus: .wishlist,
                statusDate: nil,
                jobPosting: posting
            )
            importAction = .viewExisting(applicationID: application.id)
            return application.id
        } catch {
            AppLogger.ui.error(
                "Failed to import a job as an application: \(error.localizedDescription, privacy: .public)"
            )
            importErrorMessage = RepositoryError.message(for: error, fallback: "保存失败，请重试")
            return nil
        }
    }

    func clearImportError() {
        importErrorMessage = nil
    }

    private func classifyImportAction(for posting: JobPosting) -> ImportAction {
        do {
            let applications = try applicationRepository.applications(for: posting)
            if let active = applications.first(where: { $0.status.isActive }) {
                return .viewExisting(applicationID: active.id)
            }
            return applications.isEmpty ? .importNew : .importAgain
        } catch {
            AppLogger.ui.error(
                "Failed to check existing applications: \(error.localizedDescription, privacy: .public)"
            )
            return .importNew
        }
    }

    private func evaluateMatch(for posting: JobPosting) {
        guard let matchProvider else {
            clearMatch()
            return
        }
        do {
            if let result = try matchProvider.evaluate(job: posting) {
                matchResult = result
                matchAvailability = .ready
            } else {
                matchResult = nil
                matchAvailability = .profileIncomplete
            }
        } catch {
            clearMatch()
            AppLogger.matching.error(
                "Failed to evaluate a job for the detail screen: \(error.localizedDescription, privacy: .public)"
            )
        }
    }

    private func clearMatch() {
        matchResult = nil
        matchAvailability = .unavailable
    }

}

nonisolated enum JobDetailLoadError: Error, Equatable, Sendable {
    case notFound

    var message: String {
        switch self {
        case .notFound: "岗位不存在或已被删除"
        }
    }
}
