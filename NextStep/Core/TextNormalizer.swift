import Foundation

/// Canonical form for comparing text: HTML flattening, NFKC compatibility folding, case folding,
/// punctuation canonicalization, and whitespace collapsing.
///
/// The original text is never mutated; callers keep it for display.
nonisolated enum TextNormalizer {
    static func normalize(_ text: String) -> String {
        var value = HTMLTextNormalizer.plainText(from: text)
        value = value.precomposedStringWithCompatibilityMapping
        value = value.lowercased()
        value = normalizePunctuation(value)
        return collapseWhitespace(value)
    }

    private static let punctuationReplacements: [(String, String)] = [
        ("\u{2010}", "-"), ("\u{2011}", "-"), ("\u{2012}", "-"), ("\u{2013}", "-"),
        ("\u{2014}", "-"), ("\u{2015}", "-"), ("\u{2212}", "-"),
        ("\u{2018}", "'"), ("\u{2019}", "'"), ("\u{201A}", "'"), ("\u{201B}", "'"),
        ("\u{201C}", "\""), ("\u{201D}", "\""), ("\u{201E}", "\""), ("\u{201F}", "\""),
        ("\u{2026}", "..."), ("\u{2044}", "/"), ("\u{2215}", "/")
    ]

    private static func normalizePunctuation(_ text: String) -> String {
        punctuationReplacements.reduce(text) { value, replacement in
            value.replacingOccurrences(of: replacement.0, with: replacement.1)
        }
    }

    private static func collapseWhitespace(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
