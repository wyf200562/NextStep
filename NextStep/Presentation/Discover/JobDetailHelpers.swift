import Foundation

nonisolated enum JDHighlightKind: Sendable, Equatable {
    case matched
    case missing
}

nonisolated struct JDHighlightSegment: Sendable, Equatable {
    let text: String
    let kind: JDHighlightKind?
}

nonisolated enum JDHighlighter {
    private struct Candidate {
        let range: Range<String.Index>
        let kind: JDHighlightKind
        let alias: String
        let length: Int
        let offsetStart: Int
    }

    static func aliases(for skills: [Skill]) -> [String] {
        var result: [String] = []
        var seen: Set<String> = []
        for skill in skills {
            for candidate in [skill.name] + skill.aliases {
                let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, seen.insert(trimmed.lowercased()).inserted else { continue }
                result.append(trimmed)
            }
        }
        return result
    }

    static func segments(
        text: String,
        matchedAliases: [String],
        missingAliases: [String]
    ) -> [JDHighlightSegment] {
        guard !text.isEmpty else { return [] }

        var candidates: [Candidate] = []
        for alias in matchedAliases {
            candidates += occurrences(of: alias, kind: .matched, in: text)
        }
        for alias in missingAliases {
            candidates += occurrences(of: alias, kind: .missing, in: text)
        }
        guard !candidates.isEmpty else {
            return [JDHighlightSegment(text: text, kind: nil)]
        }

        candidates.sort { lhs, rhs in
            if lhs.length != rhs.length { return lhs.length > rhs.length }
            if lhs.offsetStart != rhs.offsetStart { return lhs.offsetStart < rhs.offsetStart }
            if lhs.kind != rhs.kind { return lhs.kind == .matched }
            return lhs.alias < rhs.alias
        }

        var claimed: [Range<String.Index>] = []
        var selected: [Candidate] = []
        for candidate in candidates
        where !claimed.contains(where: { $0.overlaps(candidate.range) }) {
            claimed.append(candidate.range)
            selected.append(candidate)
        }
        selected.sort { $0.offsetStart < $1.offsetStart }

        var result: [JDHighlightSegment] = []
        var cursor = text.startIndex
        for candidate in selected {
            if cursor < candidate.range.lowerBound {
                append(
                    JDHighlightSegment(text: String(text[cursor..<candidate.range.lowerBound]), kind: nil),
                    to: &result
                )
            }
            append(
                JDHighlightSegment(text: String(text[candidate.range]), kind: candidate.kind),
                to: &result
            )
            cursor = candidate.range.upperBound
        }
        if cursor < text.endIndex {
            append(JDHighlightSegment(text: String(text[cursor...]), kind: nil), to: &result)
        }
        return result
    }

    // MARK: - Scanning

    private static func occurrences(
        of alias: String,
        kind: JDHighlightKind,
        in text: String
    ) -> [Candidate] {
        WordBoundarySearch.occurrences(of: alias, in: text).map { range in
            Candidate(
                range: range,
                kind: kind,
                alias: alias,
                length: text.distance(from: range.lowerBound, to: range.upperBound),
                offsetStart: text.distance(from: text.startIndex, to: range.lowerBound)
            )
        }
    }

    private static func append(_ segment: JDHighlightSegment, to segments: inout [JDHighlightSegment]) {
        if let last = segments.last, last.kind == segment.kind {
            segments[segments.count - 1] = JDHighlightSegment(
                text: last.text + segment.text,
                kind: last.kind
            )
        } else {
            segments.append(segment)
        }
    }
}
