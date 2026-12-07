import Foundation
import Observation
import os

@Observable
@MainActor
final class ApplicationEditorViewModel {
    private enum Mode {
        case create
        case edit(Application)
    }

    private let repository: any ApplicationRepository
    private let dateProvider: any DateProvider
    private let mode: Mode
    private var initialDraft: ApplicationDraft?

    var companyName = ""
    var roleTitle = ""
    var initialStatus: ApplicationStatus = .wishlist
    var statusDate: Date
    var hasDeadline = false
    var deadlineDay: Date
    var includesDeadlineTime = false
    var deadlineTime: Date
    var jobURLText = ""
    var locationText = ""
    var notesText = ""

    private(set) var companyError: String?
    private(set) var roleError: String?
    private(set) var saveErrorMessage: String?
    private(set) var isSaving = false
    private(set) var savedApplicationID: UUID?

    init(repository: any ApplicationRepository, dateProvider: any DateProvider) {
        self.repository = repository
        self.dateProvider = dateProvider
        self.mode = .create
        self.statusDate = dateProvider.now
        let today = dateProvider.calendar.startOfDay(for: dateProvider.now)
        self.deadlineDay = today
        self.deadlineTime = dateProvider.calendar.date(
            bySettingHour: 9,
            minute: 0,
            second: 0,
            of: today
        ) ?? today
    }

    init(
        repository: any ApplicationRepository,
        dateProvider: any DateProvider,
        application: Application
    ) {
        self.repository = repository
        self.dateProvider = dateProvider
        self.mode = .edit(application)

        let calendar = dateProvider.calendar
        let today = calendar.startOfDay(for: dateProvider.now)
        let deadline = application.deadline
        let deadlineDay = deadline.map { calendar.startOfDay(for: $0) } ?? today
        let defaultTime = calendar.date(
            bySettingHour: 9,
            minute: 0,
            second: 0,
            of: deadlineDay
        ) ?? deadlineDay
        let timeComponents = deadline.map { calendar.dateComponents([.hour, .minute], from: $0) }
        let usesDefaultTime = timeComponents.map { $0.hour == 9 && $0.minute == 0 } ?? true

        self.companyName = application.companyName
        self.roleTitle = application.roleTitle
        self.initialStatus = application.status
        self.statusDate = dateProvider.now
        self.hasDeadline = deadline != nil
        self.deadlineDay = deadlineDay
        self.includesDeadlineTime = !usesDefaultTime
        self.deadlineTime = usesDefaultTime ? defaultTime : (deadline ?? defaultTime)
        self.jobURLText = application.jobURL?.absoluteString ?? ""
        self.locationText = application.location ?? ""
        self.notesText = application.notes ?? ""
        // The snapshot's deadline runs through the same `deadline` composition as every comparison
        // after it, so stray seconds in the stored instant never read as an edit.
        self.initialDraft = ApplicationDraft(
            companyName: application.companyName,
            roleTitle: application.roleTitle,
            jobURL: application.jobURL,
            location: application.location,
            notes: application.notes,
            deadline: self.deadline
        )
    }

    var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    /// Wishlist means "not applied yet" — there is no status date to backfill.
    var showsStatusDate: Bool {
        initialStatus != .wishlist
    }

    var currentDate: Date {
        dateProvider.now
    }

    var deadline: Date? {
        guard hasDeadline else { return nil }

        let calendar = dateProvider.calendar
        var components = calendar.dateComponents([.year, .month, .day], from: deadlineDay)
        if includesDeadlineTime {
            let time = calendar.dateComponents([.hour, .minute], from: deadlineTime)
            components.hour = time.hour
            components.minute = time.minute
        } else {
            components.hour = 9
            components.minute = 0
        }
        components.second = 0
        return calendar.date(from: components)
    }

    var hasEditedDeadlineSelection: Bool {
        deadline != initialDraft?.deadline
    }

    /// ADR-0005: the instant is already past, so the UI will mark it 「已过」 — a hint, never a block.
    /// Ended statuses are exempt: they show no node at all, so promising 「已过」 there would be a lie.
    var pastDeadlineHint: String? {
        guard let hintedDeadline,
              ApplicationDeadlineWindow.isPast(hintedDeadline, now: currentDate),
              !draftStatus.isEnded
        else { return nil }
        return "这个时刻已经过去了，会显示为已过"
    }

