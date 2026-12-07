import Foundation

/// Shared validation for links from Remotive payloads and user-entered form fields.
///
/// A usable link is absolute http(s) with a non-empty host. Input carrying no scheme of its own
/// is completed with "https://" first, and the completed host must contain a dot; relative paths
/// and custom schemes are rejected everywhere, so the same string is treated the same way across
/// features.
nonisolated enum WebURL {
    /// Trims and parses `raw`, completing scheme-less input with "https://"; `nil` for blank or
    /// non-web input.
    static func parse(_ raw: String?) -> URL? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return needsScheme(trimmed) ? parseCompleted(trimmed) : parseStrict(trimmed)
    }

    /// Whether `url` is absolute http(s) and has a non-empty host.
    static func isValid(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return false
        }
        return url.host?.isEmpty == false
    }

    /// A completed host without a dot is a word, not a domain — completion assumes a forgotten
    /// prefix, it does not lower the bar for garbage.
    private static func parseCompleted(_ raw: String) -> URL? {
        guard let url = URL(string: "https://" + raw), isValid(url) else { return nil }
        return url.host?.contains(".") == true ? url : nil
    }

    private static func parseStrict(_ raw: String) -> URL? {
        guard let url = URL(string: raw) else { return nil }
        return isValid(url) ? url : nil
    }

    /// Whether `raw` carries no scheme of its own. The shape decides, never a parse failure:
    /// completing after a failed parse would smuggle `mailto:a@b.com` into a bogus web host.
    private static func needsScheme(_ raw: String) -> Bool {
        if raw.contains("://") { return false }
        guard let colon = raw.firstIndex(of: ":") else { return true }
        guard let slash = raw.firstIndex(of: "/") else { return false }
        return colon > slash
    }
}
