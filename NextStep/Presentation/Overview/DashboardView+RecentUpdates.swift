import SwiftUI
import UIKit

/// 最近更新 — the tail of the board, five rows deep by the builder's choice.
///
/// A member of `DashboardView`, not a component: the rows come from the snapshot in order.
extension DashboardView {
    func recentUpdates(_ snapshot: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("最近更新")
                    .font(.headline)
                Spacer()
                Button("查看全部") {
                    container.router.openApplications(filter: .all)
                }
                .font(.subheadline)
            }

            VStack(spacing: 0) {
                ForEach(snapshot.recentApplications.indices, id: \.self) { index in
                    let application = snapshot.recentApplications[index]
                    Button {
                        container.router.openApplication(application.id)
                    } label: {
                        DashboardRecentRow(application: application)
                    }
                    .buttonStyle(.plain)

                    if index < snapshot.recentApplications.count - 1 {
                        Divider().padding(.leading, 14)
                    }
                }
            }
            .background(cardBackground)
        }
    }

    
}
