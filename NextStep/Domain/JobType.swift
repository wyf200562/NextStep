import Foundation

/// The employment type of a job posting.
///
/// Raw values are persisted in `JobPosting.jobTypeRaw` and must stay stable. `parsing` accepts the
/// legacy spellings already present in stores and external job feeds.
nonisolated enum JobType: String, CaseIterable, Identifiable, Sendable {
    case internship = "internship"
    case fullTime = "full_time"
    case contract = "contract"
    case freelance = "freelance"
    case partTime = "part_time"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .internship: "实习"
        case .fullTime: "全职"
        case .contract: "合同"
        case .freelance: "自由职业"
        case .partTime: "兼职"
        }
    }

    /// Parses stored values, source payloads, and legacy spellings; unrecognized strings become nil.
    static func parsing(_ raw: String?) -> JobType? {
        guard let raw else { return nil }
        let key = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .components(separatedBy: CharacterSet(charactersIn: "- ").union(.whitespacesAndNewlines))
            .filter { !$0.isEmpty }
            .joined(separator: "_")

        return switch key {
        case "internship", "intern", "实习": .internship
        case "full_time", "fulltime", "permanent", "全职": .fullTime
        case "contract", "contractor", "合同": .contract
        case "freelance", "freelancer", "自由职业": .freelance
        case "part_time", "parttime", "兼职": .partTime
        default: nil
        }
    }
}
