import Foundation
import Testing

/// `Presentation/` has one level of folders and one shape of file: a screen is a folder, and inside
/// it a screen contributes up to four pieces named after it — `XView.swift`, `XViewModel.swift`,
/// `XComponents.swift`, `XHelpers.swift`. What more than one screen reads lives in `Common/`.
/// `docs/design/architecture.md` states the rule; this makes the mechanical half of it fail a build
/// instead of a review.
///
/// What this cannot see: types nested inside another type, names that appear only in strings, and
/// members added by an `extension` (an extension's home follows its type, not its own file). It
/// catches a whole file in the wrong place, which is the failure the rule is about — not an exact
/// dependency graph.
///
/// No `@testable import NextStep`: these read the source tree, not the module.
@Suite("Presentation layout")
struct PresentationLayoutTests {
    private static let layerRoot = RepositoryTree.app.appending(path: RepositoryTree.presentation)
    private static let common = "Common"

    /// The four pieces a screen contributes, plus the shells that carry no UI of their own: the tab
    /// that owns the navigation stack, the route enum it pushes, the sheets reached from elsewhere,
    /// and the one UIKit screen.
    private enum Piece: String, CaseIterable {
        case viewModel = "ViewModel"
        case components = "Components"
        case helpers = "Helpers"
        case tab = "TabView"
        case controller = "ViewController"
        case view = "View"
        case sheet = "Sheet"
        case route = "Route"

        /// The pieces that only exist as part of a screen, and so need that screen's `XView.swift`.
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

    /// A screen is a folder; `Common/` is not one.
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

    /// `DiscoverView.swift` → (`Discover`, `.view`). `nil` when the name is not a piece at all.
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

    /// The layer root is not a shelf: a cross-screen piece lives in `Common/`, a single-screen one in
    /// that screen's folder. A loose `.swift` at the root is a file whose home nobody decided.
    @Test func theLayerRootHoldsFoldersOnly() {
        let entries = (try? FileManager.default.contentsOfDirectory(
            at: Self.layerRoot, includingPropertiesForKeys: nil)) ?? []
        for entry in entries where entry.pathExtension == "swift" {
            Issue.record("""
                \(RepositoryTree.relative(entry))：层根不放文件。跨屏件进 `Common/`，单屏件进那个屏目录。
                """)
        }
    }

    /// Four pieces or a shell, nothing else. A name that fits none of them is a file whose role
    /// nobody can name — the kind that starts as a helper and ends as a junk drawer.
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

    /// `XComponents.swift` with no `XView.swift` is an orphan: it was named for a screen that has no
    /// file. The reverse — a view with neither — is fine; a small screen has nothing to move out.
    ///
    /// The one UIKit screen has no `XView.swift`: its entry point is `StatusHistorySheet`, so a sheet
    /// counts as the main file of its own pieces.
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

    /// The file name is the type name, so `grep -l DiscoverViewModel` finds the file rather than a
    /// needle in a folder. Renaming a type without its file leaves both lying.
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

    /// A screen that grows gets more pieces, not more types. A `private struct …: View` inside the
    /// screen file is a component someone did not move: it belongs in `XComponents.swift`.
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

    /// One screen file, one `View` type. A second one is a component that reached for the wrong file.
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

    /// State has one home. A `@Observable` in `XComponents.swift` is a view model that lost its file,
    /// and the next reader will not find it where the name says it is.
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

    /// `Common/` is for what more than one screen reads. A file there that a single screen touches is
    /// a piece that never left home — `Shared/` was this failure wearing a folder name.
    ///
    /// The count is screens, not folders: `JobTypeOption` is read by the three screens of Discover
    /// and by nothing else, and it is still a common piece — a folder count would send it home.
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

    /// The mirror: a screen folder keeps what its own screen composes. A type two screens read is a
    /// common piece and belongs in `Common/`.
    ///
    /// Navigation is not composition. A screen reached from two places (`ApplicationDetailView` is
    /// pushed by both tabs, `StatusHistorySheet` is opened from the detail) is still one screen, and
    /// a view model follows the screen that owns it, so those names are skipped. What is left — not
    /// an entry point, not a view model, read by two screens — has no screen of its own, which is
    /// exactly the shape of a piece that belongs in `Common/`.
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

    /// Top-level declarations only: a `struct` at column zero, optionally behind modifiers. Nesting
    /// is excluded by the anchor.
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
