import Foundation

nonisolated struct ApplicationTransitionError: Error, Equatable, Sendable {
    let from: ApplicationStatus
    let to: ApplicationStatus

    var message: String {
        "当前状态不能这样变更"
    }
}

/// The single home of the legal-change table; `changeStatus` and the status-change sheet both
/// consume it, so the table is never duplicated outside this type.
nonisolated enum ApplicationStateMachine {
    private struct Transition: Hashable {
        let from: ApplicationStatus
        let to: ApplicationStatus
    }

    /// The spec §2 table's normal moves.
    private static let normalTransitions: [ApplicationStatus: Set<ApplicationStatus>] = [
        .wishlist: [.applied, .withdrawn],
        .applied: [.wishlist, .oa, .interview, .offer, .rejected, .withdrawn],
        .oa: [.wishlist, .applied, .interview, .offer, .rejected, .withdrawn],
        .interview: [.wishlist, .applied, .oa, .offer, .rejected, .withdrawn],
        .offer: [],
        .rejected: [],
        .withdrawn: [],
    ]

    private static let reopenTransitions: [ApplicationStatus: Set<ApplicationStatus>] = [
        .wishlist: [],
        .applied: [],
        .oa: [],
        .interview: [],
        .offer: [],
        .rejected: [.applied, .oa, .interview, .offer],
        .withdrawn: [.wishlist, .applied, .oa, .interview, .offer],
    ]

    /// Backward moves between active states that require a second confirmation.
    private static let backwardActiveTransitions: Set<Transition> = [
        Transition(from: .applied, to: .wishlist),
        Transition(from: .oa, to: .wishlist),
        Transition(from: .oa, to: .applied),
        Transition(from: .interview, to: .wishlist),
        Transition(from: .interview, to: .applied),
        Transition(from: .interview, to: .oa),
    ]

    static func allowedTransitions(from status: ApplicationStatus) -> [ApplicationStatus] {
        let normal = normalTransitions[status, default: []]
        let reopen = reopenTransitions[status, default: []]
        return ApplicationStatus.allCases.filter { normal.contains($0) || reopen.contains($0) }
    }

    static func reopenTargets(from status: ApplicationStatus) -> [ApplicationStatus] {
        let reopen = reopenTransitions[status, default: []]
        return ApplicationStatus.allCases.filter { reopen.contains($0) }
    }

    static func isValidTransition(from: ApplicationStatus, to: ApplicationStatus) -> Bool {
        normalTransitions[from, default: []].contains(to)
            || reopenTransitions[from, default: []].contains(to)
    }

    static func requiresConfirmation(from: ApplicationStatus, to: ApplicationStatus) -> Bool {
        guard isValidTransition(from: from, to: to) else { return false }
        if reopenTransitions[from, default: []].contains(to) { return true }
        return backwardActiveTransitions.contains(Transition(from: from, to: to))
    }
}
