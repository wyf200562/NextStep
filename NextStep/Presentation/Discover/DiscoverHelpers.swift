import Foundation

struct DiscoverJobItem {
    let job: JobPosting
    let match: MatchResult?
    let eligibility: Eligibility
}

struct DiscoverJobGroups {
    let eligible: [DiscoverJobItem]
    let ineligible: [DiscoverJobItem]

    static let empty = DiscoverJobGroups(eligible: [], ineligible: [])
}

enum DiscoverJobGrouping {
    static func make(
        jobs: [JobPosting],
        matches: [String: MatchResult],
        verdicts: [String: JobVerdict],
        availability: MatchAvailability,
        onlyInternships: Bool
    ) -> DiscoverJobGroups {
        let visibleJobs = onlyInternships
            ? jobs.filter { verdicts.isInternship($0) }
            : jobs

        var items: [DiscoverJobItem] = []
        items.reserveCapacity(visibleJobs.count)
        for job in visibleJobs {
            guard let verdict = verdicts[job.identityKey] else { continue }
            items.append(DiscoverJobItem(
                job: job,
                match: matches[job.identityKey],
                eligibility: verdict.eligibility
            ))
        }

        var eligible: [DiscoverJobItem] = []
        var ineligible: [DiscoverJobItem] = []
        for item in items {
            switch item.eligibility {
            case .eligible:
                eligible.append(item)
            case .ineligible:
                ineligible.append(item)
            }
        }

        eligible.sort { eligiblePrecedes($0, $1, availability: availability) }
        ineligible.sort(by: ineligiblePrecedes)

        return DiscoverJobGroups(eligible: eligible, ineligible: ineligible)
    }

    // MARK: - Ordering

    private static func eligiblePrecedes(
        _ lhs: DiscoverJobItem,
        _ rhs: DiscoverJobItem,
        availability: MatchAvailability
    ) -> Bool {
        if availability == .ready {
            let lhsScore = lhs.match?.score ?? Int.min
            let rhsScore = rhs.match?.score ?? Int.min
            if lhsScore != rhsScore { return lhsScore > rhsScore }

            let lhsMatched = lhs.match?.matchedSkills.count ?? 0
            let rhsMatched = rhs.match?.matchedSkills.count ?? 0
            if lhsMatched != rhsMatched { return lhsMatched > rhsMatched }
        }
        return publishedAtPrecedes(lhs.job, rhs.job)
    }

    private static func publishedAtPrecedes(_ lhs: JobPosting, _ rhs: JobPosting) -> Bool {
        switch (lhs.publishedAt, rhs.publishedAt) {
        case let (lhsDate?, rhsDate?) where lhsDate != rhsDate:
            return lhsDate > rhsDate
        case (nil, .some):
            return false
        case (.some, nil):
            return true
        default:
            return lhs.identityKey < rhs.identityKey
        }
    }

    private static func ineligiblePrecedes(_ lhs: DiscoverJobItem, _ rhs: DiscoverJobItem) -> Bool {
        if lhs.job.createdAt != rhs.job.createdAt {
            return lhs.job.createdAt > rhs.job.createdAt
        }
        return lhs.job.identityKey < rhs.job.identityKey
    }
}
