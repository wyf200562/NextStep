import Foundation

/// The profile gate's detail for a draft. `nil` from the seam means the lexicon is unavailable.
nonisolated struct ProfileGateStatus: Sendable, Equatable {
    /// How many more lexicon-resolvable skills the draft needs.
    let remainingResolvableSkills: Int
    let hasTargetRole: Bool
}
