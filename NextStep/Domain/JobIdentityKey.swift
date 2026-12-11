import Foundation

nonisolated enum JobIdentityKey {
    static func remotive(externalID: String) -> String {
        "remotive:\(externalID)"
    }

    static func manual(id: UUID = UUID()) -> String {
        "manual:\(id.uuidString.lowercased())"
    }
}
