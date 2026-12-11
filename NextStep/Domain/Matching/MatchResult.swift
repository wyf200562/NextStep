import Foundation

typealias SkillID = String

nonisolated enum MatchBand: String, CaseIterable, Sendable {
    case strong = "strong"
    case medium = "medium"
    case low = "low"

    var displayName: String {
        switch self {
        case .strong: "强匹配"
        case .medium: "可尝试"
        case .low: "低匹配"
        }
    }
}

nonisolated enum Confidence: String, CaseIterable, Sendable {
    case high = "high"
    case low = "low"

    var displayName: String {
        switch self {
        case .high: "高"
        case .low: "低"
        }
    }
}

nonisolated struct MatchComponents: Sendable, Equatable {
    let skills: Int
    let direction: Int
    let location: Int
    let jobType: Int

    static let maxima = MatchComponents(skills: 60, direction: 20, location: 10, jobType: 10)

    var total: Int { skills + direction + location + jobType }
}

nonisolated enum IneligibilityReason: Sendable, Equatable {
    case notInternship
    case locationMismatch

    var displayName: String {
        switch self {
        case .notInternship: "非实习"
        case .locationMismatch: "地点不符"
        }
    }
}

nonisolated enum Eligibility: Sendable, Equatable {
    case eligible
    case ineligible(reason: IneligibilityReason)
}

nonisolated enum SkillMatchField: String, CaseIterable, Sendable, Hashable {
    case title
    case tags
    case description
}

nonisolated struct SkillEvidence: Sendable, Equatable, Hashable {
    let skillID: SkillID
    let field: SkillMatchField
    let matchedAlias: String
}

nonisolated struct MatchResult: Sendable, Equatable {
    let score: Int?
    let band: MatchBand?
    let matchedSkills: [Skill]
    let missingSkills: [Skill]
    let components: MatchComponents
    let eligibility: Eligibility
    let confidence: Confidence
    let reason: String
    let evidence: [SkillEvidence]
}
