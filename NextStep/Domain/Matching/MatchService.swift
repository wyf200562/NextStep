import Foundation
import os

/// The thin matching seam used by Discover, JobDetail, ApplicationDetail, and Profile.
///
/// Reads the single `UserProfile`, enforces the profile gate, and delegates to the pure
/// `MatchingEngine`. A missing lexicon or an unreadable profile degrades to `.unavailable` instead
/// of throwing; results are recomputed on every call and never stored.
@MainActor
final class MatchService: MatchProviding {
    private let profileRepository: any UserProfileRepository
    private let lexicon: MatchingLexicon?
    private let engine: MatchingEngine

    init(
        profileRepository: any UserProfileRepository,
        lexicon: MatchingLexicon?,
        engine: MatchingEngine = MatchingEngine()
    ) {
        self.profileRepository = profileRepository
        self.lexicon = lexicon
        self.engine = engine
    }

    func evaluate(jobs: [JobPosting]) -> MatchEvaluation {
        guard let lexicon else {
            return MatchEvaluation(availability: .unavailable, results: [:])
        }

        let profile: UserProfile
        do {
            profile = try profileRepository.fetchOrCreateProfile()
        } catch {
            AppLogger.matching.error(
                "Matching unavailable; profile read failed: \(error.localizedDescription, privacy: .public)"
            )
            return MatchEvaluation(availability: .unavailable, results: [:])
        }

        guard let resolved = engine.resolveProfile(profile, dictionary: lexicon.skillLexicon) else {
            return MatchEvaluation(availability: .profileIncomplete, results: [:])
        }

        var results: [String: MatchResult] = [:]
        results.reserveCapacity(jobs.count)
        for job in jobs {
            results[job.identityKey] = engine.evaluate(
                profile: resolved,
                job: job,
                lexicon: lexicon
            )
        }
        return MatchEvaluation(availability: .ready, results: results)
    }

    func eligibility(jobs: [JobPosting]) -> [String: JobVerdict] {
        let profile = readableEligibilityProfile()

        var verdicts: [String: JobVerdict] = [:]
        verdicts.reserveCapacity(jobs.count)
        for job in jobs {
            verdicts[job.identityKey] = engine.eligibility(
                profile: profile,
                job: job,
                lexicon: lexicon
            )
        }
        return verdicts
    }

    func profileGateStatus(skills: [String], targetRoles: [String]) -> ProfileGateStatus? {
        guard let lexicon else { return nil }

        let resolvableIDs = Set(
            skills.compactMap { lexicon.skillLexicon.skill(named: $0)?.id }
        )
        let remaining = max(0, MatchingEngine.minimumResolvableSkills - resolvableIDs.count)
        let hasTargetRole = targetRoles.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return ProfileGateStatus(
            remainingResolvableSkills: remaining,
            hasTargetRole: hasTargetRole
        )
    }

    /// A missing lexicon already degrades eligibility to the job-type rule; a failed read does too.
    private func readableEligibilityProfile() -> UserProfile? {
        guard lexicon != nil else { return nil }
        do {
            return try profileRepository.fetchOrCreateProfile()
        } catch {
            AppLogger.matching.error(
                "Eligibility degraded; profile read failed: \(error.localizedDescription, privacy: .public)"
            )
            return nil
        }
    }
}
