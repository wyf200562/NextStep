import Foundation
import Testing

@Suite("Comment policy")
struct CommentPolicyTests {
    private static let baselineRel = "NextStepTests/Conventions/CommentBaseline.txt"

    private static let baselineURL = RepositoryTree.root
        .appending(path: Self.baselineRel)

    private static let markAnchored = try! NSRegularExpression(pattern: "^\\s*MARK\\b")

    @Test func commentLinesStayWithinBaseline() throws {
        let baseline = try Self.loadBaseline()
        var violations: [String] = []
        for url in Self.swiftFiles() {
            guard let body = try? String(contentsOf: url, encoding: .utf8) else {
                Issue.record("cannot read \(RepositoryTree.relative(url))")
                continue
            }
            let scanned = Self.commentLines(in: body)
            if scanned.count < 0 {
                let where_ = RepositoryTree.relative(url)
                Issue.record("\(where_):\(scanned.line): the scanner refuses this syntax; block comments, raw multi-line strings, and unterminated literals are not part of the vocabulary")
                continue
            }
            let allowed = baseline[RepositoryTree.relative(url)] ?? 0
            if scanned.count > allowed {
                violations.append("\(RepositoryTree.relative(url)): \(scanned.count) comment lines, baseline allows \(allowed)")
            }
        }
        if !violations.isEmpty {
            let list = violations.sorted().joined(separator: "\n")
            Issue.record("new comments are banned (docs/adr/0008-comments-are-banned.md)\n\(list)\ndelete the comment, or move the decision into docs/adr/; existing debt shrinks only through .opencode/skills/delete-comment, which regenerates the baseline it commits.")
        }
    }

    private static func swiftFiles() -> [URL] {
        let targets = ["NextStep", "NextStepTests"]
            .map { RepositoryTree.root.appending(path: $0) }
        return targets.flatMap { RepositoryTree.files(under: $0, extension: "swift") }
    }

    private static func loadBaseline() throws -> [String: Int] {
        guard let body = try? String(contentsOf: baselineURL, encoding: .utf8) else {
            Issue.record("missing baseline: \(Self.baselineRel)")
            return [:]
        }
        var counts: [String: Int] = [:]
        for entry in body.split(separator: "\n") {
            let line = String(entry)
            guard !line.hasPrefix("#"), !line.isEmpty else { continue }
            let parts = line.split(separator: " ", maxSplits: 1)
            guard parts.count == 2, let count = Int(parts[0]) else { continue }
            counts[String(parts[1])] = count
        }
        return counts
    }

    private static func commentLines(in body: String) -> (count: Int, line: Int) {
        let bytes = Array(body.utf8)
        let refusable = (count: -1, line: 0)
        var count = 0
        var line = 1
        var state = 0
        var rawDepth = 0
        var i = 0
        while i < bytes.count {
            let byte = bytes[i]
            switch state {
            case 0:
                if byte == 34 {
                    if starts(bytes, at: i, with: "\"\"\"") { state = 2; i += 3 } else { state = 1; i += 1 }
                } else if byte == 35 {
                    var j = i
                    while j < bytes.count && bytes[j] == 35 { j += 1 }
                    guard j < bytes.count && bytes[j] == 34 else { i = j; continue }
                    if starts(bytes, at: j, with: "\"\"\"") { return (refusable.count, line) }
                    state = 3
                    rawDepth = j - i
                    i = j + 1
                } else if byte == 47 && starts(bytes, at: i, with: "//") {
                    var end = i
                    while end < bytes.count && bytes[end] != 10 { end += 1 }
                    let text = String(decoding: bytes[(i + 2)..<end], as: UTF8.self)
                    let range = NSRange(text.startIndex..<text.endIndex, in: text)
                    if markAnchored.firstMatch(in: text, range: range) == nil { count += 1 }
                    i = end
                } else if byte == 47 && starts(bytes, at: i, with: "/*") {
                    return (refusable.count, line)
                } else {
                    if byte == 10 { line += 1 }
                    i += 1
                }
            case 1:
                if byte == 92 { i += 2 } else if byte == 34 { state = 0; i += 1 }
                else if byte == 10 { return (refusable.count, line) }
                else { i += 1 }
            case 2:
                if byte == 92 {
                    if i + 1 < bytes.count && bytes[i + 1] == 10 { line += 1 }
                    i += 2
                } else if starts(bytes, at: i, with: "\"\"\"") { state = 0; i += 3 }
                else { if byte == 10 { line += 1 }; i += 1 }
            default:
                if byte == 10 { return (refusable.count, line) }
                if byte == 34 && hasHashes(bytes, at: i + 1, count: rawDepth) { state = 0; i += 1 + rawDepth }
                else { i += 1 }
            }
        }
        return (count, line)
    }

    private static func starts(_ bytes: [UInt8], at index: Int, with literal: String) -> Bool {
        let pattern = Array(literal.utf8)
        guard index + pattern.count <= bytes.count else { return false }
        return Array(bytes[index..<(index + pattern.count)]) == pattern
    }

    private static func hasHashes(_ bytes: [UInt8], at index: Int, count: Int) -> Bool {
        guard index + count <= bytes.count else { return false }
        for offset in 0..<count where bytes[index + offset] != 35 { return false }
        return true
    }
}
