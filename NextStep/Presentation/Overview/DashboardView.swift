import SwiftUI
import UIKit

struct DashboardView: View {
    @Environment(AppContainer.self) private var container

    let snapshot: DashboardSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            overdueNotice(snapshot.overdueCount)
            events(snapshot)
            progressCounts(snapshot)
            recentUpdates(snapshot)
        }
    }

    // MARK: - Overdue notice

    @ViewBuilder
    private func overdueNotice(_ count: Int) -> some View {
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
    private func events(_ snapshot: DashboardSnapshot) -> some View {
        if snapshot.hasEvents {
            if !snapshot.todayEvents.isEmpty {
                section("今天") {
                    eventCard(snapshot.todayEvents)
                }
            }
            if !snapshot.upcomingEvents.isEmpty {
                section(ApplicationListFilter.upcoming.displayName) {
                    eventCard(snapshot.upcomingEvents)
                }
            }
        } else {
            section(ApplicationListFilter.upcoming.displayName) {
                Text("\(ApplicationListFilter.upcoming.displayName)没有节点。去 Discover 看看新岗位。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(cardBackground)
            }
        }
    }

    private func eventCard(_ events: [DashboardEvent]) -> some View {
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

    // MARK: - Progress counts

    private func progressCounts(_ snapshot: DashboardSnapshot) -> some View {
        section("进展") {
            HStack(spacing: 8) {
                countButton(snapshot.activeCount, label: "进行中", filter: .active, highlightsValue: false)
                countButton(
                    snapshot.upcomingCount,
                    label: ApplicationListFilter.upcoming.displayName,
                    filter: .upcoming,
                    highlightsValue: snapshot.upcomingCount > 0
                )
                countButton(snapshot.offerCount, label: "Offer", filter: .offer, highlightsValue: false)
            }
        }
    }

    private func countButton(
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

    // MARK: - Recent updates

    private func recentUpdates(_ snapshot: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("最近更新")
                    .font(.headline)
                Spacer()
                Button("查看全部") {
                    container.router.openApplications(filter: .all)
                }
                .font(.subheadline)
            }

            VStack(spacing: 0) {
                ForEach(snapshot.recentApplications.indices, id: \.self) { index in
                    let application = snapshot.recentApplications[index]
                    Button {
                        container.router.openApplication(application.id)
                    } label: {
                        DashboardRecentRow(application: application)
                    }
                    .buttonStyle(.plain)

                    if index < snapshot.recentApplications.count - 1 {
                        Divider().padding(.leading, 14)
                    }
                }
            }
            .background(cardBackground)
        }
    }

    // MARK: - Pieces

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content()
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(uiColor: .secondarySystemGroupedBackground))
    }
}
