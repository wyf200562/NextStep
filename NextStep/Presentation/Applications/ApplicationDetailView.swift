import os
import SwiftUI

/// Application detail: header, next-node card, snapshot fields, notes, edit, delete, and the status
/// flow. All state flows through `ApplicationDetailViewModel`; the status sheet consumes the same
/// state-machine-backed targets and confirmation flags.
struct ApplicationDetailView: View {
    /// One sheet binding for both presentations avoids SwiftUI's multiple-`.sheet` limitation.
    enum PresentedSheet: String, Identifiable {
        case editor
        case statusChange
        case roundEditor
        case statusHistory

        var id: String { rawValue }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(AppContainer.self) var container
    @State var viewModel: ApplicationDetailViewModel
    @State var presentedSheet: PresentedSheet?
    @State var roundBeingEdited: InterviewRound?
    @State var isShowingMarkAsInterviewPrompt = false
    @State private var isConfirmingDelete = false
    @State var roundPendingDeletion: InterviewRound?

    init(container: AppContainer, applicationID: UUID) {
        _viewModel = State(initialValue: ApplicationDetailViewModel(
            repository: container.applicationRepository,
            dateProvider: container.dateProvider,
            applicationID: applicationID,
            matchProvider: container.matchProvider
        ))
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .idle, .loading:
                ProgressView("正在加载…")
            case .loaded(let application):
                content(for: application)
            case .failed:
                failureState
            }
        }
        .navigationTitle("申请详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.application != nil {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("编辑") {
                        presentedSheet = .editor
                    }
                    Button("删除", role: .destructive) {
                        isConfirmingDelete = true
                    }
                }
            }
        }
        .task {
            if case .idle = viewModel.state {
                viewModel.load()
            }
        }
        .sheet(item: $presentedSheet, onDismiss: {
            // Present the prompt only after the editor sheet is gone; presenting it from inside
            // the sheet can be swallowed by the still-visible dismissal.
            if viewModel.isPromptingMarkAsInterview {
                isShowingMarkAsInterviewPrompt = true
            }
        }) { sheet in
            switch sheet {
            case .editor:
                if let application = viewModel.application {
                    ApplicationEditorView(container: container, application: application) { _ in
                        presentedSheet = nil
                        viewModel.refresh()
                    }
                }
            case .statusChange:
                ApplicationStatusChangeView(viewModel: viewModel)
            case .roundEditor:
                InterviewRoundEditorView(
                    container: container,
                    detailViewModel: viewModel,
                    round: roundBeingEdited
                ) {
                    presentedSheet = nil
                    roundBeingEdited = nil
                }
            case .statusHistory:
                if let application = viewModel.application {
                    StatusHistorySheet(
                        repository: container.applicationRepository,
                        applicationID: application.id
                    )
                }
            }
        }
        .confirmationDialog(
            "删除这份申请？",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if viewModel.delete() {
                    dismiss()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("面试轮次和状态历史会一起删除，关联岗位会保留。")
        }
        .alert("操作失败", isPresented: actionErrorBinding) {
            Button("好", role: .cancel) {
                viewModel.clearActionError()
            }
        } message: {
            Text(viewModel.actionErrorMessage ?? "")
        }
    }

    /// Alerts are suppressed while a sheet is up; sheets show their own inline error.
    private var actionErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.actionErrorMessage != nil && presentedSheet == nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.clearActionError()
                }
            }
        )
    }
}
