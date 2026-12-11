import SwiftUI

struct DiscoverTabView: View {
    @Environment(AppContainer.self) private var container
    @State private var path: [DiscoverRoute] = []

    var body: some View {
        @Bindable var router = container.router
        NavigationStack(path: $path) {
            DiscoverView(container: container)
                .navigationDestination(for: DiscoverRoute.self) { route in
                    switch route {
                    case .jobDetail(let jobID):
                        JobDetailView(container: container, jobID: jobID)
                    case .manualImport:
                        ManualImportView { jobID in
                            path = [.jobDetail(jobID: jobID)]
                        }
                    }
                }
        }
        .onChange(of: router.pendingRoute, initial: true) { _, _ in
            _ = container.router.takePendingRoute(for: .discover)
        }
    }
}
