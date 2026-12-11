import Foundation

nonisolated enum RefreshOutcome {
    case refreshed(added: Int, updated: Int)
    case skipped(reason: SkipReason)
    case failed(error: any Error, cachedCount: Int)

    nonisolated enum SkipReason: String, Sendable {
        case fresh
        case quotaExhausted
        case tooSoon
    }
}
