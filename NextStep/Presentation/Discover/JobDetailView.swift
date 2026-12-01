import SwiftUI


/// Job detail: header facts, plain-text JD, source/backlink, and the import CTA.
///
/// Match explanation (gate, score hero, skills, JD highlighting) is ticket 22; the insertion point
/// between the header and the JD is marked below. Navigation stays in this view: the ViewModel only
/// returns application ids and the router performs cross-tab pushes.
struct JobDetailView: View {
    @Environment(AppContainer.self) private var container

    @State private var viewModel: JobDetailViewModel
    @State private var didLoad = false
    @State private var isConfirmingReimport = false

    init(container: AppContainer, jobID: UUID) {
        _viewModel = State(initialValue: JobDetailViewModel(
            jobRepository: container.jobRepository,
            applicationRepository: container.applicationRepository,
            dateProvider: container.dateProvider,
            jobID: jobID,
            matchProvider: container.matchProvider
        ))
    }

    var body: some View {
        content(viewModel)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("岗位详情")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                guard !didLoad else { return }
                didLoad = true
                viewModel.load()
            }
            .confirmationDialog(
                "再次导入为申请？",
                isPresented: $isConfirmingReimport,
                titleVisibility: .visible
            ) {
                Button("再次导入") {
                    performImport(confirmed: true, viewModel: viewModel)
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("这个岗位已有已结束的申请。导入会新建一条申请记录，不会修改旧记录。")
            }
            .alert("操作失败", isPresented: importErrorBinding) {
                Button("好", role: .cancel) {
                    viewModel.clearImportError()
                }
            } message: {
                Text(viewModel.importErrorMessage ?? "")
            }
    }

    // MARK: - States

    @ViewBuilder
    private func content(_ viewModel: JobDetailViewModel) -> some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView("正在加载…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            failureState(viewModel)
        case .loaded(let job):
            loadedContent(job, viewModel: viewModel)
        }
    }

    private func loadedContent(
        _ job: JobPosting,
        viewModel: JobDetailViewModel
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                JobHeaderCard(job: job)

                JobMatchSection(
                    availability: viewModel.matchAvailability,
                    match: viewModel.matchResult,
                    skillDictionary: container.matchingLexicon?.skillDictionary
                ) {
                    container.router.openProfile()
                }

                JobDescriptionCard(job: job, highlightSegments: jdHighlightSegments(job, viewModel: viewModel))
                JobSourceCard(job: job, remotiveSampleCount: viewModel.remotiveSampleCount)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .safeAreaInset(edge: .bottom) {
            ImportCTABar(viewModel: viewModel) {
                handleImportTapped(viewModel)
            }
        }
    }

    /// JD highlighting is display-only and only exists when a match result was computed.
    private func jdHighlightSegments(
        _ job: JobPosting,
        viewModel: JobDetailViewModel
    ) -> [JDHighlightSegment]? {
        guard viewModel.matchAvailability == .ready, let match = viewModel.matchResult else {
            return nil
        }
        let dictionary = container.matchingLexicon?.skillDictionary
        return JDHighlighter.segments(
            text: job.descriptionPlainText,
            matchedAliases: JDHighlighter.aliases(for: match.matchedSkills, dictionary: dictionary),
            missingAliases: JDHighlighter.aliases(for: match.missingSkills, dictionary: dictionary)
        )
    }

    private func failureState(_ viewModel: JobDetailViewModel) -> some View {
        ContentUnavailableView {
            Label("加载失败", systemImage: "exclamationmark.triangle")
        } description: {
            Text(viewModel.loadErrorMessage ?? "加载失败，请稍后重试")
        } actions: {
            Button("重试") {
                viewModel.load()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Import intents

    private func handleImportTapped(_ viewModel: JobDetailViewModel) {
        switch viewModel.importAction {
        case .viewExisting(let applicationID):
            container.router.openApplication(applicationID)
        case .importNew:
            performImport(confirmed: false, viewModel: viewModel)
        case .importAgain:
            isConfirmingReimport = true
        }
    }

    private func performImport(confirmed: Bool, viewModel: JobDetailViewModel) {
        guard let applicationID = viewModel.importApplication(confirmed: confirmed) else { return }
        container.router.openApplication(applicationID)
    }

    private var importErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.importErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.clearImportError()
                }
            }
        )
    }
}
