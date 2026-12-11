import Foundation

enum ApplicationDeadlineWindow {
    nonisolated static let upcomingDayCount = 7

    static func window(now: Date, calendar: Calendar) -> Range<Date> {
        let today = calendar.startOfDay(for: now)
        guard let upperBound = calendar.date(byAdding: .day, value: upcomingDayCount + 1, to: today),
              upperBound > now
        else {
            return now..<now
        }
        return now..<upperBound
    }

    static func isUpcoming(_ application: Application, now: Date) -> Bool {
        guard !application.status.isEnded, let deadline = application.deadline else { return false }
        return deadline >= now
    }

    static func isOverdue(_ application: Application, now: Date) -> Bool {
        guard !application.status.isEnded, let deadline = application.deadline else { return false }
        return isPast(deadline, now: now)
    }

    static func isPast(_ instant: Date, now: Date) -> Bool {
        instant < now
    }

    static func isWithinUpcomingWeek(
        _ application: Application,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        guard isUpcoming(application, now: now), let deadline = application.deadline else {
            return false
        }
        return window(now: now, calendar: calendar).contains(deadline)
    }
}
