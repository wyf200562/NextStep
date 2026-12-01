import Foundation

/// The repository as files on disk, reached from `#filePath`.
///
/// The convention checks read source and docs instead of exercising the app, so they live in
/// the test target — the only place a violation fails a build — and find everything through
/// `#filePath`, this file's compile-time path.
enum RepositoryTree {
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()   // Conventions/
        .deletingLastPathComponent()   // NextStepTests/
        .deletingLastPathComponent()   // repo root

    /// The app target's source root: a doc's `Domain/` means `NextStep/Domain/`.
    static let app = root.appending(path: "NextStep")

    /// Presentation until the rename lands, then `Presentation/`. Delete the fallback the day it does.
    static var presentation: String {
        for candidate in ["Presentation", "Features"] where isDirectory(app.appending(path: candidate)) {
            return candidate
        }
        return "Features"
    }

    static func isDirectory(_ url: URL) -> Bool {
        var flag: ObjCBool = false
        let found = FileManager.default.fileExists(atPath: url.path, isDirectory: &flag)
        return found && flag.boolValue
    }

    static func relative(_ url: URL) -> String {
        let prefix = root.path + "/"
        return url.path.hasPrefix(prefix) ? String(url.path.dropFirst(prefix.count)) : url.path
    }

    static func sourceFiles(in layer: String) -> [URL] {
        files(under: app.appending(path: layer), extension: "swift")
    }

    static func documentFiles() -> [URL] {
        let named = ["README.md", "CLAUDE.md", "GLOSSARY.md"]
            .map { root.appending(path: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
        return named + files(under: root.appending(path: "docs"), extension: "md")
    }

    static func files(under base: URL, extension suffix: String) -> [URL] {
        guard let walker = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil) else {
            return []
        }
        var found: [URL] = []
        for case let url as URL in walker where url.pathExtension == suffix {
            found.append(url)
        }
        return found.sorted { $0.path < $1.path }
    }

    static func numberedLines(of url: URL) -> [(number: Int, text: String)] {
        guard let body = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return body.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .map { (number: $0.offset + 1, text: String($0.element)) }
    }

    /// A path named in a doc resolves against three bases, in the order the docs actually use
    /// them: the doc's own directory (markdown links), the repo root (`docs/adr/`), then the
    /// source root (the design docs write `Domain/` meaning `NextStep/Domain/`).
    static func resolves(_ path: String, namedIn doc: URL, directory: Bool) -> Bool {
        let candidates = [
            doc.deletingLastPathComponent().appending(path: path),
            root.appending(path: path),
            app.appending(path: path),
        ]
        return candidates.contains { candidate in
            directory ? isDirectory(candidate) : FileManager.default.fileExists(atPath: candidate.path)
        }
    }
}
