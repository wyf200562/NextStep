import Foundation
import SwiftData
import Testing
@testable import NextStep

@Suite("AppContainer")
struct AppContainerTests {
    @MainActor
    private final class StubMatchProvider: MatchProviding {
        func evaluate(jobs: [JobPosting]) -> MatchEvaluation {
            MatchEvaluation(availability: .unavailable, results: [:])
        }

        func eligibility(jobs: [JobPosting]) -> [String: JobVerdict] { [:] }

        func profileGateStatus(skills: [String], targetRoles: [String]) -> ProfileGateStatus? {
            nil
        }
    }

    @Test func wiresInjectedContainerDateProviderRouterAndRepositories() throws {
        let modelContainer = try ModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let fixedNow = Date(timeIntervalSince1970: 1_700_000_000)
        let router = AppRouter(selectedTab: .applications)

        let container = AppContainer(
            modelContainer: modelContainer,
            dateProvider: FixedDateProvider(now: fixedNow),
            router: router
        )

        #expect(container.modelContainer === modelContainer)
        #expect(container.modelContext === modelContainer.mainContext)
        #expect(container.dateProvider.now == fixedNow)
        #expect(container.router === router)
        #expect(container.router.selectedTab == .applications)
        #expect(container.jobSourceFactory.makeManual(
            ManualJobInput(title: "iOS Intern", companyName: "Acme", descriptionPlainText: "JD")
        ).intakeMethod == .manual)
        let remoteSource = container.jobSourceFactory.makeRemote(JobQuery())
        #expect(remoteSource is RemotiveJobSource)
        #expect(remoteSource.intakeMethod == .remotive)
        #expect(container.jobRepository is SwiftDataJobRepository)
        #expect(container.matchProvider is MatchService)
    }

    @Test func defaultJobRepositoryReadsTheInjectedRefreshLedger() throws {
        let modelContainer = try ModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let suiteName = "NextStepTests.AppContainer.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let ledger = RefreshLedger(
            userDefaults: defaults,
            dateProvider: FixedDateProvider(now: now)
        )
        ledger.recordSuccess(for: .remotive)

        let container = AppContainer(
            modelContainer: modelContainer,
            dateProvider: FixedDateProvider(now: now),
            refreshLedger: ledger
        )

        #expect(container.refreshLedger === ledger)
        #expect(container.jobRepository.lastRefreshAt(for: .remotive) == now)
    }

    @Test func defaultContainerWiresMatchServiceFromBundledLexicons() throws {
        let modelContainer = try ModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let container = AppContainer(modelContainer: modelContainer)

        #expect(container.matchProvider is MatchService)
        #expect(container.matchingLexicon != nil)
    }

    @Test func injectedMatchProviderIsPreserved() throws {
        let modelContainer = try ModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let provider = StubMatchProvider()

        let container = AppContainer(modelContainer: modelContainer, matchProvider: provider)

        #expect(container.matchProvider === provider)
    }

    @Test func matchingStaysWiredButSelfReportsUnavailableWhenTheLexiconCannotLoad() throws {
        let modelContainer = try ModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let loader = MatchingLexiconLoader(
            skillLexiconURL: nil,
            roleDirectionURL: nil,
            locationURL: nil
        )

        let container = AppContainer(
            modelContainer: modelContainer,
            matchingLexiconLoader: loader
        )

        #expect(container.matchProvider is MatchService)
        #expect(container.matchingLexicon == nil)
        let evaluation = container.matchProvider.evaluate(jobs: [])
        #expect(evaluation.availability == .unavailable)
        #expect(evaluation.results.isEmpty)
    }

    @Test func inMemoryContainerProvidesWorkingProfileRepository() throws {
        let container = try AppContainer.makeInMemory()

        let profile = try container.userProfileRepository.fetchOrCreateProfile()

        #expect(profile.timeZoneIdentifier == TimeZone.current.identifier)
    }

    @Test func inMemoryContainerProvidesWorkingApplicationRepository() throws {
        let container = try AppContainer.makeInMemory()

        #expect(try container.applicationRepository.allApplications().isEmpty)
    }

    @Test func inMemoryContainerProvidesJobRepositoryReadingTheCache() throws {
        let container = try AppContainer.makeInMemory()

        #expect(try container.jobRepository.cachedJobs().isEmpty)
        #expect(container.jobRepository.lastRefreshAt(for: .remotive) == nil)
    }

    @Test func inMemoryContainersDoNotShareRefreshLedgerState() throws {
        let first = try AppContainer.makeInMemory()
        let second = try AppContainer.makeInMemory()

        first.refreshLedger.recordSuccess(for: .remotive)

        #expect(first.jobRepository.lastRefreshAt(for: .remotive) != nil)
        #expect(second.jobRepository.lastRefreshAt(for: .remotive) == nil)
    }
}
