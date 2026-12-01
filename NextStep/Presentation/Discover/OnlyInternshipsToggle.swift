import UIKit
import SwiftUI

struct OnlyInternshipsToggle: View {
    @Bindable var viewModel: DiscoverViewModel

    var body: some View {
        Toggle(isOn: $viewModel.onlyInternships) {
            VStack(alignment: .leading, spacing: 2) {
                Text("只看实习")
                    .font(.subheadline.weight(.semibold))
                Text("只影响列表显示，不改变匹配")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .tint(.accentColor)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}
