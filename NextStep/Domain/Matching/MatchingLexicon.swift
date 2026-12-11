import Foundation

nonisolated struct MatchingLexicon: Sendable, Equatable {
    let skillLexicon: SkillLexicon
    let roleDirectionLexicon: RoleDirectionLexicon
    let locationLexicon: LocationLexicon
}
