import Foundation
import Testing

@Suite("Presentation layout")
struct PresentationLayoutTests {
    private static let layerRoot = RepositoryTree.app.appending(path: RepositoryTree.presentation)
    private static let common = "Common"

    private enum Piece: String, CaseIterable {
        case viewModel = "ViewModel"
        case components = "Components"
        case helpers = "Helpers"
        case tab = "TabView"
        case controller = "ViewController"
        case view = "View"
        case sheet = "Sheet"
        case route = "Route"

        var needsItsView: Bool {
            switch self {
            case .viewModel, .components, .helpers: true
            case .view, .tab, .sheet, .controller, .route: false
            }
        }
    }

    private struct PieceFile {
        let screen: String
        let piece: Piece
    }

    private var screenFolders: [String] {
        let entries = (try? FileManager.default.contentsOfDirectory(
            at: Self.layerRoot, includingPropertiesForKeys: nil)) ?? []
        return entries
            .filter { RepositoryTree.isDirectory($0) }
            .map(\.lastPathComponent)
            .filter { $0 != Self.common }
            .sorted()
    }

    private var commonFiles: [URL] {
        files(in: Self.layerRoot.appending(path: Self.common))
    }

    private func files(in directory: URL) -> [URL] {
        let entries = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        return entries
            .filter { $0.pathExtension == "swift" }
            .sorted { $0.path < $1.path }
    }

    private func files(inScreen screen: String) -> [URL] {
        files(in: Self.layerRoot.appending(path: screen))
    }

    private func pieceFile(_ url: URL, in screen: String) -> PieceFile? {
        let name = url.deletingPathExtension().lastPathComponent
        for piece in Piece.allCases where name.hasSuffix(piece.rawValue) {
            let stem = String(name.dropLast(piece.rawValue.count))
            guard !stem.isEmpty else { continue }
            return PieceFile(screen: stem, piece: piece)
        }
        return nil
    }

    // MARK: - The shape

    @Test func theLayerRootHoldsFoldersOnly() {
        let entries = (try? FileManager.default.contentsOfDirectory(
            at: Self.layerRoot, includingPropertiesForKeys: nil)) ?? []
        for entry in entries where entry.pathExtension == "swift" {
            Issue.record("""
                \(RepositoryTree.relative(entry))：层根不放文件。跨屏件进 `Common/`，单屏件进那个屏目录。
                """)
        }
    }

    @Test func everyFileInAScreenIsOneOfTheFourPieces() {
        for screen in screenFolders {
            for file in files(inScreen: screen) where pieceFile(file, in: screen) == nil {
                Issue.record("""
                    \(RepositoryTree.relative(file))：文件名不是一套四件之一。\
                    屏名 + `View` / `ViewModel` / `Components` / `Helpers`，或导航壳 \
                    `TabView` / `Route` / `Sheet` / `ViewController`。
                    """)
            }
        }
    }

