import Foundation

/// The five read-only filters for the applications list.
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
        // Reads the window's own count. It said 7 by hand before, so changing the window would
        // have left the label lying.
        case .upcoming: "接下来 \(ApplicationDeadlineWindow.upcomingDayCount) 天"
        case .offer: "Offer"
        case .ended: "已结束"
        }
    }
}
