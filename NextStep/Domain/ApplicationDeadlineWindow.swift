import Foundation

/// The single home for the upcoming boundary (ADR-0005 decisions 6 and 7).
///
/// Left on the main actor like the `Application` it reads; only the day count is `nonisolated`, so
/// the list filter's Chinese label can quote it without hopping actors.
enum ApplicationDeadlineWindow {
    /// How many days "接下来" covers, counting today. The window's upper bound and the filter's
    /// label both read this, so a change here cannot leave 「接下来 7 天」 lying.
    nonisolated static let upcomingDayCount = 7

    /// `[now, today + 8 days 00:00)` while the count is 7. Lower bound is an instant, upper bound a
    /// day boundary — intentional. Returns an empty range if the calendar cannot compute the upper
    /// bound.
    static func window(now: Date, calendar: Calendar) -> Range<Date> {
        let today = calendar.startOfDay(for: now)
        guard let upperBound = calendar.date(byAdding: .day, value: upcomingDayCount + 1, to: today),
              upperBound > now
        else {
            return now..<now
        }
        return now..<upperBound
    }

    /// `deadline >= now`, compared at exact instants. The date and time pickers only store whole
    /// minutes, so a `09:00` deadline turns overdue at `09:00:00` rather than at the end of the
    /// minute. False when there is no deadline or the status is ended
    /// (`ApplicationStatus.isEnded`).
    static func isUpcoming(_ application: Application, now: Date) -> Bool {
        guard !application.status.isEnded, let deadline = application.deadline else { return false }
        return deadline >= now
    }

    /// `deadline < now`. Mirror of `isUpcoming`; same exclusions.
    static func isOverdue(_ application: Application, now: Date) -> Bool {
        guard !application.status.isEnded, let deadline = application.deadline else { return false }
        return isPast(deadline, now: now)
    }

    /// `instant < now`. The one place the deadline's past comparison lives, so `isOverdue` and the
    /// editor's past-deadline hint cannot drift apart.
    static func isPast(_ instant: Date, now: Date) -> Bool {
        instant < now
    }

    /// Upcoming and inside `window(now:calendar:)`.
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
