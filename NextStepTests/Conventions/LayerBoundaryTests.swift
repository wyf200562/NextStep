import Foundation
import Testing

@Suite("Layer boundaries")
struct LayerBoundaryTests {
    @Test func coreKnowsNothingAboveIt() {
        assertNoImports("Core", of: ["SwiftUI", "UIKit", "SwiftData"])
    }

    @Test func domainDoesNotKnowThePresentationLayer() {
        assertNoImports("Domain", of: ["SwiftUI", "UIKit"])
    }

    @Test func dataDoesNotKnowThePresentationLayer() {
        assertNoImports("Data", of: ["SwiftUI", "UIKit"])
    }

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
