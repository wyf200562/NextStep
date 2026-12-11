import Foundation

nonisolated enum MatchAvailability: Equatable, Sendable {
    case ready
    case profileIncomplete
    case unavailable
}
