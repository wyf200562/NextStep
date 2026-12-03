import Foundation

/// Typed persistence failures surfaced by the Data layer.
nonisolated enum RepositoryError: Error, Equatable, Sendable {
    /// The operation is not implemented in this scaffolding slice yet.
    case unavailable
    case loadFailed
    case saveFailed
    case deleteFailed

    /// The user-facing Chinese copy for this failure. Raw error text is never shown.
    var message: String {
        switch self {
        case .unavailable: "此功能暂不可用"
        case .loadFailed: "加载失败，请稍后重试"
        case .saveFailed: "保存失败，请重试"
        case .deleteFailed: "删除失败，请重试"
        }
    }

    /// The single mapping from any error to the user-facing Chinese copy.
    ///
    /// ViewModels share this so `.loadFailed`, `.saveFailed`, `.deleteFailed`, and `.unavailable`
    /// always read the same; raw error text is never shown. `fallback` is returned for any error
    /// that is not a `RepositoryError`.
    static func message(for error: any Error, fallback: String) -> String {
        (error as? RepositoryError)?.message ?? fallback
    }
}
