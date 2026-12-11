import Foundation

nonisolated struct ProfileGateStatus: Sendable, Equatable {
    let remainingResolvableSkills: Int
    let hasTargetRole: Bool
}
