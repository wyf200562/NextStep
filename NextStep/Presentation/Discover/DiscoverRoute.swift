import Foundation

nonisolated enum DiscoverRoute: Hashable {
    case jobDetail(jobID: UUID)
    case manualImport
}
