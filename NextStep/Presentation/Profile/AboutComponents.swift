import os
import SwiftUI

/// The `#if DEBUG` section behind 「清空演示数据」. It reads the container directly, which is why it
/// is the one piece of the about screen that only exists in debug builds.

#if DEBUG
/// Debug-only destructive action so the golden path can be demonstrated repeatedly.
///
/// Release builds compile this section out, which is why the container environment is only read
/// inside the `#if DEBUG` view.
struct DebugDemoDataSection: View {
    @Environment(AppContainer.self) private var container
    @State private var isConfirming = false
    @State private var isResetting = false
    @State private var successMessage: String?
    @State private var failureMessage: String?

    var body: some View {
        Section {
            Button(role: .destructive) {
                isConfirming = true
            } label: {
                Label("清空演示数据", systemImage: "trash")
            }
            .disabled(isResetting)

            if isResetting {
                ProgressView("正在清空…")
            }

            if let successMessage {
                Label(successMessage, systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("调试")
        } footer: {
            Text("删除本机全部申请、岗位、面试轮次、状态历史与画像，并重置 Remotive 刷新配额。仅 Debug 构建可见；重新启动 App 后完全回到首次启动状态。")
        }
        .confirmationDialog(
            "清空全部本地数据？",
            isPresented: $isConfirming,
            titleVisibility: .visible
        ) {
            Button("清空演示数据", role: .destructive, action: clear)
        } message: {
            Text("此操作不可撤销。")
        }
        .alert(
            "清空失败",
            isPresented: Binding(
                get: { failureMessage != nil },
                set: { isPresented in
                    if !isPresented { failureMessage = nil }
                }
            )
        ) {
            Button("好", role: .cancel) { failureMessage = nil }
        } message: {
            Text(failureMessage ?? "")
        }
    }

    private func clear() {
        isResetting = true
        successMessage = nil
        defer { isResetting = false }

        do {
            try container.resetDemoData()
            successMessage = "已清空演示数据，重启 App 后完全回到首次启动状态。"
            AppLogger.app.info("Cleared all demo data from the debug 关于 action")
        } catch {
            AppLogger.app.error(
                "Failed to clear demo data: \(error.localizedDescription, privacy: .public)"
            )
            failureMessage = "清空失败，请重试。"
        }
    }
}
#endif
