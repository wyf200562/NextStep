import UIKit
import SwiftUI

struct BlockingRefreshState: View {
    let prompt: DiscoverViewModel.RefreshPrompt
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 38))
                .foregroundStyle(.orange)
            Text(prompt.title)
                .font(.title3.weight(.semibold))
            if let message = prompt.message, !message.isEmpty {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button(action: retry) {
                Text("重试")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: 280)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.accentColor)
                    )
                    .foregroundStyle(Color.white)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)

            NavigationLink(value: DiscoverRoute.manualImport) {
                Text("粘贴 JD")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: 280)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(uiColor: .secondarySystemFill))
                    )
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
    }
}
