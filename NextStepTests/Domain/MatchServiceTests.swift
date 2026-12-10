import Foundation
import Testing
@testable import NextStep

@Suite("MatchService")
struct MatchServiceTests {
    @Test func unmetGateReportsProfileIncompleteWithNoResults() throws {
        let repository = Fixtures.repository(
            profile: Fixtures.profile(skills: ["Swift", "SwiftUI"])
        )
        let service = try Fixtures.service(repository: repository)

        let evaluation = service.evaluate(jobs: [Fixtures.job(title: "iOS Intern")])

        #expect(evaluation.availability == .profileIncomplete)
        #expect(evaluation.results.isEmpty)
        #expect(repository.fetchCount == 1)
    }

    @Test func everyUnknownSkillLeavesTheGateUnmet() throws {
        let service = try Fixtures.service(
            profile: Fixtures.profile(skills: ["Swift", "SwiftUI", "UnknownSkill"])
        )

        let evaluation = service.evaluate(jobs: [Fixtures.job(title: "iOS Intern")])

        #expect(evaluation.availability == .profileIncomplete)
    }

    @Test func aMissingTargetRoleLeavesTheGateUnmet() throws {
        let service = try Fixtures.service(
            profile: Fixtures.profile(
                skills: ["Swift", "SwiftUI", "UIKit"],
                targetRoles: ["   "]
            )
        )

        let evaluation = service.evaluate(jobs: [Fixtures.job(title: "iOS Intern")])

        #expect(evaluation.availability == .profileIncomplete)
    }

    @Test func aMetGateReportsReadyAndCarriesCanonicalSkills() throws {
        let service = try Fixtures.service(
            profile: Fixtures.profile(skills: ["Swift", "SwiftUI", "UIKit"])
        )
        let job = Fixtures.job(title: "iOS Intern", description: "SwiftUI")

        let evaluation = service.evaluate(jobs: [job])

        #expect(evaluation.availability == .ready)
        let result = try #require(evaluation.results[job.identityKey])
        #expect(result.matchedSkills.map(\.name) == ["SwiftUI"])
        #expect(result.missingSkills.isEmpty)
        #expect(result.confidence == .high)
    }

    @Test func evaluateKeysResultsByIdentityKey() throws {
        let service = try Fixtures.service(
            profile: Fixtures.profile(skills: ["Swift", "SwiftUI", "UIKit"])
        )
        let jobs = [
            Fixtures.job(identityKey: "manual:a", title: "Swift Intern", description: "Swift"),
            Fixtures.job(identityKey: "remotive:9", title: "Android Intern", description: "Combine"),
        ]

        let evaluation = service.evaluate(jobs: jobs)

        #expect(evaluation.availability == .ready)
        #expect(Set(evaluation.results.keys) == ["manual:a", "remotive:9"])
        #expect(evaluation.results["manual:a"]?.matchedSkills.map(\.id) == ["swift"])
        #expect(evaluation.results["remotive:9"]?.matchedSkills.isEmpty == true)
    }

    @Test func evaluateReadsTheProfileOncePerCall() throws {
        let repository = Fixtures.repository(
            profile: Fixtures.profile(skills: ["Swift", "SwiftUI", "UIKit"])
        )
        let service = try Fixtures.service(repository: repository)

        _ = service.evaluate(jobs: [
            Fixtures.job(identityKey: "manual:a", title: "iOS Intern", description: "Swift"),
            Fixtures.job(identityKey: "manual:b", title: "iOS Intern", description: "SwiftUI"),
        ])

        #expect(repository.fetchCount == 1)
    }

    @Test func aMissingLexiconReportsUnavailableWithoutReadingTheProfile() throws {
        let repository = Fixtures.repository(
            profile: Fixtures.profile(skills: ["Swift", "SwiftUI", "UIKit"])
        )
        let service = MatchService(profileRepository: repository, lexicon: nil)

        let evaluation = service.evaluate(jobs: [Fixtures.job(title: "iOS Intern")])

        #expect(evaluation.availability == .unavailable)
        #expect(evaluation.results.isEmpty)
        #expect(repository.fetchCount == 0)
    }

    @Test func aFailedProfileReadReportsUnavailableInsteadOfThrowing() throws {
        let repository = Fixtures.repository(profile: Fixtures.profile(skills: []))
        repository.fetchError = RepositoryError.loadFailed
        let service = try Fixtures.service(repository: repository)

        let evaluation = service.evaluate(jobs: [Fixtures.job(title: "iOS Intern")])

        #expect(evaluation.availability == .unavailable)
        #expect(evaluation.results.isEmpty)
    }

