import Foundation

nonisolated enum ApplicationStatus: String, CaseIterable, Identifiable, Sendable {
    case wishlist = "wishlist"
    case applied = "applied"
    case oa = "oa"
    case interview = "interview"
    case offer = "offer"
    case rejected = "rejected"
    case withdrawn = "withdrawn"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .wishlist: "想投"
        case .applied: "已投"
        case .oa: "OA/笔试"
        case .interview: "面试"
        case .offer: "Offer"
        case .rejected: "已拒"
        case .withdrawn: "已撤"
        }
    }

    var isActive: Bool {
        switch self {
        case .wishlist, .applied, .oa, .interview: true
        case .offer, .rejected, .withdrawn: false
        }
    }

    var isEnded: Bool {
        switch self {
        case .rejected, .withdrawn: true
        case .wishlist, .applied, .oa, .interview, .offer: false
        }
    }
}
