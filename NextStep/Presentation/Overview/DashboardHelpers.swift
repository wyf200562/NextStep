import Foundation
import SwiftUI
import UIKit

/// What the board is made of: the derived `DashboardSnapshot` and the pure builder that produces it,
/// the board's own date copy, and the hand-written preview fixture. No view lives here — the rows are
/// in `DashboardComponents.swift`.

/// One upcoming node on the overview.
///
/// Events are derived values: nothing here is persisted. Only the deadline produces an event
/// (ADR-0005), at most one per application. Past events do not enter the agenda; the overview
/// reports them as a count instead.
struct DashboardEvent: Identifiable {
    let id: String
    let application: Application
    let date: Date

    var applicationID: UUID { application.id }

    /// The node's name, from the shared copy: a round on the instant supplies its label,
    /// otherwise 「截止」.
    var title: String {
        ApplicationNodeCopy.title(forNodeAt: date, of: application)
    }
}

/// The derived, read-only overview: today's and the next seven days' nodes, progress counts, the
/// overdue count, and the most recently updated applications. `now` and `calendar` are injected to
/// keep the windows deterministic in tests.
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

/// Pure dashboard derivation over all applications. No ViewModel, ModelContext, or I/O.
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

    /// Latest modification first; equal instants order by application id ascending.
    private static func recentOrder(_ lhs: Application, _ rhs: Application) -> Bool {
        if lhs.lastModifiedAt != rhs.lastModifiedAt {
            return lhs.lastModifiedAt > rhs.lastModifiedAt
        }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    /// Time ascending; equal instants order by application id, matching the applications list.
    private static func eventOrder(_ lhs: DashboardEvent, _ rhs: DashboardEvent) -> Bool {
        if lhs.date != rhs.date {
            return lhs.date < rhs.date
        }
        return lhs.applicationID.uuidString < rhs.applicationID.uuidString
    }
}

// MARK: - Preview

/// The board's preview fixture, written by hand: five applications, the snapshot that renders them,
/// and an in-memory container for the router and the clock. Hand-built rather than derived, so the
/// preview shows what the board does with given values — and does not move when derivation changes.
private func dashboardPreviewFixture() -> (snapshot: DashboardSnapshot, container: AppContainer) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    func instant(day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
    }

    // 今天 14:00 一面 · 后天 09:00 二面 · 昨天已过 · 一个 offer · 一个没有节点的想投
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

    // A round on the node's instant names it, the same way the app does it.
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
        // 进行中 = 已投两个 + 面试一个 + 想投一个；offer 不计入 active。议程两条；已过一条。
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

    // Same chrome as `OverviewView` (horizontal 20, top 8, bottom 28, grouped background), so the
    // preview shows the spacing the page actually ships.
    ScrollView {
        DashboardView(snapshot: fixture.snapshot)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .environment(fixture.container)
}
