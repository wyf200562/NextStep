import Foundation
import os

nonisolated enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "NextStep"

    static let app = Logger(subsystem: subsystem, category: "app")
    static let data = Logger(subsystem: subsystem, category: "data")
    static let matching = Logger(subsystem: subsystem, category: "matching")
    static let ui = Logger(subsystem: subsystem, category: "ui")
}
