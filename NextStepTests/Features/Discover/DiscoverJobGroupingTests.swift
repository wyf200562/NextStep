import Foundation
import Testing
@testable import NextStep

@Suite("DiscoverJobGrouping")
@MainActor
struct DiscoverJobGroupingTests {
    private func makeGroups(
        jobs: [JobPosting],
        matches: [String: MatchResult] = [:],
        verdicts: [String: JobVerdict] = [:],
        availability: MatchAvailability = .ready,
        onlyInternships: Bool = false
    ) -> DiscoverJobGroups {
        DiscoverJobGrouping.make(
            jobs: jobs,
            matches: matches,
            verdicts: verdicts,
            availability: availability,
            onlyInternships: onlyInternships
        )
    }

    private func matches(_ pairs: [(JobPosting, MatchResult)]) -> [String: MatchResult] {
        Dictionary(uniqueKeysWithValues: pairs.map { ($0.identityKey, $1) })
    }

    private func eligibleVerdicts(_ keys: [String]) -> [String: JobVerdict] {
        Dictionary(uniqueKeysWithValues: keys.map {
            ($0, JobVerdict(eligibility: .eligible, isInternship: true))
        })
    }

    @Test func readyEligibleSortsByScoreDescending() {
        let low = MatchFixtures.job(identityKey: "a")
        let high = MatchFixtures.job(identityKey: "b")
        let middle = MatchFixtures.job(identityKey: "c")

        let groups = makeGroups(
            jobs: [low, high, middle],
            matches: matches([
                (low, MatchFixtures.result(score: 70)),
                (high, MatchFixtures.result(score: 90)),
                (middle, MatchFixtures.result(score: 80)),
            ]),
            verdicts: eligibleVerdicts(["a", "b", "c"])
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["b", "c", "a"])
    }

    @Test func readyEligibleTiesBreakByMatchedSkillCount() {
        let fewer = MatchFixtures.job(identityKey: "a")
        let more = MatchFixtures.job(identityKey: "b")

        let groups = makeGroups(
            jobs: [fewer, more],
            matches: matches([
                (fewer, MatchFixtures.result(score: 80, matchedSkills: MatchFixtures.skills(["swift"]))),
                (more, MatchFixtures.result(
                    score: 80,
                    matchedSkills: MatchFixtures.skills(["swift", "swiftui", "uikit"])
                )),
            ]),
            verdicts: eligibleVerdicts(["a", "b"])
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["b", "a"])
    }

    @Test func readyEligibleTiesBreakByPublishedAtDescendingWithNilLast() {
        let older = MatchFixtures.job(
            identityKey: "a",
            publishedAt: Date(timeIntervalSince1970: 100)
        )
        let newer = MatchFixtures.job(
            identityKey: "b",
            publishedAt: Date(timeIntervalSince1970: 200)
        )
        let undated = MatchFixtures.job(identityKey: "c", publishedAt: nil)

        let groups = makeGroups(
            jobs: [undated, older, newer],
            matches: matches([
                (undated, MatchFixtures.result(score: 80)),
                (older, MatchFixtures.result(score: 80)),
                (newer, MatchFixtures.result(score: 80)),
            ]),
            verdicts: eligibleVerdicts(["a", "b", "c"])
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["b", "a", "c"])
    }

    @Test func readyEligibleFinalTieBreaksByIdentityKeyAscending() {
        let beta = MatchFixtures.job(identityKey: "beta")
        let alpha = MatchFixtures.job(identityKey: "alpha")

        let groups = makeGroups(
            jobs: [beta, alpha],
            matches: matches([
                (beta, MatchFixtures.result(score: 80)),
                (alpha, MatchFixtures.result(score: 80)),
            ]),
            verdicts: eligibleVerdicts(["alpha", "beta"])
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["alpha", "beta"])
    }

