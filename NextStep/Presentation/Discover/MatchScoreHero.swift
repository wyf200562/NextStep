import SwiftUI

/// The large detail-screen hero: score out of 100, band, confidence and match count.
struct MatchScoreHero: View {
    let match: MatchResult

    private var band: MatchBand? { match.band }
    private var tint: Color { band?.tint ?? .secondary }
    private var scoreText: String { MatchCardPresenter.scoreText(for: match) ?? "—" }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(scoreText)
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                    Text("/100")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    if let band {
                        Text(band.displayName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(band.tint)
                    }
                    if match.confidence == .low {
                        Text("低置信度")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.orange.opacity(0.15)))
                            .foregroundStyle(Color.orange)
                    }
                }
                Text(MatchCardPresenter.matchCountText(for: match))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(match.reason)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
