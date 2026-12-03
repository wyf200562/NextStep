import Foundation
@testable import NextStep

/// Test double for the application writing seam. It records calls and returns synthetic models, so
/// ViewModel tests observe behavior without SwiftData.
@MainActor
final class FakeApplicationRepository: ApplicationRepository {
    struct CreateCall {
        let draft: ApplicationDraft
        let initialStatus: ApplicationStatus
        let statusDate: Date?
        let jobPosting: JobPosting?
    }

    struct UpdateCall {
        let application: Application
        let draft: ApplicationDraft
    }

    struct StatusChangeCall {
        let application: Application
        let toStatus: ApplicationStatus
        let note: String?
        let date: Date
    }

    var createCalls: [CreateCall] = []
    var createError: (any Error)?
    var createdApplicationID = UUID()
    var onCreate: (() -> Void)?

    var storedApplications: [UUID: Application] = [:]
    var applicationLoadError: (any Error)?

    var updateCalls: [UpdateCall] = []
    var updateError: (any Error)?

    var deleteCalls: [Application] = []
    var deleteError: (any Error)?

    var statusChangeCalls: [StatusChangeCall] = []
    var statusChangeError: (any Error)?

    struct RoundAddCall {
        let application: Application
        let scheduledAt: Date
        let format: InterviewFormat
        let label: String?
        let contact: String?
        let notes: String?
        let result: InterviewResult
    }

    struct RoundUpdateCall {
        let round: InterviewRound
        let scheduledAt: Date
        let format: InterviewFormat
        let label: String?
        let contact: String?
        let notes: String?
        let result: InterviewResult
    }

    var roundAddCalls: [RoundAddCall] = []
    var roundAddError: (any Error)?
    var roundUpdateCalls: [RoundUpdateCall] = []
    var roundUpdateError: (any Error)?
    var roundDeleteCalls: [InterviewRound] = []
    var roundDeleteError: (any Error)?

    func createApplication(
        _ draft: ApplicationDraft,
        initialStatus: ApplicationStatus,
        statusDate: Date?,
        jobPosting: JobPosting?
    ) throws -> Application {
        createCalls.append(CreateCall(
            draft: draft,
            initialStatus: initialStatus,
            statusDate: statusDate,
            jobPosting: jobPosting
        ))
        onCreate?()
        if let createError {
            throw createError
        }
        // The real repository stamps its own now when statusDate is nil; the fake has no clock and
        // nothing asserts this stamp, so a wall-clock stand-in is fine here.
        let stamp = statusDate ?? Date()
        return Application(
            id: createdApplicationID,
            companyName: draft.companyName,
            roleTitle: draft.roleTitle,
            status: initialStatus,
            createdAt: stamp,
            lastModifiedAt: stamp,
            jobPosting: jobPosting,
            deadline: draft.deadline,
            notes: draft.notes,
            jobURL: draft.jobURL,
            location: draft.location
        )
    }

    func allApplications() throws -> [Application] {
        Array(storedApplications.values)
    }

    func application(id: UUID) throws -> Application? {
        if let applicationLoadError {
            throw applicationLoadError
        }
        return storedApplications[id]
    }

    /// Applications returned by `applications(for:)`; set by import/dedup tests.
    var applicationsForJob: [Application] = []
    var applicationsForJobError: (any Error)?

    func applications(for jobPosting: JobPosting) throws -> [Application] {
        if let applicationsForJobError {
            throw applicationsForJobError
        }
        return applicationsForJob
    }

    func statusChanges(for application: Application) throws -> [StatusChange] { [] }

    func updateApplication(_ application: Application, with draft: ApplicationDraft) throws {
        updateCalls.append(UpdateCall(application: application, draft: draft))
        if let updateError {
            throw updateError
        }
        application.companyName = draft.companyName
        application.roleTitle = draft.roleTitle
        application.jobURL = draft.jobURL
        application.location = draft.location
        application.notes = draft.notes
        application.deadline = draft.deadline
    }

    func deleteApplication(_ application: Application) throws {
        deleteCalls.append(application)
        if let deleteError {
            throw deleteError
        }
        storedApplications[application.id] = nil
    }

    func changeStatus(
        of application: Application,
        to newStatus: ApplicationStatus,
        note: String?,
        at date: Date
    ) throws {
        statusChangeCalls.append(StatusChangeCall(
            application: application,
            toStatus: newStatus,
            note: note,
            date: date
        ))
        if let statusChangeError {
            throw statusChangeError
        }
        application.status = newStatus
    }

    func addInterviewRound(
        to application: Application,
        scheduledAt: Date,
        format: InterviewFormat,
        label: String?,
        contact: String?,
        notes: String?,
        result: InterviewResult
    ) throws -> InterviewRound {
        roundAddCalls.append(RoundAddCall(
            application: application,
            scheduledAt: scheduledAt,
            format: format,
            label: label,
            contact: contact,
            notes: notes,
            result: result
        ))
        if let roundAddError {
            throw roundAddError
        }
        let round = InterviewRound(
            scheduledAt: scheduledAt,
            format: format,
            result: result,
            label: label,
            contact: contact,
            notes: notes
        )
        application.interviewRounds.append(round)
        round.application = application
        // Mirrors the real repository: recording a round may move the pointer (ADR-0005 decision 4).
        application.deadline = application.deadlineAfterRecordingRound(at: scheduledAt)
        return round
    }

    func updateInterviewRound(
        _ round: InterviewRound,
        scheduledAt: Date,
        format: InterviewFormat,
        label: String?,
        contact: String?,
        notes: String?,
        result: InterviewResult
    ) throws {
        roundUpdateCalls.append(RoundUpdateCall(
            round: round,
            scheduledAt: scheduledAt,
            format: format,
            label: label,
            contact: contact,
            notes: notes,
            result: result
        ))
        if let roundUpdateError {
            throw roundUpdateError
        }
        round.scheduledAt = scheduledAt
        round.format = format
        round.label = label
        round.contact = contact
        round.notes = notes
        round.result = result
        // Mirrors the real repository: rescheduling may move the pointer (ADR-0005 decision 4).
        if let application = round.application {
            application.deadline = application.deadlineAfterRecordingRound(at: scheduledAt)
        }
    }

    func deleteInterviewRound(_ round: InterviewRound) throws {
        roundDeleteCalls.append(round)
        if let roundDeleteError {
            throw roundDeleteError
        }
        round.application?.interviewRounds.removeAll { $0.id == round.id }
    }
}
