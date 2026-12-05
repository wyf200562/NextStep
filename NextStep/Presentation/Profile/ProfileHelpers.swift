import Foundation

/// Editable snapshot of the single `UserProfile`. `skills` holds canonical `Skill.name` values only;
/// the dates and the graduation year are display-only and never feed the match score.
nonisolated struct ProfileDraft: Equatable, Sendable {
    var skills: [String] = []
    var targetRoles: [String] = []
    var preferredLocations: [String] = []
    var timeZoneIdentifier: String = TimeZone.current.identifier
    var availableFrom: Date?
    var availableUntil: Date?
    var graduationYear: Int?

    init(
        skills: [String] = [],
        targetRoles: [String] = [],
        preferredLocations: [String] = [],
        timeZoneIdentifier: String = TimeZone.current.identifier,
        availableFrom: Date? = nil,
        availableUntil: Date? = nil,
        graduationYear: Int? = nil
    ) {
        self.skills = skills
        self.targetRoles = targetRoles
        self.preferredLocations = preferredLocations
        self.timeZoneIdentifier = timeZoneIdentifier
        self.availableFrom = availableFrom
        self.availableUntil = availableUntil
        self.graduationYear = graduationYear
    }
}

nonisolated struct SkillCategoryGroup: Identifiable, Equatable, Sendable {
    let category: String
    let skills: [Skill]

    var id: String { category }
}

nonisolated enum SkillCatalog {
    static func groups(from skills: [Skill], matching query: String) -> [SkillCategoryGroup] {
        let normalizedQuery = MatchingTextNormalizer.normalize(query)
        let filtered = normalizedQuery.isEmpty
            ? skills
            : skills.filter { matches($0, normalizedQuery: normalizedQuery) }

        var categoryOrder: [String] = []
        var skillsByCategory: [String: [Skill]] = [:]
        for skill in filtered {
            if skillsByCategory[skill.category] == nil {
                categoryOrder.append(skill.category)
            }
            skillsByCategory[skill.category, default: []].append(skill)
        }

        return categoryOrder.map { category in
            SkillCategoryGroup(category: category, skills: skillsByCategory[category] ?? [])
        }
    }

    static func matches(_ skill: Skill, normalizedQuery: String) -> Bool {
        guard !normalizedQuery.isEmpty else { return true }
        if MatchingTextNormalizer.normalize(skill.name).contains(normalizedQuery) {
            return true
        }
        return skill.aliases.contains { $0.contains(normalizedQuery) }
    }
}

nonisolated enum TagList {
    static func normalized(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func appending(_ raw: String, to tags: [String]) -> [String] {
        guard let tag = normalized(raw) else { return tags }
        let isDuplicate = tags.contains {
            $0.compare(
                tag,
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: nil
            ) == .orderedSame
        }
        return isDuplicate ? tags : tags + [tag]
    }

    static func removing(_ tag: String, from tags: [String]) -> [String] {
        tags.filter { $0 != tag }
    }
}

nonisolated struct TimeZoneOption: Identifiable, Equatable, Sendable {
    let id: String
    let displayName: String
}

nonisolated enum TimeZoneCatalog {
    static let commonIdentifiers: [String] = [
        "Asia/Shanghai",
        "Asia/Hong_Kong",
        "Asia/Taipei",
        "Asia/Tokyo",
        "Asia/Seoul",
        "Asia/Singapore",
        "Asia/Kolkata",
        "Asia/Dubai",
        "Europe/London",
        "Europe/Paris",
        "Europe/Berlin",
        "Europe/Amsterdam",
        "Europe/Moscow",
        "America/New_York",
        "America/Chicago",
        "America/Denver",
        "America/Los_Angeles",
        "America/Toronto",
        "America/Vancouver",
        "America/Sao_Paulo",
        "Australia/Sydney",
        "Pacific/Auckland",
        "UTC",
    ]

    static func options(including identifier: String?) -> [TimeZoneOption] {
        var identifiers = commonIdentifiers
        if let identifier, !identifier.isEmpty, !identifiers.contains(identifier) {
            identifiers.insert(identifier, at: 0)
        }
        return identifiers.map { id in
            TimeZoneOption(id: id, displayName: displayName(for: id))
        }
    }

    static func displayName(for identifier: String) -> String {
        guard let zone = TimeZone(identifier: identifier) else { return identifier }
        let localized = zone.localizedName(for: .generic, locale: Locale(identifier: "zh_CN"))
        guard let localized, localized != identifier else { return identifier }
        return "\(localized)（\(identifier)）"
    }
}
