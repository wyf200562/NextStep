import Foundation
@testable import NextStep

nonisolated final class MutableDateProvider: DateProvider, @unchecked Sendable {
    var now: Date
    let calendar: Calendar

    init(now: Date, calendar: Calendar = .autoupdatingCurrent) {
        self.now = now
        self.calendar = calendar
    }
}
