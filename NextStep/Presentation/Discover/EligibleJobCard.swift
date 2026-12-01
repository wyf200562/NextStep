import UIKit
import SwiftUI

struct EligibleJobCard: View {
    let item: DiscoverJobItem
    let availability: MatchAvailability
    let skillDictionary: SkillDictionary?

    private var job: JobPosting { item.job }

    private var presentation: MatchCardPresentation {
        MatchCardPresenter.eligible(
            match: item.match,
            availability: availability,
            dictionary: skillDictionary
        )
    }

    private var bandTint: Color {
        item.match?.band?.tint ?? .secondary
    }

    private var metadata: String {
        var parts: [String] = []
        if let location = job.location, !location.isEmpty {
            parts.append(location)
        }
        if let type = JobTypeOption.displayName(forJobType: job.jobType) {
            parts.append(type)
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                CompanyInitials(name: job.companyName)

                VStack(alignment: .leading, spacing: 2) {
                    Text(job.companyName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(job.title)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }

                Spacer(minLength: 6)

                if let scoreText = presentation.scoreText {
                    MatchScorePill(text: scoreText, tint: bandTint)
                }
            }

            HStack(spacing: 6) {
                if !metadata.isEmpty {
                    Text(metadata)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                DiscoverSourceBadge(method: job.intakeMethod)
                if presentation.isLowConfidence {
                    Text("低置信度")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.orange.opacity(0.15)))
                        .foregroundStyle(Color.orange)
                }
                Spacer(minLength: 0)
            }

            if let bandText = presentation.bandText {
                HStack(spacing: 6) {
                    Text(bandText)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(bandTint)
                    if let countText = presentation.matchCountText {
                        Text("· \(countText)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if !presentation.matchedTags.isEmpty || !presentation.missingTags.isEmpty {
                MatchSkillTagFlow(
                    tags: presentation.matchedTags + presentation.missingTags,
                    extraMatchedCount: presentation.extraMatchedCount,
                    extraMissingCount: presentation.extraMissingCount
                )
            }

            if let fallbackMessage = presentation.fallbackMessage, !fallbackMessage.isEmpty {
                Text(fallbackMessage)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            } else if let reason = presentation.reason {
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color(uiColor: .separator).opacity(0.35), lineWidth: 0.5)
        )
    }
}
