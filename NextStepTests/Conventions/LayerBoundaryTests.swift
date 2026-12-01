import Foundation
import Testing

/// ADR-0001 leaves the layer boundaries to convention, checked by eye in review. These make the
/// mechanical half of it fail a build instead.
///
/// What this cannot see: one module means no directory can `import` another, so a `Domain` type
/// calling a `Data` type leaves no syntactic trace. Only framework imports, file placement and
/// Data's naming convention are checkable here; the rest stays a review duty.
///
/// No `@testable import NextStep`: these read the source tree, not the module.
@Suite("Layer boundaries")
struct LayerBoundaryTests {
    /// `Domain` keeps SwiftData for `@Model`, the presentation layer keeps it for `@Query`.
    @Test func coreKnowsNothingAboveIt() {
        assertNoImports("Core", of: ["SwiftUI", "UIKit", "SwiftData"])
    }

    @Test func domainDoesNotKnowThePresentationLayer() {
        assertNoImports("Domain", of: ["SwiftUI", "UIKit"])
    }

    @Test func dataDoesNotKnowThePresentationLayer() {
        assertNoImports("Data", of: ["SwiftUI", "UIKit"])
    }

    /// `Data`'s SwiftData-backed implementations are built in `AppContainer` only; the
    /// presentation layer talks to the repository protocols. `RepositoryError` is not caught here
    /// on purpose: it crosses the seam by design and is mapped to Chinese copy in the ViewModel.
    @Test func presentationNamesNoDataImplementation() {
        let pattern = #"\bSwiftData[A-Za-z]+Repository\b"#
        for file in RepositoryTree.sourceFiles(in: RepositoryTree.presentation) {
            for line in RepositoryTree.numberedLines(of: file) where line.text.range(of: pattern, options: .regularExpression) != nil {
                Issue.record("\(RepositoryTree.relative(file)):\(line.number) names a Data implementation: \(line.text.trimmingCharacters(in: .whitespaces))")
            }
        }
    }

    @Test func viewsLiveInThePresentationLayer() {
        for layer in ["Core", "Domain", "Data"] {
            for file in RepositoryTree.sourceFiles(in: layer) {
                let name = file.lastPathComponent
                guard name.hasSuffix("View.swift") || name.hasSuffix("ViewModel.swift") else { continue }
                Issue.record("\(RepositoryTree.relative(file)) belongs in \(RepositoryTree.presentation)/")
            }
        }
    }

    /// A moved directory must not pass quietly: an empty layer means this check has stopped looking.
    @Test func everyLayerStillHasSources() {
        for layer in ["App", "Core", "Domain", "Data", RepositoryTree.presentation] {
            #expect(!RepositoryTree.sourceFiles(in: layer).isEmpty, "no .swift files under NextStep/\(layer)/ — did it move?")
        }
    }

    private func assertNoImports(_ layer: String, of banned: [String]) {
        for file in RepositoryTree.sourceFiles(in: layer) {
            for line in RepositoryTree.numberedLines(of: file) {
                guard let framework = importedFramework(in: line.text) else { continue }
                #expect(!banned.contains(framework),
                        "\(RepositoryTree.relative(file)):\(line.number) \(layer)/ must not import \(framework)")
            }
        }
    }

    /// `import SwiftUI`, `import struct SwiftUI.View` → `SwiftUI`. Returns nil for non-imports.
    private func importedFramework(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("import ") else { return nil }
        let parts = trimmed.dropFirst("import ".count)
            .split(separator: " ")
            .map(String.init)
        let accessModifiers: Set<String> = ["struct", "class", "enum", "protocol", "func", "var", "let", "typealias", "actor"]
        let module = parts.first.flatMap { accessModifiers.contains($0) ? parts.dropFirst().first : $0 }
        return module?.split(separator: ".").first.map(String.init)
    }
}
