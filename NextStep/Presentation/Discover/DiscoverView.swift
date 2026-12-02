import SwiftUI
import UIKit


/// Discover tab: persistent sample-mode header, paste-a-JD entry, refresh loop, internship filter,
/// and the eligibility-grouped job list with match explanations.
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
                // The + is the only paste entry once jobs exist; the empty card and the blocking
                // state own theirs, so this must not appear alongside them.
                if viewModel.pasteEntryPlacement == .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink(value: DiscoverRoute.manualImport) {
                            Text("＋")
                                .font(.title3.weight(.semibold))
                        }
                        .accessibilityLabel("粘贴 JD")
                    }
                }
            }
            .task {
                guard !didLoad else { return }
                didLoad = true
                await viewModel.loadAndRefreshIfNeeded()
            }
            .onAppear {
                // Returning from the import form or a detail refresh shows newly saved jobs.
                // Matches are recomputed on every cache read, never persisted.
                guard didLoad else { return }
                viewModel.loadCachedJobs()
            }
    }

    private func content(_ viewModel: DiscoverViewModel) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                DiscoverSampleHeader(viewModel: viewModel)

                if let blocking = viewModel.blockingRefreshPrompt {
                    BlockingRefreshState(prompt: blocking) {
                        Task { await viewModel.refresh() }
                    }
                } else {
                    if viewModel.pasteEntryPlacement == .emptyCard {
                        PasteJobCard()
                    }

                    if let notice = viewModel.refreshNotice {
                        RefreshNoticeCard(prompt: notice) {
                            Task { await viewModel.refresh() }
                        }
                    }

                    if case .failed = viewModel.cacheState {
                        CacheErrorCard(
                            message: viewModel.cacheErrorMessage ?? "加载失败，请稍后重试"
                        ) {
                            viewModel.loadCachedJobs()
                        }
                    } else if viewModel.isInitialLoading {
                        ProgressView("正在获取岗位…")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else {
                        OnlyInternshipsToggle(viewModel: viewModel)
                        GroupedJobsSection(
                            viewModel: viewModel,
                            skillDictionary: container.matchingLexicon?.skillDictionary
                        ) {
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
