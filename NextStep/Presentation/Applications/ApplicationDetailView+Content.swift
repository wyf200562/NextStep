import os
import SwiftUI

/// The loaded list: header, next node, rounds, snapshot, notes and the associated posting.
///
/// A member of the screen — every row reads `viewModel`, and the two sections that depend on a
/// match (`nextNodeCard`, `matchSummaryRow`) read the same state.
extension ApplicationDetailView {
    func content(for application: Application) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(application.companyName)
                            .font(.title2.bold())
                        Spacer(minLength: 8)
                        ApplicationStatusBadge(status: application.status)
                    }
                    Text(application.roleTitle)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text("最近更新：\(ApplicationDateFormatting.monthDayTime(application.lastModifiedAt))")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        presentedSheet = .statusChange
                    } label: {
                        Label("变更状态", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .buttonStyle(.bordered)
                    .accessibilityHint("选择状态机允许的下一个状态")
                }
                .padding(.vertical, 4)
            }

            Section("下一个节点") {
                nextNodeCard
            }

            Section("面试轮次") {
                if viewModel.rounds.isEmpty {
                    Text("还没有面试轮次")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.rounds, id: \.id) { round in
                        Button {
                            roundBeingEdited = round
                            presentedSheet = .roundEditor
                        } label: {
                            roundRow(round)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            Button("删除", role: .destructive) {
                                roundPendingDeletion = round
                            }
                        }
                    }
                }

                Button {
                    roundBeingEdited = nil
                    presentedSheet = .roundEditor
                } label: {
                    Label("添加面试轮次", systemImage: "plus")
                }
            }

            Section("岗位快照") {
                LabeledContent("公司", value: application.companyName)
                LabeledContent("职位", value: application.roleTitle)
                if let jobURL = application.jobURL {
                    Link(destination: jobURL) {
                        Label("打开岗位链接", systemImage: "link")
                    }
                } else {
                    LabeledContent("岗位链接", value: "未填写")
                }
                LabeledContent("地点", value: application.location ?? "未填写")
            }

            Section("备注") {
                if let notes = application.notes, !notes.isEmpty {
                    Text(notes)
                } else {
                    Text("暂无备注")
                        .foregroundStyle(.secondary)
                }
            }

            // Associated posting summary (ticket 21) and its recomputed compact match summary
            // (ticket 22). When the posting is missing, the snapshot sections above remain the
            // only source and no match summary renders.
            if let summary = ApplicationJobPostingSummary(jobPosting: application.jobPosting) {
                Section("关联岗位") {
                    LabeledContent("职位", value: summary.title)
                    LabeledContent("公司", value: summary.companyName)
                    LabeledContent("来源", value: summary.sourceName)
                    if let jobURL = summary.jobURL {
                        Link(destination: jobURL) {
                            Label("打开原岗位", systemImage: "link")
                        }
                    }
                    matchSummaryRow
                }
            }

            Section {
                Button {
                    presentedSheet = .statusHistory
                } label: {
                    Label("状态历史", systemImage: "clock.arrow.circlepath")
                }
            }
        }
        .alert(
            "是否标记为面试中？",
            isPresented: markAsInterviewBinding
        ) {
            Button("标记为面试中") {
                isShowingMarkAsInterviewPrompt = false
                viewModel.confirmMarkAsInterview()
            }
            Button("暂不", role: .cancel) {
                isShowingMarkAsInterviewPrompt = false
                viewModel.cancelMarkAsInterviewPrompt()
            }
        } message: {
            Text("已添加未来的面试轮次。")
        }
        .confirmationDialog(
            "删除这轮面试？",
            isPresented: isConfirmingRoundDeletion,
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let round = roundPendingDeletion {
                    viewModel.deleteRound(round)
                }
                roundPendingDeletion = nil
            }
            Button("取消", role: .cancel) {
                roundPendingDeletion = nil
            }
        } message: {
            Text("这轮面试会从申请中删除，此操作不可撤销。")
        }
    }

    /// Compact, recomputed match explanation for the associated posting; hidden when the profile
    /// gate is unmet or matching is unavailable, with a prompt instead.
    @ViewBuilder
    var matchSummaryRow: some View {
        switch viewModel.matchAvailability {
        case .ready:
            if let match = viewModel.matchResult {
                CompactMatchSummary(match: match)
            }
        case .profileIncomplete:
            Button {
                container.router.openProfile()
            } label: {
                Label("完善画像后查看匹配", systemImage: "person.crop.circle")
            }
        case .unavailable:
            Label("匹配暂不可用", systemImage: "sparkles.slash")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    /// The deadline rendered as the single node. The gate — no deadline or an ended status — and the
    /// copy come from `ApplicationNodeCopy`, the same call the list row makes.
    @ViewBuilder
    var nextNodeCard: some View {
        if let node = viewModel.nextNode {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "calendar.badge.clock")
                    .foregroundStyle(Color.orange)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(node.title)
                            .font(.subheadline.weight(.semibold))
                        if node.isOverdue {
                            Text(ApplicationNodeCopy.overdueText)
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.secondary.opacity(0.15)))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text(ApplicationDateFormatting.monthDayTime(node.date))
                }
            }
            .padding(.vertical, 2)
        } else {
            Text("还没有下一个节点")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.vertical, 2)
        }
    }
}
