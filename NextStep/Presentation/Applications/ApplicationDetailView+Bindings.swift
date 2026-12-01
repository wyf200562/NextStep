import os
import SwiftUI

/// The three derived bindings the alerts and dialogs drive.
///
/// They live off the main file because they are state plumbing, not layout: each one turns a
/// piece of `@State` into the `Bool` SwiftUI asks for, and writes back.
extension ApplicationDetailView {
    /// The mark-as-interview alert is shown only after the round editor sheet has fully dismissed.
    /// The alert buttons resolve the ViewModel intent explicitly; the binding only drives visibility.
    var markAsInterviewBinding: Binding<Bool> {
        Binding(
            get: { isShowingMarkAsInterviewPrompt },
            set: { isShowingMarkAsInterviewPrompt = $0 }
        )
    }

    /// Drives the round-delete confirmation from the row's pending round.
    var isConfirmingRoundDeletion: Binding<Bool> {
        Binding(
            get: { roundPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    roundPendingDeletion = nil
                }
            }
        )
    }

    /// Alerts are suppressed while a sheet is up; sheets show their own inline error.
    var actionErrorBinding: Binding<Bool> {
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
