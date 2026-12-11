import Foundation
import Observation

@Observable
@MainActor
final class AppRouter {
    nonisolated enum Route: Equatable {
        case applicationDetail(applicationID: UUID)
        case applicationsList(filter: ApplicationListFilter)
        case discover
        case profile
    }

    var selectedTab: AppTab
    private(set) var pendingRoute: Route?

    init(selectedTab: AppTab = .overview, pendingRoute: Route? = nil) {
        self.selectedTab = selectedTab
        self.pendingRoute = pendingRoute
    }

    func openApplication(_ applicationID: UUID) {
        selectedTab = .applications
        pendingRoute = .applicationDetail(applicationID: applicationID)
    }

    func openApplications(filter: ApplicationListFilter) {
        selectedTab = .applications
        pendingRoute = .applicationsList(filter: filter)
    }

    func openDiscover() {
        selectedTab = .discover
        pendingRoute = .discover
    }

    func openProfile() {
        selectedTab = .profile
        pendingRoute = .profile
    }

    func takePendingRoute(for tab: AppTab) -> Route? {
        guard let pendingRoute, pendingRoute.targetTab == tab else { return nil }
        self.pendingRoute = nil
        return pendingRoute
    }
}

extension AppRouter.Route {
    var targetTab: AppTab {
        switch self {
        case .applicationDetail, .applicationsList: .applications
        case .discover: .discover
        case .profile: .profile
        }
    }
}
