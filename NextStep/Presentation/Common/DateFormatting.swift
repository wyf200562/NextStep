import Foundation

enum ApplicationDateFormatting {
    private static let locale = Locale(identifier: "zh_CN")

    static func monthDay(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().locale(locale))
    }

    static func monthDayTime(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().hour().minute().locale(locale))
    }
}

enum DashboardFormatting {
    private static let locale = Locale(identifier: "zh_CN")

    static func dateOverline(_ date: Date) -> String {
        let monthDay = date.formatted(.dateTime.month().day().locale(locale))
        let weekday = date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
        return "\(monthDay) · \(weekday)"
    }

    static func dayLabel(for date: Date, now: Date, calendar: Calendar) -> String {
        let today = calendar.startOfDay(for: now)
        let day = calendar.startOfDay(for: date)
        let difference = calendar.dateComponents([.day], from: today, to: day).day ?? 0
        switch difference {
        case 0: return "今天"
        case 1: return "明天"
        case 2: return "后天"
        default:
            let components = calendar.dateComponents([.month, .day], from: day)
            return "\(components.month ?? 0)/\(components.day ?? 0)"
        }
    }

    static func time(_ date: Date) -> String {
        date.formatted(
            .dateTime
                .hour(.twoDigits(amPM: .omitted))
                .minute(.twoDigits)
                .locale(locale)
        )
    }
}
