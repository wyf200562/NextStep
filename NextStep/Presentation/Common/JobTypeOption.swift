/// Options shown by the manual import form's job type picker.
///
/// `.unknown` passes `nil` to `ManualJobInput`, letting `ManualJobSource` infer internship from the
/// title. Raw values match the canonical strings stored on `JobPosting.jobType`.
nonisolated enum JobTypeOption: String, CaseIterable, Identifiable, Sendable {
    case internship
    case fullTime = "full_time"
    case contract
    case freelance
    case partTime = "part_time"
    case unknown

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .internship: "实习"
        case .fullTime: "全职"
        case .contract: "合同"
        case .freelance: "自由职业"
        case .partTime: "兼职"
        case .unknown: "未知"
        }
    }

    var jobTypeValue: String? {
        self == .unknown ? nil : rawValue
    }

    /// Chinese label for a persisted raw `jobType`; unknown values fall back to their raw string.
    static func displayName(forJobType rawValue: String?) -> String? {
        guard let rawValue, !rawValue.isEmpty else { return nil }
        return switch rawValue.lowercased() {
        case "internship": "实习"
        case "full_time": "全职"
        case "contract": "合同"
        case "freelance": "自由职业"
        case "part_time": "兼职"
        default: rawValue
        }
    }
}
