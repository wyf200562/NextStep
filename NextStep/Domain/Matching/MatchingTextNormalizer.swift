import Foundation

/// Matching-only text rules: the shared normalization and word-boundary search, plus the
/// internship title aliases that turn a posting into an internship candidate.
nonisolated enum MatchingTextNormalizer {
    static func normalize(_ text: String) -> String {
        TextNormalizer.normalize(text)
    }

    static func containsAlias(_ alias: String, in text: String) -> Bool {
        WordBoundarySearch.contains(alias, in: text, ignoringCase: false)
    }

    /// Industry title words that mark a posting as an internship.
    ///
    /// Alias boundaries keep "Internal" and "International" from reading as "intern"; Chinese
    /// characters count as their own boundaries.
    static let internshipTitleAliases = ["intern", "interns", "internship", "internships", "实习"]

    static func indicatesInternshipInTitle(_ normalizedTitle: String) -> Bool {
        internshipTitleAliases.contains { containsAlias($0, in: normalizedTitle) }
    }

    /// Non-overlapping occurrences of `alias` in already-normalized text.
    static func occurrences(of alias: String, in text: String) -> [Range<String.Index>] {
        WordBoundarySearch.occurrences(of: alias, in: text, ignoringCase: false)
    }
}
