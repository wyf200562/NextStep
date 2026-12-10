import Foundation
import Testing

/// ADR-0007 puts every matching rule behind `MatchProviding`. Outside `Domain/Matching` and
/// `Data/Matching`, only the seam itself and the values it returns may be named; the child
/// lexicons travel only inside the zero-method `MatchingLexicon` container.
///
/// The forbidden set is read from the matching module's own declarations, so a new internal type
/// is covered without editing this file — only the allowlists need a decision. What this cannot
/// see: helpers reached through an allowed type's members, names assembled at runtime, and types
/// declared outside the matching folders.
///
/// No `@testable import NextStep`: these read the source tree, not the module.
@Suite("Matching seam")
struct MatchingSeamTests {
    /// What the seam hands back: the protocol, the evaluation/result bundles, and the value types
    /// those carry. `IneligibilityReason` rides in `Eligibility.ineligible(reason:)`;
    /// `Skill` / `SkillID` ride in `MatchResult`; `MatchComponents` supplies the bar maxima.
    private static let seamTypes: Set<String> = [
        "MatchProviding",
        "MatchEvaluation",
        "MatchResult",
        "JobVerdict",
        "ProfileGateStatus",
        "Eligibility",
        "IneligibilityReason",
        "MatchBand",
        "MatchAvailability",
        "MatchComponents",
        "Confidence",
        "Skill",
        "SkillID",
        "MatchingLexicon",
    ]

    /// Assembling the service and loading the container is the composition root's job, nowhere else.
    private static let compositionRootTypes: Set<String> = [
        "MatchService",
        "MatchingLexiconLoader",
    ]

    private static let layers = ["Presentation", "App"]

    @Test func onlyTheSeamAndItsResultsAreNameable() {
        let moduleTypes = Self.declarations(in: "Domain/Matching")
            .union(Self.declarations(in: "Data/Matching"))
        #expect(moduleTypes.isSuperset(of: [
            "MatchService",
            "MatchingEngine",
            "MatchingLexiconLoader",
            "MatchingTextNormalizer",
            "ResolvedProfile",
        ]), "the matching module's declarations were not all found — did the module move?")

        let internals = moduleTypes
            .subtracting(Self.seamTypes)
            .subtracting(Self.childLexiconTypes())

        for layer in Self.layers {
            let allowed = layer == "App" ? Self.compositionRootTypes : []
            for name in internals.subtracting(allowed) {
                assertAbsent(name, in: layer, naming: "matching internal")
            }
        }
    }

    @Test func onlyTheContainerTravelsAsALexicon() {
        let childLexicons = Self.childLexiconTypes()
        #expect(childLexicons.isSuperset(of: [
            "SkillLexicon",
            "RoleDirectionLexicon",
            "LocationLexicon",
        ]), "the child lexicon types were not all found — did the matching module move?")

        for layer in Self.layers {
            for name in childLexicons {
                assertAbsent(name, in: layer, naming: "child lexicon")
            }
        }
    }

    /// The lexicon values that must stay behind the `MatchingLexicon` container. `Skill` is the
    /// result-carried value, not a dictionary, so it is not in this family.
    private static func childLexiconTypes() -> Set<String> {
        declarations(in: "Domain/Matching/SkillLexicon.swift")
            .union(declarations(in: "Domain/Matching/RoleDirectionLexicon.swift"))
            .union(declarations(in: "Domain/Matching/LocationLexicon.swift"))
            .subtracting(["Skill"])
    }

    private func assertAbsent(_ name: String, in layer: String, naming role: String) {
        let pattern = "\\b\(name)\\b"
        for file in RepositoryTree.sourceFiles(in: layer) {
            for line in RepositoryTree.numberedLines(of: file)
            where line.text.range(of: pattern, options: .regularExpression) != nil {
                Issue.record("\(RepositoryTree.relative(file)):\(line.number) names a \(role) \(name); go through MatchProviding")
            }
        }
    }

    /// A directory or a single file, by path under `NextStep/`.
    private static func declarations(in path: String) -> Set<String> {
        let url = RepositoryTree.app.appending(path: path)
        let files = RepositoryTree.isDirectory(url)
            ? RepositoryTree.files(under: url, extension: "swift")
            : [url]
        guard !files.isEmpty else {
            Issue.record("no source at NextStep/\(path) — did the matching module move?")
            return []
        }

        let pattern = #"^\s*(?:(?:public|internal|open|package|nonisolated|final)\s+|@[A-Za-z]+(?:\([^)]*\))?\s+)*(?:struct|enum|class|protocol|actor|typealias)\s+([A-Z][A-Za-z0-9_]*)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        var names: Set<String> = []
        for file in files {
            for line in RepositoryTree.numberedLines(of: file) {
                let range = NSRange(line.text.startIndex..<line.text.endIndex, in: line.text)
                guard let match = regex.firstMatch(in: line.text, range: range),
                      let nameRange = Range(match.range(at: 1), in: line.text) else { continue }
                names.insert(String(line.text[nameRange]))
            }
        }
        return names
    }
}
