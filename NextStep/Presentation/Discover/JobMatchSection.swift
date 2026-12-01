import SwiftUI

/// The job detail match region, inserted between the header and the JD.
///
/// Variant A: four states — profile gate, eligible (score hero), ineligible (danger banner only),
/// and matching unavailable. Everything here is derived from the injected match provider; nothing
/// is persisted.
struct JobMatchSection: View {
    let availability: MatchAvailability
    let match: MatchResult?
    let skillDictionary: SkillDictionary?
    let onOpenProfile: () -> Void

    @ViewBuilder
    var body: some View {
        switch availability {
        case .profileIncomplete:
            ProfileGateCard(onOpenProfile: onOpenProfile)
        case .unavailable:
            MatchUnavailableCard()
        case .ready:
            if let match {
                VStack(alignment: .leading, spacing: 10) {
                    if case .ineligible(let reason) = match.eligibility {
                        IneligibleMatchCard(
                            match: match,
                            reason: reason,
                            skillDictionary: skillDictionary
                        )
                    } else {
                        EligibleMatchCard(match: match, skillDictionary: skillDictionary)
                    }

                    if match.confidence == .low {
                        LowConfidenceBanner()
                    }
                }
            } else {
                MatchUnavailableCard()
            }
        }
    }
}
