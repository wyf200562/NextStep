import SwiftUI
import UIKit

/// The two shapes every block on the board wears: a titled stack and the card background.
///
/// `internal` rather than `private` because `+Agenda` / `+Progress` / `+RecentUpdates` call
/// them: an extension in another file cannot see `private` members.
extension DashboardView {
    func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content()
        }
    }

    var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(uiColor: .secondarySystemGroupedBackground))
    }
}
