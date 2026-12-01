import os
import SwiftUI

/// The failed-load screen: one message and one retry, nothing the ViewModel does not already own.
extension ApplicationDetailView {
    var failureState: some View {
        ContentUnavailableView {
            Label("加载失败", systemImage: "exclamationmark.triangle")
        } description: {
            Text("加载失败，请稍后重试")
        } actions: {
            Button("重试") {
                viewModel.load()
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