    @Test func ineligibleSortsByCreatedAtDescendingThenIdentityKey() {
        let old = MatchFixtures.job(
            identityKey: "z",
            createdAt: Date(timeIntervalSince1970: 100),
            jobType: "full_time"
        )
        let newBeta = MatchFixtures.job(
            identityKey: "beta",
            createdAt: Date(timeIntervalSince1970: 200),
            jobType: "full_time"
        )
        let newAlpha = MatchFixtures.job(
            identityKey: "alpha",
            createdAt: Date(timeIntervalSince1970: 200),
            jobType: "full_time"
        )

        let groups = makeGroups(
            jobs: [old, newBeta, newAlpha],
            matches: matches([
                (old, MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .notInternship)
                )),
                (newBeta, MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .notInternship)
                )),
                (newAlpha, MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .notInternship)
                )),
            ]),
            verdicts: [
                "z": JobVerdict(eligibility: .ineligible(reason: .notInternship), isInternship: false),
                "beta": JobVerdict(eligibility: .ineligible(reason: .notInternship), isInternship: false),
                "alpha": JobVerdict(eligibility: .ineligible(reason: .notInternship), isInternship: false),
            ]
        )

        #expect(groups.ineligible.map(\.job.identityKey) == ["alpha", "beta", "z"])
    }

    @Test func eligibilityNeverMixesGroupsAndSourceDoesNotMatter() {
        let remotiveEligible = MatchFixtures.job(identityKey: "remotive:a", intakeMethod: .remotive)
        let manualIneligible = MatchFixtures.job(
            identityKey: "manual:b",
            intakeMethod: .manual,
            jobType: "full_time"
        )
        let manualEligible = MatchFixtures.job(identityKey: "manual:c", intakeMethod: .manual)
        let remotiveIneligible = MatchFixtures.job(
            identityKey: "remotive:d",
            intakeMethod: .remotive,
            jobType: "contract"
        )

        let groups = makeGroups(
            jobs: [remotiveEligible, manualIneligible, manualEligible, remotiveIneligible],
            matches: matches([
                (remotiveEligible, MatchFixtures.result(score: 90)),
                (manualEligible, MatchFixtures.result(score: 60)),
                (manualIneligible, MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .notInternship)
                )),
                (remotiveIneligible, MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .notInternship)
                )),
            ]),
            verdicts: [
                "remotive:a": JobVerdict(eligibility: .eligible, isInternship: true),
                "manual:c": JobVerdict(eligibility: .eligible, isInternship: true),
                "manual:b": JobVerdict(eligibility: .ineligible(reason: .notInternship), isInternship: false),
                "remotive:d": JobVerdict(eligibility: .ineligible(reason: .notInternship), isInternship: false),
            ]
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["remotive:a", "manual:c"])
        #expect(Set(groups.ineligible.map(\.job.identityKey)) == ["manual:b", "remotive:d"])
    }

    @Test func profileIncompleteSortsEligibleByPublishedAtAndGroupsByTheModulesVerdicts() {
        let newer = MatchFixtures.job(
            identityKey: "a",
            intakeMethod: .manual,
            publishedAt: Date(timeIntervalSince1970: 200)
        )
        let older = MatchFixtures.job(
            identityKey: "b",
            publishedAt: Date(timeIntervalSince1970: 100)
        )
        let undated = MatchFixtures.job(identityKey: "c", publishedAt: nil)
        let locationMismatch = MatchFixtures.job(
            identityKey: "d",
            createdAt: Date(timeIntervalSince1970: 300)
        )

        let groups = makeGroups(
            jobs: [newer, older, undated, locationMismatch],
            verdicts: [
                "a": JobVerdict(eligibility: .eligible, isInternship: true),
                "b": JobVerdict(eligibility: .eligible, isInternship: true),
                "c": JobVerdict(eligibility: .eligible, isInternship: true),
                "d": JobVerdict(
                    eligibility: .ineligible(reason: .locationMismatch),
                    isInternship: true
                ),
            ],
            availability: .profileIncomplete
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["a", "b", "c"])
        #expect(groups.ineligible.map(\.job.identityKey) == ["d"])
        #expect(groups.ineligible.first?.eligibility == .ineligible(reason: .locationMismatch))
        #expect(groups.eligible.allSatisfy { $0.match == nil })
    }

    @Test func unavailableStillGroupsByTheModulesVerdicts() {
        let internship = MatchFixtures.job(identityKey: "intern", jobType: "internship")
        let fullTime = MatchFixtures.job(
            identityKey: "full",
            title: "iOS Engineer",
            jobType: "full_time"
        )
        let inferred = MatchFixtures.job(
            identityKey: "inferred",
            title: "iOS 开发实习生",
            jobType: nil
        )
        let unknown = MatchFixtures.job(
            identityKey: "unknown",
            title: "iOS Engineer",
            jobType: nil
        )

        let groups = makeGroups(
            jobs: [internship, fullTime, inferred, unknown],
            verdicts: [
                "intern": JobVerdict(eligibility: .eligible, isInternship: true),
                "full": JobVerdict(
                    eligibility: .ineligible(reason: .notInternship),
                    isInternship: false
                ),
                "inferred": JobVerdict(eligibility: .eligible, isInternship: true),
                "unknown": JobVerdict(eligibility: .eligible, isInternship: false),
            ],
            availability: .unavailable
        )

        #expect(Set(groups.eligible.map(\.job.identityKey)) == ["intern", "inferred", "unknown"])
        #expect(groups.ineligible.map(\.job.identityKey) == ["full"])
        #expect(groups.ineligible.first?.eligibility == .ineligible(reason: .notInternship))
    }

    @Test func missingVerdictIsNotGroupedByAGuess() {
        let job = MatchFixtures.job(identityKey: "a")
        let groups = makeGroups(
            jobs: [job],
            matches: matches([(job, MatchFixtures.result(score: 80))])
        )

        #expect(groups.eligible.isEmpty)
        #expect(groups.ineligible.isEmpty)
    }

    @Test func onlyInternshipsFiltersBothGroupsWithoutReordering() {
        let bestFullTime = MatchFixtures.job(
            identityKey: "full:best",
            jobType: "full_time"
        )
        let internHigh = MatchFixtures.job(identityKey: "intern:high")
        let internLow = MatchFixtures.job(identityKey: "intern:low")
        let fullTimeIneligible = MatchFixtures.job(
            identityKey: "full:blocked",
            title: "iOS Engineer",
            jobType: "full_time"
        )
        let internIneligible = MatchFixtures.job(
            identityKey: "intern:blocked",
            jobType: "internship"
        )

        let groups = makeGroups(
            jobs: [
                bestFullTime,
                internHigh,
                internLow,
                fullTimeIneligible,
                internIneligible,
            ],
            matches: [
                "full:best": MatchFixtures.result(score: 99),
                "intern:high": MatchFixtures.result(score: 80),
                "intern:low": MatchFixtures.result(score: 60),
                "full:blocked": MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .notInternship)
                ),
                "intern:blocked": MatchFixtures.result(
                    score: nil,
                    eligibility: .ineligible(reason: .locationMismatch)
                ),
            ],
            verdicts: [
                "full:best": JobVerdict(eligibility: .eligible, isInternship: false),
                "intern:high": JobVerdict(eligibility: .eligible, isInternship: true),
                "intern:low": JobVerdict(eligibility: .eligible, isInternship: true),
                "full:blocked": JobVerdict(
                    eligibility: .ineligible(reason: .notInternship),
                    isInternship: false
                ),
                "intern:blocked": JobVerdict(
                    eligibility: .ineligible(reason: .locationMismatch),
                    isInternship: true
                ),
            ],
            onlyInternships: true
        )

        #expect(groups.eligible.map(\.job.identityKey) == ["intern:high", "intern:low"])
        #expect(groups.ineligible.map(\.job.identityKey) == ["intern:blocked"])
    }
}
