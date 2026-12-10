import Foundation
import Testing
@testable import NextStep

@Suite("TextNormalizer")
struct TextNormalizerTests {
    @Test func foldsFullWidthCharactersToTheirHalfWidthCompatibilityForms() {
        #expect(TextNormalizer.normalize("ＳＷＩＦＴ　１２３") == "swift 123")
    }

    @Test func foldsCaseAndCollapsesWhitespace() {
        #expect(TextNormalizer.normalize("  SwiftUI\n\tCombine\t ") == "swiftui combine")
    }

    @Test func canonicalizesCurlyQuotesDashesEllipsisAndSlashVariants() {
        #expect(
            TextNormalizer.normalize("“Swift” – iOS… C／C++")
                == "\"swift\" - ios... c/c++"
        )
    }

    @Test func stripsHTMLAndDecodesEntities() {
        #expect(TextNormalizer.normalize("<p>Hello&nbsp;<b>World</b> &amp; friends</p>")
            == "hello world & friends")
    }

    @Test func leavesChineseTextIntact() {
        #expect(TextNormalizer.normalize("熟悉 SwiftUI，了解 Combine。") == "熟悉 swiftui,了解 combine。")
    }
}