    @Test func eligibilityGroupsByJobTypeAndLocationWhenTheLexiconIsAvailable() throws {
        let repository = Fixtures.repository(
            profile: Fixtures.profile(
                skills: ["Swift"],
                preferredLocations: ["Shanghai"],
                timeZoneIdentifier: "Asia/Shanghai"
            )
        )
        let service = try Fixtures.service(repository: repository)
        let jobs = [
            Fixtures.job(
                identityKey: "manual:full-time",
                title: "iOS Engineer",
                jobType: "full_time",
                location: "Remote"
            ),
            Fixtures.job(
                identityKey: "manual:europe",
                title: "iOS Intern",
                jobType: "internship",
                location: "Europe"
            ),
            Fixtures.job(
                identityKey: "manual:remote",
                title: "iOS Intern",
                jobType: "internship",
                location: "Remote"
            ),
        ]

        let verdicts = service.eligibility(jobs: jobs)

        #expect(
            verdicts["manual:full-time"]
                == JobVerdict(eligibility: .ineligible(reason: .notInternship), isInternship: false)
        )
        #expect(
            verdicts["manual:europe"]
                == JobVerdict(eligibility: .ineligible(reason: .locationMismatch), isInternship: true)
        )
        #expect(
            verdicts["manual:remote"]
                == JobVerdict(eligibility: .eligible, isInternship: true)
        )
        #expect(repository.fetchCount == 1)
    }

    @Test func eligibilityInfersInternshipFromTheTitleWhenTheTypeIsUnknown() throws {
        let service = try Fixtures.service(
            profile: Fixtures.profile(skills: ["Swift"])
        )
        let jobs = [
            Fixtures.job(identityKey: "manual:inferred", title: "iOS 开发实习生", jobType: nil),
            Fixtures.job(identityKey: "manual:other", title: "iOS Engineer", jobType: nil),
        ]

        let verdicts = service.eligibility(jobs: jobs)

        #expect(verdicts["manual:inferred"]?.isInternship == true)
        #expect(verdicts["manual:other"]?.isInternship == false)
        #expect(verdicts["manual:inferred"]?.eligibility == .eligible)
    }

    @Test func anUnclassifiedStoredJobTypeStaysEligibleAsUnknown() throws {
        let service = try Fixtures.service(
            profile: Fixtures.profile(skills: ["Swift"])
        )
        let job = Fixtures.job(
            identityKey: "manual:temporary",
            title: "iOS Engineer",
            jobType: "temporary"
        )

        let verdict = try #require(service.eligibility(jobs: [job])[job.identityKey])

        #expect(job.jobType == nil)
        #expect(verdict == JobVerdict(eligibility: .eligible, isInternship: false))
    }

    @Test func aMissingLexiconDegradesEligibilityToTheJobTypeRule() throws {
        let repository = Fixtures.repository(
            profile: Fixtures.profile(
                skills: ["Swift"],
                preferredLocations: ["Shanghai"],
                timeZoneIdentifier: "Asia/Shanghai"
            )
        )
        let service = MatchService(profileRepository: repository, lexicon: nil)
        let jobs = [
            Fixtures.job(
                identityKey: "manual:europe",
                title: "iOS Intern",
                jobType: "internship",
                location: "Europe"
            ),
            Fixtures.job(
                identityKey: "manual:full-time",
                title: "iOS Engineer",
                jobType: "full_time",
                location: "Remote"
            ),
        ]

        let verdicts = service.eligibility(jobs: jobs)

        #expect(verdicts["manual:europe"]?.eligibility == .eligible)
        #expect(
            verdicts["manual:full-time"]?.eligibility
                == .ineligible(reason: .notInternship)
        )
        #expect(repository.fetchCount == 0)
    }

    @Test func aFailedProfileReadDegradesEligibilityToTheJobTypeRule() throws {
        let repository = Fixtures.repository(profile: Fixtures.profile(skills: []))
        repository.fetchError = RepositoryError.loadFailed
        let service = try Fixtures.service(repository: repository)
        let job = Fixtures.job(
            identityKey: "manual:europe",
            title: "iOS Intern",
            jobType: "internship",
            location: "Europe"
        )

        let verdicts = service.eligibility(jobs: [job])

        #expect(verdicts[job.identityKey]?.eligibility == .eligible)
        #expect(verdicts[job.identityKey]?.isInternship == true)
    }

    @Test func eligibilityReadsTheProfileOncePerCall() throws {
        let repository = Fixtures.repository(
            profile: Fixtures.profile(skills: ["Swift"])
        )
        let service = try Fixtures.service(repository: repository)

        _ = service.eligibility(jobs: [Fixtures.job(identityKey: "manual:a", title: "iOS Intern")])

        #expect(repository.fetchCount == 1)
    }

    @Test func profileGateStatusCountsResolvableSkillsAndTrimsTargetRoles() throws {
        let service = try Fixtures.service(profile: Fixtures.profile(skills: ["Swift"]))

        let empty = try #require(
            service.profileGateStatus(skills: [], targetRoles: [])
        )
        #expect(empty.remainingResolvableSkills == 3)
        #expect(empty.hasTargetRole == false)

        let partial = try #require(
            service.profileGateStatus(
                skills: ["Swift", "UnknownSkill", "  SWIFT "],
                targetRoles: ["   "]
            )
        )
        #expect(partial.remainingResolvableSkills == 2)
        #expect(partial.hasTargetRole == false)

        let ready = try #require(
            service.profileGateStatus(
                skills: ["Swift", "SwiftUI", "UIKit"],
                targetRoles: ["iOS 开发实习"]
            )
        )
        #expect(ready.remainingResolvableSkills == 0)
        #expect(ready.hasTargetRole)
    }

    @Test func profileGateStatusIsNilWithoutALexicon() {
        let repository = Fixtures.repository(profile: Fixtures.profile(skills: []))
        let service = MatchService(profileRepository: repository, lexicon: nil)

        #expect(service.profileGateStatus(skills: ["Swift"], targetRoles: ["iOS"]) == nil)
    }

    // MARK: - Fixtures

    @MainActor
    private final class StubUserProfileRepository: UserProfileRepository {
        let profile: UserProfile
        var fetchError: (any Error)?
        private(set) var fetchCount = 0

        init(profile: UserProfile) {
            self.profile = profile
        }

        func fetchOrCreateProfile() throws -> UserProfile {
            fetchCount += 1
            if let fetchError { throw fetchError }
            return profile
        }

        func save(_ profile: UserProfile) throws {}
    }

    @MainActor
    private enum Fixtures {
        static func repository(profile: UserProfile) -> StubUserProfileRepository {
            StubUserProfileRepository(profile: profile)
        }

        static func service(profile: UserProfile) throws -> MatchService {
            try service(repository: repository(profile: profile))
        }

        static func service(repository: StubUserProfileRepository) throws -> MatchService {
            MatchService(profileRepository: repository, lexicon: try lexicon())
        }

        static func lexicon() throws -> MatchingLexicon {
            try MatchingLexiconLoader.makeLexicon(
                skillLexiconData: Data(skillJSON.utf8),
                roleDirectionData: Data(directionJSON.utf8),
                locationData: Data(locationJSON.utf8)
            )
        }

        static func profile(
            skills: [String],
            targetRoles: [String] = ["iOS 开发实习"],
            preferredLocations: [String] = [],
            timeZoneIdentifier: String? = nil
        ) -> UserProfile {
            UserProfile(
                skills: skills,
                targetRoles: targetRoles,
                preferredLocations: preferredLocations,
                timeZoneIdentifier: timeZoneIdentifier
            )
        }

        static func job(
            identityKey: String = "manual:test",
            title: String,
            description: String = "Build great products.",
            jobType: String? = "internship",
            location: String? = "Remote"
        ) -> JobPosting {
            JobPosting(
                identityKey: identityKey,
                title: title,
                companyName: "Acme",
                intakeMethod: .manual,
                descriptionPlainText: description,
                createdAt: Date(timeIntervalSince1970: 0),
                location: location,
                jobTypeRaw: jobType,
                tags: []
            )
        }

        static let skillJSON = """
        [
          {"id":"swift","name":"Swift","aliases":["swift"],"category":"语言"},
          {"id":"swiftui","name":"SwiftUI","aliases":["swiftui"],"category":"UI"},
          {"id":"uikit","name":"UIKit","aliases":["uikit"],"category":"UI"},
          {"id":"combine","name":"Combine","aliases":["combine"],"category":"并发"}
        ]
        """

        static let directionJSON = """
        [
          {"id":"ios","name":"iOS / Mobile","aliases":["ios","mobile"]},
          {"id":"android","name":"Android","aliases":["android","安卓"]}
        ]
        """

        static let locationJSON = """
        [
          {"id":"remote","name":"Remote","aliases":["remote","远程"]},
          {"id":"asia","name":"Asia","aliases":["asia","亚洲"]},
          {"id":"china","name":"China","aliases":["china","中国","shanghai","上海"],"parent":"asia"},
          {"id":"europe","name":"Europe","aliases":["europe","欧洲"]}
        ]
        """
    }
}
