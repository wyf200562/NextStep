import SwiftUI
import UIKit

/// The internship filter — the only filter this screen has.
///
/// It changes what the list shows and never touches matching, which is why it is a toggle on the
/// screen's own state rather than a component: nothing outside `DiscoverView` can render it.
extension DiscoverView {
    var internshipFilter: some View {
        @Bindable var viewModel = viewModel
        return Toggle(isOn: $viewModel.onlyInternships) {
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
