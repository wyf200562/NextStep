import SwiftUI
import UIKit

/// 进展 — three counts, each a shortcut to the matching applications filter.
///
/// A member of `DashboardView`: the filters it opens are the page's navigation, not a reusable
/// widget.
extension DashboardView {
    func progressCounts(_ snapshot: DashboardSnapshot) -> some View {
        section("进展") {
            HStack(spacing: 8) {
                countButton(snapshot.activeCount, label: "进行中", filter: .active, highlightsValue: false)
                countButton(
                    snapshot.upcomingCount,
                    label: "接下来 7 天",
                    filter: .upcoming,
                    highlightsValue: snapshot.upcomingCount > 0
                )
                countButton(snapshot.offerCount, label: "Offer", filter: .offer, highlightsValue: false)
            }
        }
    }

    func countButton(
        _ value: Int,
        label: String,
        filter: ApplicationListFilter,
        highlightsValue: Bool
    ) -> some View {
        Button {
            container.router.openApplications(filter: filter)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(value)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(highlightsValue ? Color.orange : Color.primary)
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(cardBackground)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label)：\(value)")
        .accessibilityHint("打开\(filter.displayName)筛选")
    }

    
}
