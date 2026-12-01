import SwiftUI

/// The form itself: required fields, optional fields, the save error, and the save button.
///
/// A member of the screen, not a component: every field is a binding into `ManualImportViewModel`,
/// and the screen decides what happens after a save. Fields that stand alone are the plain
/// `TextField` / `Picker` pairings — there is nothing to extract yet.
extension ManualImportView {
    func importForm(
        _ viewModel: ManualImportViewModel,
        onSaved: @escaping (UUID) -> Void
    ) -> some View {
        @Bindable var viewModel = viewModel
        return Form {
            Section {
                field("岗位标题 *", text: $viewModel.title, error: viewModel.error(for: .title))
                field("公司 *", text: $viewModel.companyName, error: viewModel.error(for: .companyName))
                VStack(alignment: .leading, spacing: 4) {
                    TextField("JD 正文 *", text: $viewModel.descriptionPlainText, axis: .vertical)
                        .lineLimit(6...14)
                    inlineError(viewModel.error(for: .descriptionPlainText))
                }
            } header: {
                Text("必填")
            } footer: {
                Text("岗位类型留空时，标题含 intern / 实习会自动保存为实习。")
            }

            Section("可选") {
                TextField("地点", text: $viewModel.location)
                VStack(alignment: .leading, spacing: 4) {
                    TextField("岗位链接（https://…）", text: $viewModel.jobURLText)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    inlineError(viewModel.error(for: .jobURL))
                }
                Picker("岗位类型", selection: $viewModel.jobType) {
                    ForEach(JobTypeOption.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                TextField("标签（用逗号分隔）", text: $viewModel.tagsText)
            }

            if let message = viewModel.saveErrorMessage {
                Section {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task {
                        if let jobID = await viewModel.save() {
                            onSaved(jobID)
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Spacer()
                        if viewModel.isSaving {
                            ProgressView()
                        }
                        Text(viewModel.isSaving ? "保存中…" : "保存岗位")
                            .font(.headline)
                        Spacer()
                    }
                }
                .disabled(viewModel.isSaving)
            }
        }
    }

    @ViewBuilder
    private func field(_ title: String, text: Binding<String>, error: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(title, text: text)
            inlineError(error)
        }
    }

    @ViewBuilder
    private func inlineError(_ message: String?) -> some View {
        if let message {
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
        }
    }
}
