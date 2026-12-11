import Foundation

nonisolated enum RepositoryError: Error, Equatable, Sendable {
    case unavailable
    case loadFailed
    case saveFailed
    case deleteFailed

    var message: String {
        switch self {
        case .unavailable: "此功能暂不可用"
        case .loadFailed: "加载失败，请稍后重试"
        case .saveFailed: "保存失败，请重试"
        case .deleteFailed: "删除失败，请重试"
        }
    }

    static func message(for error: any Error, fallback: String) -> String {
        (error as? RepositoryError)?.message ?? fallback
    }
}
