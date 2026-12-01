import SwiftUI

struct GroupedJobsSection: View {
    let viewModel: DiscoverViewModel
    let skillDictionary: SkillDictionary?
    let retry: () -> Void

    @ViewBuilder
    var body: some View {
        if viewModel.jobs.isEmpty {
            DiscoverEmptyState(retry: retry)
        } else if viewModel.visibleJobs.isEmpty {
            FilteredEmptyState(
                sampleCount: viewModel.remotiveCount,
                totalCount: viewModel.jobs.count
            ) {
                viewModel.onlyInternships = false
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                EligibleGroup(
                    viewModel: viewModel,
                    skillDictionary: skillDictionary
                )
                IneligibleGroup(viewModel: viewModel)
            }
        }
    }
}
