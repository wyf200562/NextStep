import Foundation
import Testing

@Suite("Doc paths")
struct DocPathTests {
    private static let pathLikeExtensions: Set<String> = ["swift", "md", "json", "svg", "png"]

    @Test func everyPathTheDocsNameExists() {
        for doc in RepositoryTree.documentFiles() {
            guard let body = try? String(contentsOf: doc, encoding: .utf8) else {
                Issue.record("cannot read \(RepositoryTree.relative(doc))")
                continue
            }
            for token in matches(#"`([A-Za-z0-9_./-]+)`"#, in: body) {
                guard token.contains("/") else { continue }
                let isDirectory = token.hasSuffix("/")
                let suffix = (token as NSString).pathExtension
                guard isDirectory || Self.pathLikeExtensions.contains(suffix) else { continue }
                #expect(RepositoryTree.resolves(token, namedIn: doc, directory: isDirectory),
                        "\(RepositoryTree.relative(doc)): `\(token)` does not exist")
            }
        }
    }

    @Test func everyRelativeLinkResolves() {
        let pattern = #"\]\(([A-Za-z0-9_./-]+\.(?:md|png|svg))(#[^)]*)?\)"#
        for doc in RepositoryTree.documentFiles() {
            guard let body = try? String(contentsOf: doc, encoding: .utf8) else { continue }
            for target in matches(pattern, in: body) {
                #expect(RepositoryTree.resolves(target, namedIn: doc, directory: false),
                        "\(RepositoryTree.relative(doc)): link target \(target) does not exist")
            }
        }
    }

    private func matches(_ pattern: String, in body: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let full = NSRange(body.startIndex..<body.endIndex, in: body)
        return regex.matches(in: body, range: full).compactMap { match in
            guard match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: body) else { return nil }
            return String(body[range])
        }
    }
}
