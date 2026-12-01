import UIKit
import SwiftUI

struct IneligibleGroup: View {
    let viewModel: DiscoverViewModel

    var body: some View {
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
