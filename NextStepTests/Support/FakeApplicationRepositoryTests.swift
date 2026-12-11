import Foundation
import Testing
@testable import NextStep

@Suite("FakeApplicationRepository")
@MainActor
struct FakeApplicationRepositoryTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)))
    }

    private var draft: ApplicationDraft {
        ApplicationDraft(
            companyName: "星尘科技",
            roleTitle: "iOS 开发实习生",
            jobURL: nil,
            location: nil,
            notes: nil,
            deadline: nil
        )
    }

    @Test("a nil statusDate stamps the injected clock's now, the rule the repository stamps by")
    func nilStatusDateStampsTheInjectedClock() throws {
        let now = try date(2026, 11, 9, 10)
        let fake = FakeApplicationRepository(
            dateProvider: FixedDateProvider(now: now, calendar: calendar)
        )

        let application = try fake.createApplication(
            draft,
            initialStatus: .wishlist,
            statusDate: nil,
            jobPosting: nil
        )

        #expect(application.createdAt == now)
        #expect(application.lastModifiedAt == now)
    }

    @Test("an explicit statusDate is the stamp")
    func explicitStatusDateIsTheStamp() throws {
        let now = try date(2026, 11, 9, 10)
        let statusDate = try date(2026, 10, 1, 9)
        let fake = FakeApplicationRepository(
            dateProvider: FixedDateProvider(now: now, calendar: calendar)
        )

        let application = try fake.createApplication(
            draft,
            initialStatus: .applied,
            statusDate: statusDate,
            jobPosting: nil
        )

        #expect(application.createdAt == statusDate)
        #expect(application.lastModifiedAt == statusDate)
    }
}
