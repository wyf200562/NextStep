import Foundation
import Observation
import os
import SwiftData

@Observable
@MainActor
final class AppContainer {
    let modelContainer: ModelContainer
    let modelContext: ModelContext
    let dateProvider: any DateProvider
    let router: AppRouter
    let applicationRepository: any ApplicationRepository
    let userProfileRepository: any UserProfileRepository
    let jobRepository: any JobRepository
    let jobSourceFactory: JobSourceFactory
    let refreshLedger: RefreshLedger

    let matchProvider: any MatchProviding

    let matchingLexicon: MatchingLexicon?

    init(
        modelContainer: ModelContainer,
        dateProvider: any DateProvider = SystemDateProvider(),
        router: AppRouter = AppRouter(),
        applicationRepository: (any ApplicationRepository)? = nil,
        userProfileRepository: (any UserProfileRepository)? = nil,
        jobRepository: (any JobRepository)? = nil,
        jobSourceFactory: JobSourceFactory? = nil,
        refreshLedger: RefreshLedger? = nil,
        matchProvider: (any MatchProviding)? = nil,
        matchingLexiconLoader: MatchingLexiconLoader = MatchingLexiconLoader()
    ) {
        self.modelContainer = modelContainer
        self.modelContext = modelContainer.mainContext
        self.dateProvider = dateProvider
        self.router = router
        self.applicationRepository = applicationRepository
            ?? SwiftDataApplicationRepository(
                context: modelContainer.mainContext,
                dateProvider: dateProvider
            )
        let resolvedProfileRepository = userProfileRepository
            ?? SwiftDataUserProfileRepository(context: modelContainer.mainContext)
        self.userProfileRepository = resolvedProfileRepository
        let resolvedFactory = jobSourceFactory ?? JobSourceFactory(
            makeRemote: { query in RemotiveJobSource(query: query) },
            makeManual: { ManualJobSource(input: $0) }
        )
        self.jobSourceFactory = resolvedFactory
        let resolvedLedger = refreshLedger ?? RefreshLedger(dateProvider: dateProvider)
        self.refreshLedger = resolvedLedger
        self.jobRepository = jobRepository ?? SwiftDataJobRepository(
            context: modelContainer.mainContext,
            dateProvider: dateProvider,
            jobSourceFactory: resolvedFactory,
            refreshLedger: resolvedLedger
        )

        let lexicon: MatchingLexicon?
        do {
            lexicon = try matchingLexiconLoader.load()
        } catch {
            lexicon = nil
            AppLogger.matching.error(
                "Matching lexicon unavailable; matching will report unavailable: \(String(describing: error), privacy: .public)"
            )
        }
        self.matchingLexicon = lexicon
        self.matchProvider = matchProvider ?? MatchService(
            profileRepository: resolvedProfileRepository,
            lexicon: lexicon
        )
    }

    func resetDemoData() throws {
        try DemoDataResetter(context: modelContext, refreshLedger: refreshLedger).reset()
    }

    static func makeDefault() throws -> AppContainer {
        let modelContainer = try ModelContainerFactory.makeContainer()
        AppLogger.app.info("Opened the on-disk SwiftData store")
        return AppContainer(modelContainer: modelContainer)
    }

    static func makeInMemory(
        dateProvider: any DateProvider = SystemDateProvider(),
        router: AppRouter = AppRouter(),
        refreshLedger: RefreshLedger? = nil
    ) throws -> AppContainer {
        let modelContainer = try ModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let ledger = refreshLedger ?? RefreshLedger(
            userDefaults: UserDefaults(suiteName: "NextStep.InMemory.\(UUID().uuidString)")!,
            dateProvider: dateProvider
        )
        return AppContainer(
            modelContainer: modelContainer,
            dateProvider: dateProvider,
            router: router,
            refreshLedger: ledger
        )
    }
}
