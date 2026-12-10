import Foundation

/// Matching-only title rule that Core does not own: the words that mark a posting as an internship.
nonisolated enum MatchingTextNormalizer {
    /// Industry title words that mark a posting as an internship.
    ///
    /// Alias boundaries keep "Internal" and "International" from reading as "intern"; Chinese
    /// characters count as their own boundaries.
    static let internshipTitleAliases = ["intern", "interns", "internship", "internships", "实习"]

    static func indicatesInternshipInTitle(_ normalizedTitle: String) -> Bool {
        internshipTitleAliases.contains {
            WordBoundarySearch.contains($0, in: normalizedTitle, ignoringCase: false)
        }
    }
}
