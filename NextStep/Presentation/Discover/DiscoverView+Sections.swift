import SwiftUI

/// The list under the filter: empty, filtered-empty, or the two eligibility groups.
///
/// Three members of one screen, so they live as members of `DiscoverView` rather than as types.
/// The cards they lay out (`EligibleJobCard`, `IneligibleJobRow`, the empty states) are in
/// `Component/` — those take data, not this view model.
extension DiscoverView {
    @ViewBuilder
    var groupedJobs: some View {
        if viewModel.jobs.isEmpty {
            DiscoverEmptyState {
                Task { await viewModel.refresh() }
            }
        } else if viewModel.visibleJobs.isEmpty {
            FilteredEmptyState(
                sampleCount: viewModel.remotiveCount,
                totalCount: viewModel.jobs.count
            ) {
                viewModel.onlyInternships = false
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                eligibleJobs
                ineligibleJobs
            }
        }
    }

    /// Resolved once per read; matching never persists the dictionary.
    private var skillDictionary: SkillDictionary? {
        container.matchingLexicon?.skillDictionary
    }

    private var eligibleJobs: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("适合你")
                    .font(.title3.bold())
                Spacer(minLength: 8)
                if viewModel.matchAvailability == .ready, !viewModel.eligibleJobs.isEmpty {
                    Text("\(viewModel.eligibleJobs.count) 条")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if viewModel.eligibleJobs.isEmpty {
                EligibleInlineEmptyState()
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(viewModel.eligibleJobs, id: \.job.id) { item in
                        NavigationLink(value: DiscoverRoute.jobDetail(jobID: item.job.id)) {
                            EligibleJobCard(
                                item: item,
                                availability: viewModel.matchAvailability,
                                skillDictionary: skillDictionary
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var ineligibleJobs: some View {
        if !viewModel.ineligibleJobs.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("不符合条件 · \(viewModel.ineligibleJobs.count) 条")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                LazyVStack(spacing: 8) {
                    ForEach(viewModel.visibleIneligibleJobs, id: \.job.id) { item in
                        NavigationLink(value: DiscoverRoute.jobDetail(jobID: item.job.id)) {
                            IneligibleJobRow(
                                item: item,
                                availability: viewModel.matchAvailability
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if viewModel.hasMoreIneligible {
                    Button {
                        viewModel.toggleIneligibleExpansion()
                    } label: {
                        Text(
                            viewModel.isShowingAllIneligible
                                ? "收起"
                                : "展开全部 \(viewModel.ineligibleJobs.count) 条"
                        )
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(uiColor: .secondarySystemFill))
                        )
                        .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
