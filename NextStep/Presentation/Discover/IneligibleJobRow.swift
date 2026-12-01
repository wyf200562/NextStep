import UIKit
import SwiftUI

struct IneligibleJobRow: View {
    let item: DiscoverJobItem
    let availability: MatchAvailability

    private var job: JobPosting { item.job }

    private var presentation: IneligibleCardPresentation {
        MatchCardPresenter.ineligible(
            job: job,
            match: item.match,
            eligibility: item.eligibility,
            availability: availability
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(job.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("\(job.companyName) · \(presentation.sourceText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Text("不符合")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.red.opacity(0.12)))
                    .foregroundStyle(Color.red)
            }

            HStack(spacing: 4) {
                Text(presentation.reasonText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.red)
                if let skillCountText = presentation.skillCountText {
                    Text("· \(skillCountText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.red.opacity(0.18), lineWidth: 0.5)
        )
    }
}
