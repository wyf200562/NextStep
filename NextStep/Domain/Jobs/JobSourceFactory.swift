import Foundation

nonisolated struct JobSourceFactory: Sendable {
    let makeRemote: @Sendable (JobQuery) -> any JobSource
    let makeManual: @Sendable (ManualJobInput) -> any JobSource
}
