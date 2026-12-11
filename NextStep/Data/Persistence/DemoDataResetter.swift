import SwiftData

@MainActor
struct DemoDataResetter {
    private let context: ModelContext
    private let refreshLedger: RefreshLedger

    init(context: ModelContext, refreshLedger: RefreshLedger) {
        self.context = context
        self.refreshLedger = refreshLedger
    }

    func reset() throws {
        try deleteAll(InterviewRound.self)
        try deleteAll(StatusChange.self)
        try deleteAll(Application.self)
        try deleteAll(JobPosting.self)
        try deleteAll(UserProfile.self)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        refreshLedger.reset()
    }

    private func deleteAll<Model: PersistentModel>(_ type: Model.Type) throws {
        for model in try context.fetch(FetchDescriptor<Model>()) {
            context.delete(model)
        }
    }
}