    @Test func everyPieceHasItsView() {
        for screen in screenFolders {
            let names = Set(files(inScreen: screen).map { $0.deletingPathExtension().lastPathComponent })
            for file in files(inScreen: screen) {
                guard let parsed = pieceFile(file, in: screen), parsed.piece.needsItsView else { continue }
                let main = [Piece.view.rawValue, Piece.sheet.rawValue].map { parsed.screen + $0 }
                #expect(main.contains { names.contains($0) },
                        "\(RepositoryTree.relative(file))：没有配套的 \(main[0])，它该并进那一件或改名")
            }
        }
    }

    @Test func theFileNameIsTheTypeName() {
        for screen in screenFolders {
            for file in files(inScreen: screen) {
                guard let parsed = pieceFile(file, in: screen),
                      parsed.piece == .view || parsed.piece == .viewModel
                else { continue }
                let expected = parsed.screen + parsed.piece.rawValue
                let pattern = #"(?m)^(?:@\w+\s+)?(?:nonisolated\s+)?(?:final\s+)?(?:struct|class|actor)\s+"#
                    + NSRegularExpression.escapedPattern(for: expected) + #"\b"#
                let body = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
                #expect(body.range(of: pattern, options: .regularExpression) != nil,
                        "\(RepositoryTree.relative(file))：文件名说的是 \(expected)，文件里没有声明它")
            }
        }
    }

    // MARK: - The pieces

    @Test func noViewIsWrittenInlineInTheScreenFile() {
        let pattern = #"(?m)^private struct \w+(?:<[^>]*>)?: View\b"#
        for screen in screenFolders {
            for file in files(inScreen: screen) where pieceFile(file, in: screen)?.piece == .view {
                guard let body = try? String(contentsOf: file, encoding: .utf8) else { continue }
                guard let regex = try? NSRegularExpression(pattern: pattern),
                      regex.firstMatch(in: body, range: NSRange(body.startIndex..<body.endIndex, in: body)) != nil
                else { continue }
                Issue.record("""
                    \(RepositoryTree.relative(file))：内嵌的 `private struct …: View` 没归位。\
                    把它搬进 \(screen)Components.swift。
                    """)
            }
        }
    }

    @Test func theScreenFileHoldsOneView() {
        let pattern = #"(?m)^(?:@\w+\s+)?struct \w+(?:<[^>]*>)?: View\b"#
        for screen in screenFolders {
            for file in files(inScreen: screen) where pieceFile(file, in: screen)?.piece == .view {
                guard let body = try? String(contentsOf: file, encoding: .utf8),
                      let regex = try? NSRegularExpression(pattern: pattern)
                else { continue }
                let count = regex.numberOfMatches(
                    in: body, range: NSRange(body.startIndex..<body.endIndex, in: body)
                )
                #expect(count == 1,
                        "\(RepositoryTree.relative(file))：一个屏一个 View，这里声明了 \(count) 个")
            }
        }
    }

    @Test func theComponentsFileHoldsNoViewModel() {
        for screen in screenFolders {
            for file in files(inScreen: screen) where pieceFile(file, in: screen)?.piece == .components {
                let body = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
                if body.range(of: "@Observable", options: .regularExpression) != nil {
                    Issue.record("""
                        \(RepositoryTree.relative(file))：组件文件里出现 `@Observable`。\
                        状态归 \(screen)ViewModel.swift。
                        """)
                }
            }
        }
    }

    // MARK: - Common

    @Test func commonHoldsOnlyWhatMoreThanOneScreenUses() {
        for file in commonFiles {
            let types = declaredTypes(in: file)
            guard !types.isEmpty else { continue }
            var readers = Set<String>()
            for screen in screenFolders {
                for candidate in files(inScreen: screen) where mentions(types, in: candidate) {
                    readers.insert(pieceFile(candidate, in: screen)?.screen ?? screen)
                }
            }
            #expect(readers.count >= 2, """
                \(RepositoryTree.relative(file))：只有 \
                \(readers.isEmpty ? "没有屏" : readers.sorted().joined(separator: "、")) 在用，\
                它该进那个屏目录
                """)
        }
    }

    @Test func aScreenFolderKeepsOnlyWhatItsOwnScreenComposes() {
        let skipped = { (name: String) in
            ["View", "Sheet", "Controller"].contains { name.hasSuffix($0) } || name.hasSuffix("ViewModel")
        }
        for screen in screenFolders {
            for file in files(inScreen: screen) {
                let types = declaredTypes(in: file).filter { !skipped($0) }
                guard !types.isEmpty else { continue }
                let readers = screenFolders.filter { other in
                    other != screen && files(inScreen: other).contains { mentions(types, in: $0) }
                }
                #expect(readers.isEmpty, """
                    \(RepositoryTree.relative(file))：\(types.joined(separator: "、")) 被 \
                    \(readers.joined(separator: "、")) 也在用，它该进 `Common/`。
                    """)
            }
        }
    }

    // MARK: - Reading the files

    private func declaredTypes(in file: URL) -> [String] {
        guard let body = try? String(contentsOf: file, encoding: .utf8) else { return [] }
        let pattern = #"(?m)^(?:@[A-Za-z]+\s+)?(?:nonisolated\s+)?(?:public\s+|internal\s+|private\s+|fileprivate\s+|final\s+)*(?:struct|enum|class|actor)\s+([A-Za-z_][A-Za-z0-9_]*)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(body.startIndex..<body.endIndex, in: body)
        return regex.matches(in: body, range: range).compactMap { match in
            guard let found = Range(match.range(at: 1), in: body) else { return nil }
            return String(body[found])
        }
    }

    private func mentions(_ types: [String], in file: URL) -> Bool {
        guard let body = try? String(contentsOf: file, encoding: .utf8) else { return false }
        return types.contains { body.range(of: "\\b\($0)\\b", options: .regularExpression) != nil }
    }
}
