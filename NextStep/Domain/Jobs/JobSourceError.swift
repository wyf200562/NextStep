import Foundation

nonisolated enum JobSourceError: Error, Equatable, Sendable {
    case invalidInput
    case offline
    case timedOut
    case rateLimited
    case server(Int)
    case decoding

    var message: String {
        switch self {
        case .invalidInput: "请检查必填项"
        case .offline: "网络不可用，请检查连接"
        case .timedOut: "请求超时，请稍后重试"
        case .rateLimited: "请求过于频繁，请稍后再试"
        case .server(let code): "服务器暂时不可用（HTTP \(code)）"
        case .decoding: "数据格式暂时无法识别"
        }
    }

    static func message(for error: any Error, fallback: String) -> String {
        (error as? JobSourceError)?.message ?? fallback
    }
}
