import Foundation
import Testing

/// `Presentation/` has two levels and one dimension: the layer root holds what more than one screen
/// uses, each screen folder holds the rest. `docs/design/architecture.md` states the rule; this makes
/// the mechanical half of it fail a build instead of a review.
///
/// What this cannot see: types nested inside another type, names that appear only in strings, two
/// different types sharing a name across files, and members added by an `extension` (an extension's
/// home follows its type, not its own file). It catches a whole file in the wrong place, which is the
/// failure the rule is about — not an exact dependency graph.
///
/// Deliberately absent: nothing. Both directions of the rule are checked below.
///
/// No `@testable import NextStep`: these read the source tree, not the module.
@Suite("Presentation layout")
struct PresentationLayoutTests {
    private static let layerRoot = RepositoryTree.app.appending(path: RepositoryTree.presentation)

    /// Only cross-screen types belong at the layer root. A single-screen one belongs in that screen.
    @Test func theLayerRootHoldsOnlyWhatMoreThanOneScreenUses() {
        for file in files(in: Self.layerRoot) {
            let types = declaredTypes(in: file)
            guard !types.isEmpty else { continue }
            let consumers = screens(using: types, declaredIn: file)
            let name = RepositoryTree.relative(file)
            #expect(consumers.count != 1,
                    "\(name): 只被 \(consumers[0]) 一个屏用，它该进那个屏目录")
            #expect(consumers.count > 0,
                    "\(name): 没有任何屏在用，删掉它，或它该在某屏目录里")
        }
    }

    /// The mirror: a screen folder keeps what its own screen composes. A type used by two screens
    /// is a shared component and belongs at the layer root — `Shared/` was this failure wearing a
    /// folder name.
    ///
    /// Navigation is not composition. A screen reached from two places (`ApplicationDetailView` is
    /// pushed by both tabs, `StatusHistorySheet` is opened from the detail) is still one screen,
    /// owned by its own folder; moving it to the root would take it away from the feature it is.
    /// Entry points are named `…View` / `…Sheet` / `…Controller`, so those names are skipped. A
    /// type not named like an entry point and used by two screens has no screen of its own, which
    /// is exactly the shape of a component that belongs at the root.
    @Test func aScreenFolderKeepsOnlyWhatItsOwnScreenComposes() {
        for screen in screenFolders {
            for file in files(in: Self.layerRoot.appending(path: screen), recursive: true) {
                let types = declaredTypes(in: file).filter { !isEntryPoint($0) }
                guard !types.isEmpty else { continue }
                let others = screens(using: types, declaredIn: file).filter { $0 != screen }
                #expect(others.isEmpty,
                        "\(RepositoryTree.relative(file)): \(types.joined(separator: "、")) 被 \(others.joined(separator: "、")) 也在用，而它不是入口屏——它该上层根")
            }
        }
    }

    /// A component written inline is a component without a home. `DiscoverView` carried sixteen of
    /// them behind a 774-line file; nobody could see the shape of the screen for the parts.
    @Test func noComponentIsWrittenInline() {
        let pattern = #"(?m)^private struct \w+: View"#
        for file in RepositoryTree.sourceFiles(in: RepositoryTree.presentation) {
            for line in RepositoryTree.numberedLines(of: file)
            where line.text.range(of: pattern, options: .regularExpression) != nil {
                Issue.record("\(RepositoryTree.relative(file)):\(line.number) 内嵌 View——一个 component 一个文件，放在用它的那一屏目录里")
            }
        }
    }

    /// A folder named for how it is used rather than for what it holds becomes the next dumping
    /// ground: every file whose home is unclear gets dropped in it. `Shared/` was that folder.
    @Test func theLayerRootKeepsNoSharedByNameFolder() {
        let banned = ["Shared", "Common", "Components", "Utils", "Helpers", "Misc"]
        for screen in screenFolders where banned.contains(screen) {
            Issue.record("""
                \(RepositoryTree.presentation)/\(screen)/：按「谁用它」命名的目录会重新变成说不清的格子。\
                跨屏件放层根，单屏件放那个屏目录；见 docs/design/architecture.md「文件归属」。
                """)
        }
    }

    // MARK: - The tree

    private var screenFolders: [String] {
        get {
            let entries = (try? FileManager.default.contentsOfDirectory(
                at: Self.layerRoot, includingPropertiesForKeys: nil)) ?? []
            return entries
                .filter { RepositoryTree.isDirectory($0) }
                .map(\.lastPathComponent)
                .sorted()
        }
    }

    /// Direct children of the layer root hold the cross-screen files; a screen folder is walked whole.
    private func files(in directory: URL, recursive: Bool = false) -> [URL] {
        guard recursive else {
            let entries = (try? FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: nil)) ?? []
            return entries
                .filter { $0.pathExtension == "swift" }
                .sorted { $0.path < $1.path }
        }
        return RepositoryTree.files(under: directory, extension: "swift")
    }

    /// Top-level declarations only: a `struct` at column zero, optionally behind modifiers. Nesting
    /// is excluded by the anchor, which is what keeps `DiscoverView`'s private components invisible.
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

    /// `ApplicationDetailView`, `ApplicationEditorView`, `StatusHistorySheet`, `DiscoverView`.
    private func isEntryPoint(_ name: String) -> Bool {
        ["View", "Sheet", "Controller"].contains { name.hasSuffix($0) }
    }

    /// Which screen folders mention any of these types, ignoring the file that declares them.
    private func screens(using types: [String], declaredIn file: URL) -> [String] {
        guard !types.isEmpty else { return [] }
        let declaration = file.standardizedFileURL
        return screenFolders.filter { screen in
            files(in: Self.layerRoot.appending(path: screen), recursive: true).contains { candidate in
                guard candidate.standardizedFileURL != declaration,
                      let body = try? String(contentsOf: candidate, encoding: .utf8) else { return false }
                return types.contains { body.range(of: "\\b\($0)\\b", options: .regularExpression) != nil }
            }
        }
    }
}
