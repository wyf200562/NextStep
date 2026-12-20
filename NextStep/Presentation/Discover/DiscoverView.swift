import SwiftUI
import UIKit

struct DiscoverView: View {
    @Environment(AppContainer.self) private var container
    @State private var viewModel: DiscoverViewModel
    @State private var didLoad = false

    init(container: AppContainer) {
        _viewModel = State(initialValue: DiscoverViewModel(
            jobRepository: container.jobRepository,
            dateProvider: container.dateProvider,
            matchProvider: container.matchProvider
        ))
    }

    var body: some View {
        content(viewModel)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Discover")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if viewModel.pasteEntryPlacement == .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        NavigationLink(value: DiscoverRoute.manualImport) {
                            Label("粘贴 JD", systemImage: "plus")
                        }
                    }
                }
            }
            .task {
                guard !didLoad else { return }
                didLoad = true
                await viewModel.loadAndRefreshIfNeeded()
            }
            .onAppear {
                guard didLoad else { return }
                viewModel.loadCachedJobs()
            }
    }

    private func content(_ viewModel: DiscoverViewModel) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                DiscoverSampleHeader(viewModel: viewModel)

                if let blocking = viewModel.blockingRefreshPrompt {
                    DiscoverStateCard(
                        kind: .blockingRefresh(prompt: blocking) {
                            Task { await viewModel.refresh() }
                        }
                    )
                } else {
                    if viewModel.pasteEntryPlacement == .emptyCard {
                        PasteJobCard()
                    }

                    if let notice = viewModel.refreshNotice {
                        DiscoverStateCard(
                            kind: .refreshNotice(prompt: notice) {
                                Task { await viewModel.refresh() }
                            }
                        )
                    }

                    if case .failed = viewModel.cacheState {
                        DiscoverStateCard(
                            kind: .cacheError(
                                message: viewModel.cacheErrorMessage ?? "加载失败，请稍后重试"
                            ) {
                                viewModel.loadCachedJobs()
                            }
                        )
                    } else if viewModel.isInitialLoading {
                        ProgressView("正在获取岗位…")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else {
                        OnlyInternshipsToggle(viewModel: viewModel)
                        GroupedJobsSection(viewModel: viewModel) {
                            Task { await viewModel.refresh() }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .refreshable {
            await viewModel.refresh()
        }
    }
}
