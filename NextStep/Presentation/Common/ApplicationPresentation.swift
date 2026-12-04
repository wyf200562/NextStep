import Foundation

struct ApplicationNode: Equatable {
    let date: Date
    let title: String
    let isOverdue: Bool
}

enum ApplicationNodeCopy {
    static let overdueText = "已过"

    static func node(for application: Application, now: Date) -> ApplicationNode? {
        guard let deadline = application.deadline, !application.status.isEnded else { return nil }
        return ApplicationNode(
            date: deadline,
            title: title(forNodeAt: deadline, of: application),
            isOverdue: ApplicationDeadlineWindow.isOverdue(application, now: now)
        )
    }

    /// Never reads `status` — it goes stale and would turn staleness into a wrong sentence.
    /// A round's `result` is never filtered either: a finished round still names the node.
    static func title(forNodeAt instant: Date, of application: Application) -> String {
        guard let round = round(at: instant, of: application) else { return "截止" }
        return title(forRound: round)
    }

    static func title(forRound round: InterviewRound) -> String {
        guard let label = round.label, !label.isEmpty else { return "面试" }
        return label
    }

    /// Several rounds can share the instant; the lowest id wins, so the answer never depends on
    /// the collection's order.
    static func round(at instant: Date, of application: Application) -> InterviewRound? {
        application.interviewRounds
            .filter { $0.scheduledAt == instant }
            .min { $0.id.uuidString < $1.id.uuidString }
    }
}

nonisolated enum ApplicationListFilter: String, CaseIterable, Identifiable, Hashable {
    case all = "all"
    case active = "active"
    case upcoming = "upcoming"
    case offer = "offer"
    case ended = "ended"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all: "全部"
        case .active: "进行中"
        case .upcoming: "接下来 \(ApplicationDeadlineWindow.upcomingDayCount) 天"
        case .offer: "Offer"
        case .ended: "已结束"
        }
    }
}
