import SwiftUI

/// What the two 添加 buttons do: hand the text field to the ViewModel, then clear it.
///
/// Split from the layout because it changes state and draws nothing (ADR-0004 keeps the
/// judgement in the ViewModel; the field's own text is the only thing touched here).
extension ProfileView {
    func addTargetRole() {
        viewModel.addTargetRole(newTargetRole)
        newTargetRole = ""
    }

    func addPreferredLocation() {
        viewModel.addPreferredLocation(newPreferredLocation)
        newPreferredLocation = ""
    }
}
