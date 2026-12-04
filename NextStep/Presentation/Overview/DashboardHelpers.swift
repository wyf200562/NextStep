import Foundation
import SwiftUI
import UIKit

/// One upcoming node on the overview. Derived, never persisted; the deadline produces at most one
/// event per application (ADR-0005).
struct DashboardEvent: Identifiable {
    let id: String
    let application: Application
    let date: Date

    var applicationID: UUID { application.id }

    var title: String {
        ApplicationNodeCopy.title(forNodeAt: date, of: application)
    }
}

struct DashboardSnapshot {
    let todayEvents: [DashboardEvent]
    let upcomingEvents: [DashboardEvent]
    let activeCount: Int
    let upcomingCount: Int
    let overdueCount: Int
    let offerCount: Int
    let recentApplications: [Application]

    var hasEvents: Bool { !todayEvents.isEmpty || !upcomingEvents.isEmpty }
}

enum DashboardBuilder {
    static func snapshot(
        applications: [Application],
        now: Date,
        calendar: Calendar
    ) -> DashboardSnapshot {
        let todayStart = calendar.startOfDay(for: now)
        guard let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart) else {
            return DashboardSnapshot(
                todayEvents: [],
                upcomingEvents: [],
                activeCount: 0,
                upcomingCount: 0,
                overdueCount: 0,
                offerCount: 0,
                recentApplications: []
            )
        }

        var events: [DashboardEvent] = []
        for application in applications
        where ApplicationDeadlineWindow.isWithinUpcomingWeek(application, now: now, calendar: calendar) {
            guard let deadline = application.deadline else { continue }
            events.append(DashboardEvent(
                id: "deadline-\(application.id.uuidString)",
                application: application,
                date: deadline
            ))
        }

        events.sort(by: eventOrder)

        return DashboardSnapshot(
            todayEvents: events.filter { $0.date < tomorrowStart },
            upcomingEvents: events.filter { $0.date >= tomorrowStart },
            activeCount: applications.filter { $0.status.isActive }.count,
            // The agenda above already applied this predicate once; counting the events keeps the
            // number and the rows from ever disagreeing.
            upcomingCount: events.count,
            overdueCount: applications.filter {
                ApplicationDeadlineWindow.isOverdue($0, now: now)
            }.count,
            offerCount: applications.filter { $0.status == .offer }.count,
            recentApplications: Array(applications.sorted(by: recentOrder).prefix(5))
        )
    }

    private static func recentOrder(_ lhs: Application, _ rhs: Application) -> Bool {
        if lhs.lastModifiedAt != rhs.lastModifiedAt {
            return lhs.lastModifiedAt > rhs.lastModifiedAt
        }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    /// Equal instants order by application id, matching the applications list.
    private static func eventOrder(_ lhs: DashboardEvent, _ rhs: DashboardEvent) -> Bool {
        if lhs.date != rhs.date {
            return lhs.date < rhs.date
        }
        return lhs.applicationID.uuidString < rhs.applicationID.uuidString
    }
}

// MARK: - Preview

/// Hand-built rather than derived, so the preview shows what the board does with given values —
/// and does not move when derivation changes.
private func dashboardPreviewFixture() -> (snapshot: DashboardSnapshot, container: AppContainer) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    func instant(day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
    }

    let today = Application(
        companyName: "字节跳动",
        roleTitle: "iOS 工程师",
        status: .applied,
        createdAt: instant(day: 9, hour: 8),
        deadline: instant(day: 9, hour: 14)
    )
    let later = Application(
        companyName: "小红书",
        roleTitle: "客户端开发",
        status: .interview,
        createdAt: instant(day: 9, hour: 8),
        deadline: instant(day: 11, hour: 9)
    )
    let overdue = Application(
        companyName: "蔚来",
        roleTitle: "iOS 工程师",
        status: .applied,
        createdAt: instant(day: 9, hour: 8),
        deadline: instant(day: 8, hour: 9)
    )
    let offer = Application(
        companyName: "美团",
        roleTitle: "客户端开发",
        status: .offer,
        createdAt: instant(day: 9, hour: 8)
    )
    let wishlist = Application(
        companyName: "拼多多",
        roleTitle: "iOS 工程师",
        status: .wishlist,
        createdAt: instant(day: 9, hour: 8)
    )

    today.interviewRounds = [InterviewRound(
        scheduledAt: instant(day: 9, hour: 14),
        format: .video,
        label: "一面"
    )]
    later.interviewRounds = [InterviewRound(
        scheduledAt: instant(day: 11, hour: 9),
        format: .onsite,
        label: "二面"
    )]

    let snapshot = DashboardSnapshot(
        todayEvents: [DashboardEvent(
            id: "deadline-\(today.id.uuidString)",
            application: today,
            date: instant(day: 9, hour: 14)
        )],
        upcomingEvents: [DashboardEvent(
            id: "deadline-\(later.id.uuidString)",
            application: later,
            date: instant(day: 11, hour: 9)
        )],
        activeCount: 4,
        upcomingCount: 2,
        overdueCount: 1,
        offerCount: 1,
        recentApplications: [today, later, overdue, offer, wishlist]
    )

    guard let container = try? AppContainer.makeInMemory(
        dateProvider: FixedDateProvider(now: instant(day: 9, hour: 10), calendar: calendar)
    ) else {
        fatalError("预览容器创建失败")
    }
    return (snapshot, container)
}

#Preview("看板 · 有节点") {
    let fixture = dashboardPreviewFixture()

    // Same chrome as `OverviewView`, so the preview shows the spacing the page actually ships.
    ScrollView {
        DashboardView(snapshot: fixture.snapshot)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .environment(fixture.container)
}
