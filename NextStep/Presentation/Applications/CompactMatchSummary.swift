import SwiftUI

/// Compact match summary under an application's associated posting (recomputed, never persisted).
struct CompactMatchSummary: View {
    let match: MatchResult

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if case .ineligible(let reason) = match.eligibility {
                HStack(spacing: 8) {
                    MatchScorePill(text: "不符合", tint: .secondary)
                    Text(reason.displayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.red)
                }
            } else {
                HStack(spacing: 8) {
                    MatchScorePill(
                        text: MatchCardPresenter.scoreText(for: match) ?? "—",
                        tint: match.band?.tint ?? .secondary
                    )
                    if let band = match.band {
                        Text(band.displayName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(band.tint)
                    }
                    Text(MatchCardPresenter.matchCountText(for: match))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text(match.reason)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
    }
}
