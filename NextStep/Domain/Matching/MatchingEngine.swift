import Foundation
import os

nonisolated struct ResolvedProfile: Sendable, Equatable {
    let skillIDs: Set<SkillID>
    let targetRoles: [String]
    let preferredLocations: [String]
    let timeZoneIdentifier: String?
}

/// Entry points are `@MainActor` only because they read `@Model` stored properties, which the macro
/// isolates to the main actor; the computation itself is pure and synchronous.
nonisolated struct MatchingEngine: Sendable {
    // The profile gate lives here so `MatchService` and direct callers share one rule.
    static let minimumResolvableSkills = 3

    private static let partialDirectionScore = 15
    private static let unknownDirectionScore = 10
    private static let unknownLocationScore = 5
    private static let missingLocationScore = 0
    private static let internshipJobTypeScore = 10
    private static let unknownJobTypeScore = 5
    private static let nonInternshipJobTypeScore = 0

    /// The profile gate's skill half: the distinct lexicon skills named in `skills`.
    func resolvableSkillIDs(for skills: [String], in lexicon: SkillLexicon) -> Set<SkillID> {
        var skillIDs: Set<SkillID> = []
        for rawName in skills {
            let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }
            if let skill = lexicon.skill(named: name) {
                skillIDs.insert(skill.id)
            } else {
                AppLogger.matching.debug(
                    "Unknown profile skill '\(name, privacy: .public)' ignored"
                )
            }
        }
        return skillIDs
    }

    @MainActor
    func resolveProfile(_ profile: UserProfile, dictionary: SkillLexicon) -> ResolvedProfile? {
        let skillIDs = resolvableSkillIDs(for: profile.skills, in: dictionary)

        let targetRoles = profile.targetRoles
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let preferredLocations = profile.preferredLocations
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard skillIDs.count >= Self.minimumResolvableSkills, !targetRoles.isEmpty else {
            return nil
        }
        return ResolvedProfile(
            skillIDs: skillIDs,
            targetRoles: targetRoles,
            preferredLocations: preferredLocations,
            timeZoneIdentifier: profile.timeZoneIdentifier
        )
    }

    @MainActor
    func evaluate(
        profile: UserProfile,
        job: JobPosting,
        lexicon: MatchingLexicon
    ) -> MatchResult? {
        guard let resolved = resolveProfile(profile, dictionary: lexicon.skillLexicon) else {
            return nil
        }
        return evaluate(profile: resolved, job: job, lexicon: lexicon)
    }

    @MainActor
    func evaluate(
        profile: ResolvedProfile,
        job: JobPosting,
        lexicon: MatchingLexicon
    ) -> MatchResult {
        let title = TextNormalizer.normalize(job.title)
        let tags = TextNormalizer.normalize(job.tags.joined(separator: " "))
        let description = TextNormalizer.normalize(job.descriptionPlainText)

        let scan = scanSkills(
            title: title,
            tags: tags,
            description: description,
            dictionary: lexicon.skillLexicon
        )
        let requiredSkillIDs = scan.requiredSkillIDs
        let matchedSkillIDs = requiredSkillIDs.filter { profile.skillIDs.contains($0) }
        let missingSkillIDs = requiredSkillIDs.filter { !profile.skillIDs.contains($0) }
        let matchedSkills = matchedSkillIDs.map { skill(for: $0, in: lexicon.skillLexicon) }
        let missingSkills = missingSkillIDs.map { skill(for: $0, in: lexicon.skillLexicon) }

        let hasDescription = !description.isEmpty
        let lowConfidence = !hasDescription || requiredSkillIDs.isEmpty
        let baseSkillScore = requiredSkillIDs.isEmpty
            ? 0
            : Int(
                (Double(MatchComponents.maxima.skills) * Double(matchedSkillIDs.count)
                    / Double(requiredSkillIDs.count)).rounded()
            )
        let skillScore = lowConfidence
            ? Int((Double(baseSkillScore) * 0.5).rounded())
            : baseSkillScore

        let directionScore = evaluateDirection(
            profile: profile,
            title: title,
            tags: tags,
            description: description,
            lexicon: lexicon.roleDirectionLexicon
        )
        let locationEvaluation = evaluateLocation(
            preferredLocations: profile.preferredLocations,
            timeZoneIdentifier: profile.timeZoneIdentifier,
            jobLocation: job.location,
            lexicon: lexicon.locationLexicon
        )
        let jobTypeEvaluation = evaluateJobType(jobType: job.jobTypeRaw, title: title)

        let components = MatchComponents(
            skills: skillScore,
            direction: directionScore,
            location: locationEvaluation.component,
            jobType: jobTypeEvaluation.component
        )
        let eligibility = eligibility(jobType: jobTypeEvaluation, location: locationEvaluation)
        let isEligible: Bool
        if case .eligible = eligibility {
            isEligible = true
        } else {
            isEligible = false
        }
        let confidence: Confidence = lowConfidence ? .low : .high
        let score = isEligible ? components.total : nil
        let band = isEligible ? Self.band(for: components.total) : nil
        let reason = makeReason(
            matchedSkillCount: matchedSkillIDs.count,
            requiredSkillCount: requiredSkillIDs.count,
            missingSkills: missingSkills,
            location: locationEvaluation,
            jobType: jobTypeEvaluation,
            eligibility: eligibility,
            confidence: confidence
        )

        return MatchResult(
            score: score,
            band: band,
            matchedSkills: matchedSkills,
            missingSkills: missingSkills,
            components: components,
            eligibility: eligibility,
            confidence: confidence,
            reason: reason,
            evidence: scan.evidence
        )
    }

    /// No profile gate and no skill scan. A missing profile or lexicon degrades to the job-type and
    /// title rule only; location is passed rather than guessed.
    @MainActor
    func eligibility(
        profile: UserProfile?,
        job: JobPosting,
        lexicon: MatchingLexicon?
    ) -> JobVerdict {
        let jobType = evaluateJobType(
            jobType: job.jobTypeRaw,
            title: TextNormalizer.normalize(job.title)
        )

        let location: LocationEvaluation
        if let profile, let lexicon {
            let preferredLocations = profile.preferredLocations
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            location = evaluateLocation(
                preferredLocations: preferredLocations,
                timeZoneIdentifier: profile.timeZoneIdentifier,
                jobLocation: job.location,
                lexicon: lexicon.locationLexicon
            )
        } else {
            location = LocationEvaluation(component: Self.unknownLocationScore, outcome: .unknown)
        }

        return JobVerdict(
            eligibility: eligibility(jobType: jobType, location: location),
            isInternship: jobType.outcome == .internship
        )
    }

    // MARK: - Skill scanning

    private struct EvidenceKey: Hashable {
        let skillID: SkillID
        let field: SkillMatchField
        let alias: String
    }

    private struct SkillScanResult {
        let requiredSkillIDs: [SkillID]
        let evidence: [SkillEvidence]
    }

    private func scanSkills(
        title: String,
        tags: String,
        description: String,
        dictionary: SkillLexicon
    ) -> SkillScanResult {
        let fields: [(SkillMatchField, String)] = [
            (.title, title),
            (.tags, tags),
            (.description, description),
        ]

        var hitSkillIDs: Set<SkillID> = []
        var evidence: [SkillEvidence] = []
        var seenEvidence: Set<EvidenceKey> = []

        for (field, text) in fields where !text.isEmpty {
            var claimedRanges: [Range<Int>] = []

            for entry in dictionary.aliasesInScanOrder {
                for range in WordBoundarySearch.occurrences(
                    of: entry.alias,
                    in: text,
                    ignoringCase: false
                ) {
                    let offsets = Self.offsets(of: range, in: text)
                    if claimedRanges.contains(where: { $0.overlaps(offsets) }) { continue }
                    claimedRanges.append(offsets)
                    hitSkillIDs.insert(entry.skillID)

                    let key = EvidenceKey(skillID: entry.skillID, field: field, alias: entry.alias)
                    if seenEvidence.insert(key).inserted {
                        evidence.append(
                            SkillEvidence(skillID: entry.skillID, field: field, matchedAlias: entry.alias)
                        )
                    }
                }
            }
        }

        let requiredSkillIDs = dictionary.skills.map(\.id).filter { hitSkillIDs.contains($0) }
        var dictionaryOrder: [SkillID: Int] = [:]
        for (index, skill) in dictionary.skills.enumerated() {
            dictionaryOrder[skill.id] = index
        }
        let fieldOrder: [SkillMatchField: Int] = [.title: 0, .tags: 1, .description: 2]

        evidence.sort { lhs, rhs in
            let lhsSkillIndex = dictionaryOrder[lhs.skillID] ?? Int.max
            let rhsSkillIndex = dictionaryOrder[rhs.skillID] ?? Int.max
            if lhsSkillIndex != rhsSkillIndex { return lhsSkillIndex < rhsSkillIndex }

            let lhsFieldIndex = fieldOrder[lhs.field] ?? Int.max
            let rhsFieldIndex = fieldOrder[rhs.field] ?? Int.max
            if lhsFieldIndex != rhsFieldIndex { return lhsFieldIndex < rhsFieldIndex }

            if lhs.matchedAlias.count != rhs.matchedAlias.count {
                return lhs.matchedAlias.count > rhs.matchedAlias.count
            }
            return lhs.matchedAlias < rhs.matchedAlias
        }

        return SkillScanResult(requiredSkillIDs: requiredSkillIDs, evidence: evidence)
    }

    private static func offsets(of range: Range<String.Index>, in text: String) -> Range<Int> {
        let start = text.distance(from: text.startIndex, to: range.lowerBound)
        let end = text.distance(from: text.startIndex, to: range.upperBound)
        return start..<end
    }

    // MARK: - Direction

    private func evaluateDirection(
        profile: ResolvedProfile,
        title: String,
        tags: String,
        description: String,
        lexicon: RoleDirectionLexicon
    ) -> Int {
        let titleTagsText = [title, tags].filter { !$0.isEmpty }.joined(separator: " ")
        let titleTagDirections = lexicon.directionIDs(in: titleTagsText)
        let descriptionDirections = lexicon.directionIDs(in: description)

        var targetFamilies: Set<String> = []
        var fallbackRoles: [String] = []
        for targetRole in profile.targetRoles {
            let normalized = TextNormalizer.normalize(targetRole)
            let families = lexicon.directionIDs(in: normalized)
            if families.isEmpty {
                fallbackRoles.append(normalized)
            } else {
                targetFamilies.formUnion(families)
            }
        }

        let familyHitsTitleTags = !targetFamilies.isEmpty
            && !targetFamilies.isDisjoint(with: titleTagDirections)
        let familyHitsDescription = !targetFamilies.isEmpty
            && !targetFamilies.isDisjoint(with: descriptionDirections)
        let fallbackHitsTitleTags = targetFallbackMatches(fallbackRoles, in: titleTagsText)
        let fallbackHitsDescription = targetFallbackMatches(fallbackRoles, in: description)

        if familyHitsTitleTags || fallbackHitsTitleTags {
            return MatchComponents.maxima.direction
        }
        if familyHitsDescription || fallbackHitsDescription {
            return Self.partialDirectionScore
        }
        if !titleTagDirections.isEmpty { return 0 }
        return Self.unknownDirectionScore
    }

    private func targetFallbackMatches(_ roles: [String], in text: String) -> Bool {
        guard !text.isEmpty else { return false }
        for role in roles where !role.isEmpty {
            if WordBoundarySearch.contains(role, in: text, ignoringCase: false) { return true }
            for token in Self.latinTokens(in: role) where !Self.fallbackStopWords.contains(token) {
                if WordBoundarySearch.contains(token, in: text, ignoringCase: false) { return true }
            }
        }
        return false
    }

    private static let fallbackStopWords: Set<String> = [
        "intern", "interns", "internship", "internships",
        "developer", "developers", "engineer", "engineers",
        "job", "jobs", "role", "roles", "position", "positions", "team", "teams",
    ]

    private static func latinTokens(in text: String) -> [String] {
        text.split { character in
            !(character.isASCII && (character.isLetter || character.isNumber))
        }
        .map(String.init)
        .filter { $0.count >= 2 }
    }

    // MARK: - Location

    private enum LocationOutcome: Equatable {
        case remote
        case matched
        case unknown
        case mismatch(regionNames: [String])
    }

    private struct LocationEvaluation {
        let component: Int
        let outcome: LocationOutcome
    }

    private func evaluateLocation(
        preferredLocations: [String],
        timeZoneIdentifier: String?,
        jobLocation: String?,
        lexicon: LocationLexicon
    ) -> LocationEvaluation {
        let normalizedLocation = TextNormalizer.normalize(jobLocation ?? "")
        guard !normalizedLocation.isEmpty else {
            return LocationEvaluation(component: Self.unknownLocationScore, outcome: .unknown)
        }

        let remoteID = LocationLexicon.remoteRegionID
        let allJobRegions = lexicon.regionIDs(in: normalizedLocation)
        let jobRegions = allJobRegions.subtracting([remoteID])
        if allJobRegions.contains(remoteID), jobRegions.isEmpty {
            return LocationEvaluation(component: MatchComponents.maxima.location, outcome: .remote)
        }

        var keywords: [String] = []
        for location in preferredLocations {
            let normalized = TextNormalizer.normalize(location)
            if !normalized.isEmpty { keywords.append(normalized) }
        }
        if let timeZoneIdentifier {
            for component in timeZoneIdentifier.split(separator: "/") {
                let normalized = TextNormalizer.normalize(
                    String(component).replacingOccurrences(of: "_", with: " ")
                )
                if !normalized.isEmpty { keywords.append(normalized) }
            }
        }
        var seenKeywords: Set<String> = []
        keywords = keywords.filter { seenKeywords.insert($0).inserted }

        guard !keywords.isEmpty else {
            return LocationEvaluation(component: Self.unknownLocationScore, outcome: .unknown)
        }

        var userRegions: Set<String> = []
        for keyword in keywords {
            userRegions.formUnion(lexicon.regionIDs(in: keyword))
        }

        let jobHasRegionRestriction = !jobRegions.isEmpty
        for keyword in keywords {
            let keywordRegions = lexicon.regionIDs(in: keyword)
            if jobHasRegionRestriction, keywordRegions.contains(remoteID) { continue }
            if WordBoundarySearch.contains(keyword, in: normalizedLocation, ignoringCase: false) {
                return LocationEvaluation(
                    component: MatchComponents.maxima.location,
                    outcome: .matched
                )
            }
        }

        guard !jobRegions.isEmpty else {
            return LocationEvaluation(component: Self.unknownLocationScore, outcome: .unknown)
        }

        for jobRegion in jobRegions {
            for userRegion in userRegions where lexicon.related(jobRegion, userRegion) {
                return LocationEvaluation(component: MatchComponents.maxima.location, outcome: .matched)
            }
        }

        let names = lexicon.regions.filter { jobRegions.contains($0.id) }.map(\.name)
        return LocationEvaluation(
            component: Self.missingLocationScore,
            outcome: .mismatch(regionNames: names)
        )
    }

    // MARK: - Job type

    private enum JobTypeOutcome: Equatable {
        case internship
        case unknown
        case nonInternship(label: String)
    }

    private struct JobTypeEvaluation {
        let component: Int
        let outcome: JobTypeOutcome
    }

    private func evaluateJobType(jobType: String?, title: String) -> JobTypeEvaluation {
        if let jobType = JobType.parsing(jobType) {
            return JobTypeEvaluation(
                component: jobType == .internship
                    ? Self.internshipJobTypeScore
                    : Self.nonInternshipJobTypeScore,
                outcome: jobType == .internship
                    ? .internship
                    : .nonInternship(label: jobType.displayName)
            )
        }

        if titleIndicatesInternship(title) {
            return JobTypeEvaluation(component: Self.internshipJobTypeScore, outcome: .internship)
        }
        return JobTypeEvaluation(component: Self.unknownJobTypeScore, outcome: .unknown)
    }

    private func titleIndicatesInternship(_ normalizedTitle: String) -> Bool {
        MatchingTextNormalizer.indicatesInternshipInTitle(normalizedTitle)
    }

    // MARK: - Result helpers

    private func eligibility(
        jobType: JobTypeEvaluation,
        location: LocationEvaluation
    ) -> Eligibility {
        if case .nonInternship = jobType.outcome {
            return .ineligible(reason: .notInternship)
        }
        if case .mismatch = location.outcome {
            return .ineligible(reason: .locationMismatch)
        }
        return .eligible
    }

    private static let strongBandThreshold = 75
    private static let mediumBandThreshold = 50

    private static func band(for score: Int) -> MatchBand {
        if score >= strongBandThreshold { return .strong }
        if score >= mediumBandThreshold { return .medium }
        return .low
    }

    private func skill(for id: SkillID, in lexicon: SkillLexicon) -> Skill {
        lexicon.skill(id: id) ?? Skill(id: id, name: id, aliases: [], category: "")
    }

    private func makeReason(
        matchedSkillCount: Int,
        requiredSkillCount: Int,
        missingSkills: [Skill],
        location: LocationEvaluation,
        jobType: JobTypeEvaluation,
        eligibility: Eligibility,
        confidence: Confidence
    ) -> String {
        let skillSummary: String
        if requiredSkillCount == 0 {
            skillSummary = "未识别到技能"
        } else {
            skillSummary = "匹配 \(matchedSkillCount)/\(requiredSkillCount) 项技能"
        }

        switch eligibility {
        case .eligible:
            var parts: [String] = [skillSummary]
            if !missingSkills.isEmpty {
                parts.append("缺少 \(missingSkills.map(\.name).joined(separator: "、"))")
            }
            parts.append("\(locationPhrase(location.outcome))，\(jobTypePhrase(jobType.outcome))")
            if confidence == .low { parts.append("低置信度") }
            return parts.joined(separator: "；") + "。"

        case .ineligible(let reason):
            var reasons: [String] = []
            if case .nonInternship(let label) = jobType.outcome {
                reasons.append("非实习（\(label)）")
            }
            if case .mismatch(let names) = location.outcome {
                let display = names.isEmpty ? "未知地区" : names.joined(separator: "、")
                reasons.append("地点不符（\(display)）")
            }
            if reasons.isEmpty { reasons.append(reason.displayName) }

            var parts: [String] = ["岗位不符合：\(reasons.joined(separator: "、"))", skillSummary]
            if confidence == .low { parts.append("低置信度") }
            return parts.joined(separator: "；") + "。"
        }
    }

    private func locationPhrase(_ outcome: LocationOutcome) -> String {
        switch outcome {
        case .remote: return "远程全球"
        case .matched: return "地点匹配"
        case .unknown: return "地点未知"
        case .mismatch: return "地点不符"
        }
    }

    private func jobTypePhrase(_ outcome: JobTypeOutcome) -> String {
        switch outcome {
        case .internship: return "实习岗位"
        case .unknown: return "岗位类型未知"
        case .nonInternship(let label): return "非实习（\(label)）"
        }
    }
}
