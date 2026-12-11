import Foundation

nonisolated protocol DateProvider: Sendable {
    var now: Date { get }
    var calendar: Calendar { get }
}

nonisolated struct SystemDateProvider: DateProvider {
    let calendar: Calendar

    init(calendar: Calendar = .autoupdatingCurrent) {
        self.calendar = calendar
    }

    var now: Date { Date() }
}

nonisolated struct FixedDateProvider: DateProvider {
    private let fixedNow: Date
    let calendar: Calendar

    init(now: Date, calendar: Calendar = .autoupdatingCurrent) {
        self.fixedNow = now
        self.calendar = calendar
    }

    var now: Date { fixedNow }
}