    /// ADR-0005: the deadline moved to the round's time but the status never advanced, so the
    /// status flow and its `StatusChange` history are still owed. Status is read only to decide
    /// whether to remind — never to derive the node's title.
    var staleStatusHint: String? {
        guard let hintedDeadline, let application = editingApplication else { return nil }
        guard application.status == .applied || application.status == .oa else { return nil }
        guard ApplicationNodeCopy.round(at: hintedDeadline, of: application) != nil else {
            return nil
        }
        let instant = ApplicationDateFormatting.monthDayTime(hintedDeadline)
        return "\(instant) 这一轮面试，状态仍是 \(application.status.displayName)——到详情页改成面试"
    }

    /// Both hints share this gate: an edited selection that still has a deadline. An untouched
    /// default is noise, not a warning.
    private var hintedDeadline: Date? {
        guard hasEditedDeadlineSelection else { return nil }
        return deadline
    }

    private var editingApplication: Application? {
        if case .edit(let application) = mode { return application }
        return nil
    }

    private var draftStatus: ApplicationStatus {
        if case .edit(let application) = mode { return application.status }
        return initialStatus
    }

    /// True when dismissing the form would lose user input — link text that cannot be saved counts.
    var hasUnsavedChanges: Bool {
        if let initialDraft {
            return currentDraft != initialDraft || hasUnsaveableLinkText
        }
        return currentDraft != Self.pristineCreateDraft
            || initialStatus != .wishlist
            || hasUnsaveableLinkText
    }

    func save() {
        guard !isSaving else { return }
        guard validate() else { return }

        saveErrorMessage = nil
        isSaving = true
        defer { isSaving = false }

        do {
            let draft = currentDraft
            switch mode {
            case .create:
                let application = try repository.createApplication(
                    draft,
                    initialStatus: initialStatus,
                    statusDate: showsStatusDate ? statusDate : nil,
                    jobPosting: nil
                )
                savedApplicationID = application.id
            // The draft carries no status — edit mode never writes it; only the detail status flow does.
            case .edit(let application):
                try repository.updateApplication(application, with: draft)
                savedApplicationID = application.id
            }
        } catch {
            AppLogger.ui.error(
                "Failed to save an application: \(error.localizedDescription, privacy: .public)"
            )
            saveErrorMessage = RepositoryError.message(for: error, fallback: "保存失败，请重试")
        }
    }

    private var currentDraft: ApplicationDraft {
        ApplicationDraft(
            companyName: trimmed(companyName),
            roleTitle: trimmed(roleTitle),
            jobURL: parsedJobURL,
            location: nilIfBlank(locationText),
            notes: nilIfBlank(notesText),
            deadline: deadline
        )
    }

    /// The untouched create form; both branches of `hasUnsavedChanges` diff against a baseline.
    private static let pristineCreateDraft = ApplicationDraft(
        companyName: "",
        roleTitle: "",
        jobURL: nil,
        location: nil,
        notes: nil,
        deadline: nil
    )

    private var hasUnsaveableLinkText: Bool {
        initialDraft?.jobURL == nil && parsedJobURL == nil && !trimmed(jobURLText).isEmpty
    }

    /// Blank input is fine; anything unparseable gets the same message save would show.
    var jobURLError: String? {
        trimmed(jobURLText).isEmpty || parsedJobURL != nil ? nil : "请输入合法的岗位链接"
    }

    @discardableResult
    private func validate() -> Bool {
        companyError = trimmed(companyName).isEmpty ? "请填写公司" : nil
        roleError = trimmed(roleTitle).isEmpty ? "请填写职位" : nil
        return companyError == nil && roleError == nil && jobURLError == nil
    }

    private var parsedJobURL: URL? {
        WebURL.parse(jobURLText)
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func nilIfBlank(_ value: String) -> String? {
        let trimmedValue = trimmed(value)
        return trimmedValue.isEmpty ? nil : trimmedValue
    }
}
