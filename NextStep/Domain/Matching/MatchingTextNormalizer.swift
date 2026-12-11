import Foundation

nonisolated enum MatchingTextNormalizer {
    static let internshipTitleAliases = ["intern", "interns", "internship", "internships", "实习"]

    static func indicatesInternshipInTitle(_ normalizedTitle: String) -> Bool {
        internshipTitleAliases.contains {
            WordBoundarySearch.contains($0, in: normalizedTitle, ignoringCase: false)
        }
    }
}
