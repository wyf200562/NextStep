import Foundation

/// A non-persisted application produced by the editor form or the job import.
///
/// Fields mirror `Application` minus everything the repository owns: the initial status, the
/// backfill status date, and the job association are not part of the draft — the create call
/// carries them separately. `ApplicationRepository` converts a draft into an `Application`.
nonisolated struct ApplicationDraft: Sendable, Equatable {
    let companyName: String
    let roleTitle: String
    let jobURL: URL?
    let location: String?
    let notes: String?
    let deadline: Date?
}
