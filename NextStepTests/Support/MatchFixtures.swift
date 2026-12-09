import Foundation
@testable import NextStep

/// Deterministic constructions for match-display tests. Dates are fixed literals, never the clock.
@MainActor
enum MatchFixtures {
    static func job(
        identityKey: String,
        title: String = "iOS Intern",
        companyName: String = "Acme",
        intakeMethod: JobIntakeMethod = .remotive,
        descriptionPlainText: String = "Build with Swift.",
        createdAt: Date = Date(timeIntervalSince1970: 1_000),
        location: String? = "Remote",
        jobType: String? = "internship",
        tags: [String] = [],
        publishedAt: Date? = nil
    ) -> JobPosting {
        JobPosting(
            identityKey: identityKey,
            title: title,
            companyName: companyName,
            intakeMethod: intakeMethod,
            descriptionPlainText: descriptionPlainText,
            createdAt: createdAt,
            location: location,
            jobTypeRaw: jobType,
            tags: tags,
            publishedAt: publishedAt
        )
    }

    /// A result whose band always agrees with its score.
    static func result(
        score: Int? = 80,
        matchedSkills: [Skill] = [],
        missingSkills: [Skill] = [],
        components: MatchComponents = MatchComponents(
            skills: 0,
            direction: 0,
            location: 0,
            jobType: 0
        ),
        eligibility: Eligibility = .eligible,
        confidence: Confidence = .high,
        reason: String = "匹配说明。"
    ) -> MatchResult {
        MatchResult(
            score: score,
            band: band(for: score),
            matchedSkills: matchedSkills,
            missingSkills: missingSkills,
            components: components,
            eligibility: eligibility,
            confidence: confidence,
            reason: reason,
            evidence: []
        )
    }

    static func skills(_ ids: [SkillID]) -> [Skill] {
        ids.map { Skill(id: $0, name: $0, aliases: [], category: "测试") }
    }

    /// Display-fixture pairing only: keeps a fabricated score and its band consistent. Engine band
    /// rules live in `MatchingEngineTests`; this is not a weight table to edit.
    private static func band(for score: Int?) -> MatchBand? {
        guard let score else { return nil }
        if score >= 75 { return .strong }
        if score >= 50 { return .medium }
        return .low
    }
}
