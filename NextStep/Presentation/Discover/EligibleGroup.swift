import SwiftUI

struct EligibleGroup: View {
    let viewModel: DiscoverViewModel
    let skillDictionary: SkillDictionary?

    var body: some View {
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
}
