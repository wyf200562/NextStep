import SwiftData

nonisolated enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            Application.self,
            JobPosting.self,
            InterviewRound.self,
            StatusChange.self,
            UserProfile.self,
        ]
    }
}
