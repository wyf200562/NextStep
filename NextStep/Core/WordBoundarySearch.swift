import Foundation

/// Finds textual phrases in the original text at ASCII word boundaries.
///
/// An ASCII alphanumeric edge must not sit next to another ASCII alphanumeric character, so
/// `swift` never matches inside `swiftui`; non-ASCII characters, Chinese included, count as
/// boundaries. Searches can ignore case without normalizing the text, so callers keep the
/// original ranges for display.
nonisolated enum WordBoundarySearch {
    static func contains(
        _ phrase: String,
        in text: String,
        ignoringCase: Bool = true
    ) -> Bool {
        !occurrences(of: phrase, in: text, ignoringCase: ignoringCase).isEmpty
    }

    /// Non-overlapping occurrences of `phrase` in `text`.
    static func occurrences(
        of phrase: String,
        in text: String,
        ignoringCase: Bool = true
    ) -> [Range<String.Index>] {
        guard !phrase.isEmpty, !text.isEmpty else { return [] }

        let options: String.CompareOptions = ignoringCase ? [.caseInsensitive] : []
        var results: [Range<String.Index>] = []
        var searchStart = text.startIndex
        while searchStart < text.endIndex,
              let range = text.range(
                  of: phrase,
                  options: options,
                  range: searchStart..<text.endIndex,
                  locale: nil
              ) {
            if hasWordBoundaries(phrase: phrase, range: range, in: text) {
                results.append(range)
            }
            searchStart = range.upperBound
        }
        return results
    }

    private static func hasWordBoundaries(
        phrase: String,
        range: Range<String.Index>,
        in text: String
    ) -> Bool {
        guard let first = phrase.first, let last = phrase.last else { return false }

        if isASCIIAlphanumeric(first), range.lowerBound > text.startIndex {
            let previous = text[text.index(before: range.lowerBound)]
            if isASCIIAlphanumeric(previous) { return false }
        }
        if isASCIIAlphanumeric(last), range.upperBound < text.endIndex {
            let next = text[range.upperBound]
            if isASCIIAlphanumeric(next) { return false }
        }
        return true
    }

    private static func isASCIIAlphanumeric(_ character: Character) -> Bool {
        character.isASCII && (character.isLetter || character.isNumber)
    }
}
