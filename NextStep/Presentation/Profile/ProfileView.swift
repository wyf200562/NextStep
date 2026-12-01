import SwiftData
import SwiftUI

/// The 我的 tab form.
///
/// The ViewModel is created and owned by `ProfileTabView` so the tab can confirm before leaving
/// with unsaved edits. All writes go through `ProfileViewModel` → `UserProfileRepository`.
struct ProfileView: View {
    @Bindable var viewModel: ProfileViewModel

    @State var newTargetRole = ""
    @State var newPreferredLocation = ""
    @State var isShowingSkillPicker = false

    var body: some View {
        Group {
            if let loadErrorMessage = viewModel.loadErrorMessage {
                loadFailureState(message: loadErrorMessage)
            } else {
                form
            }
        }
        .navigationTitle("我的")
        .sheet(isPresented: $isShowingSkillPicker) {
            SkillPickerView(viewModel: viewModel)
        }
    }
}

#Preview {
    let container = try! AppContainer.makeInMemory()
    NavigationStack {
        ProfileView(
            viewModel: ProfileViewModel(
                repository: container.userProfileRepository,
                lexicon: try? MatchingLexiconLoader().load()
            )
        )
    }
    .modelContainer(container.modelContainer)
}
