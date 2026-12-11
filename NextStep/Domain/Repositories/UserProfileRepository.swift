import Foundation

@MainActor
protocol UserProfileRepository: AnyObject {
    func fetchOrCreateProfile() throws -> UserProfile
    func save(_ profile: UserProfile) throws
}
