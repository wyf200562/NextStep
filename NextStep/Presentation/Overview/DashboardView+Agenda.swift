import SwiftUI
import UIKit

/// The agenda: the overdue row above it, then today and the next seven days.
///
/// A member of `DashboardView` rather than its own type: it reads the snapshot and the router,
/// and nothing else composes it.
extension DashboardView {
    /// One row above the agenda: past nodes leave the agenda, so their count lives here instead.
    /// Hidden when nothing is overdue.
    @ViewBuilder
    func overdueNotice(_ count: Int) -> some View {
        if count > 0 {
            Button {
                container.router.openApplications(filter: .all)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "clock.badge.exclamationmark")
                        .font(.subheadline)
                        .foregroundStyle(Color.orange)
                    Text("\(count) 个申请的节点已过，去更新")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(cardBackground)
            }
            .buttonStyle(.plain)
            .accessibilityHint("打开全部申请")
        }
    }

    // MARK: - Events

    @ViewBuilder
    func events(_ snapshot: DashboardSnapshot) -> some View {
        if snapshot.hasEvents {
            if !snapshot.todayEvents.isEmpty {
                section("今天") {
                    eventCard(snapshot.todayEvents)
                }
            }
            if !snapshot.upcomingEvents.isEmpty {
                section("接下来 7 天") {
                    eventCard(snapshot.upcomingEvents)
                }
            }
        } else {
            section("接下来 7 天") {
                Text("接下来 7 天没有节点。去 Discover 看看新岗位。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(cardBackground)
            }
        }
    }

    func eventCard(_ events: [DashboardEvent]) -> some View {
        VStack(spacing: 0) {
            ForEach(events.indices, id: \.self) { index in
                let event = events[index]
                Button {
                    container.router.openApplication(event.applicationID)
                } label: {
                    DashboardEventRow(
                        event: event,
                        now: container.dateProvider.now,
                        calendar: container.dateProvider.calendar
                    )
                }
                .buttonStyle(.plain)

                if index < events.count - 1 {
                    Divider().padding(.leading, 14)
                }
            }
        }
        .background(cardBackground)
    }

    
}
