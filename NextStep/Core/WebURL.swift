import Foundation

nonisolated enum WebURL {
    static func parse(_ raw: String?) -> URL? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return needsScheme(trimmed) ? parseCompleted(trimmed) : parseStrict(trimmed)
    }

    static func isValid(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return false
        }
        return url.host?.isEmpty == false
    }

    private static func parseCompleted(_ raw: String) -> URL? {
        guard let url = URL(string: "https://" + raw), isValid(url) else { return nil }
        return url.host?.contains(".") == true ? url : nil
    }

    private static func parseStrict(_ raw: String) -> URL? {
        guard let url = URL(string: raw) else { return nil }
        return isValid(url) ? url : nil
    }

    private static func needsScheme(_ raw: String) -> Bool {
        if raw.contains("://") { return false }
        guard let colon = raw.firstIndex(of: ":") else { return true }
        guard let slash = raw.firstIndex(of: "/") else { return false }
        return colon > slash
    }
}
