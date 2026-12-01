import SwiftUI

/// The bar pinned under the JD: one import action, plus the pivot to an existing application.
///
/// A member of the screen rather than a component: its three branches are
/// `JobDetailViewModel.importAction`, which belongs to this screen alone.
extension JobDetailView {
    func importCTA(_ viewModel: JobDetailViewModel, onTap: @escaping () -> Void) -> some View {
        VStack(spacing: 8) {
            if case .viewExisting = viewModel.importAction {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("已有进行中的申请")
                            .font(.subheadline.weight(.semibold))
                        Text("不会重复创建记录")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Button("查看", action: onTap)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
            } else {
                if viewModel.importRequiresConfirmation {
                    Text("此岗位已有已结束的申请，导入会新建一条记录。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: onTap) {
                    HStack(spacing: 8) {
                        if viewModel.isImporting {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(viewModel.importRequiresConfirmation ? "再次导入为申请" : "导入为申请")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.accentColor)
                    )
                    .foregroundStyle(Color.white)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isImporting)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }
}
