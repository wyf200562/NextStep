import Foundation
import Testing
@testable import NextStep

@Suite("WordBoundarySearch")
struct WordBoundarySearchTests {
    @Test func asciiEdgesMustSitOnWordBoundaries() {
        #expect(WordBoundarySearch.contains("swift", in: "swift intern"))
        #expect(!WordBoundarySearch.contains("swift", in: "swiftui intern"))
        #expect(WordBoundarySearch.contains("oc", in: "熟悉 oc 语言"))
        #expect(!WordBoundarySearch.contains("oc", in: "block chain"))
    }

    @Test func chineseCharactersCountAsBoundaries() {
        let text = "要求熟悉数据结构与算法基础。"

        #expect(occurrences("数据结构", in: text) == ["数据结构"])
        #expect(occurrences("算法", in: text) == ["算法"])
    }

    @Test func caseInsensitiveSearchReturnsRangesFromTheOriginalText() {
        let text = "SWIFT and swift work with SwiftUI"

        #expect(
            WordBoundarySearch.occurrences(of: "Swift", in: text).map { String(text[$0]) }
                == ["SWIFT", "swift"]
        )
    }

    @Test func occurrencesNeverOverlap() {
        let text = "swift swift"
        let found = WordBoundarySearch.occurrences(of: "swift", in: text)

        #expect(found.map { String(text[$0]) } == ["swift", "swift"])
        #expect(zip(found, found.dropFirst()).allSatisfy { $0.upperBound <= $1.lowerBound })
    }

    @Test func caseSensitiveSearchStaysExact() {
        let text = "SWIFT and swift"

        #expect(
            WordBoundarySearch.occurrences(of: "Swift", in: text, ignoringCase: false).isEmpty
        )
        #expect(
            WordBoundarySearch.occurrences(of: "swift", in: text, ignoringCase: false)
                .map { String(text[$0]) } == ["swift"]
        )
    }

    @Test func emptyPhraseOrTextFindsNothing() {
        #expect(WordBoundarySearch.occurrences(of: "", in: "swift").isEmpty)
        #expect(WordBoundarySearch.occurrences(of: "swift", in: "").isEmpty)
    }

    private func occurrences(_ phrase: String, in text: String) -> [String] {
        WordBoundarySearch.occurrences(of: phrase, in: text).map { String(text[$0]) }
    }
}
