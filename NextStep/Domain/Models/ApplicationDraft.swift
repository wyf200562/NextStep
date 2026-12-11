import Foundation

nonisolated struct ApplicationDraft: Sendable, Equatable {
    let companyName: String
    let roleTitle: String
    let jobURL: URL?
    let location: String?
    let notes: String?
    let deadline: Date?
}
