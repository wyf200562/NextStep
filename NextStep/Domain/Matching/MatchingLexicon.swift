import Foundation

/// The immutable set of data-driven dictionaries used by matching.
nonisolated struct MatchingLexicon: Sendable, Equatable {
    let skillLexicon: SkillLexicon
    let roleDirectionLexicon: RoleDirectionLexicon
    let locationLexicon: LocationLexicon
}
