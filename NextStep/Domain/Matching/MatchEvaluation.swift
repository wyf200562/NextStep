import Foundation

nonisolated struct MatchEvaluation: Sendable, Equatable {
    let availability: MatchAvailability
    let results: [String: MatchResult]
}
