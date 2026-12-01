import SwiftUI

/// The two ways a refresh talks back: a notice above the list, or a state that replaces it.
///
/// Both read `DiscoverViewModel.RefreshPrompt`, so they are members of the screen rather than
/// components — the type they render is the view model's own.
extension DiscoverView {
    /// A refresh that failed softly: the cached list is still valid, so the notice sits above it.
    func refreshNotice(_ prompt: DiscoverViewModel.RefreshPrompt) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(prompt.title)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let message = prompt.message, !message.isEmpty {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            Button("重试") {
                Task { await viewModel.refresh() }
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.orange.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.28), lineWidth: 0.5)
        )
    }

    /// A refresh that cannot proceed at all: it replaces the list and owns its own paste entry.
    func blockingRefresh(_ prompt: DiscoverViewModel.RefreshPrompt) -> some View {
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
            Button {
                Task { await viewModel.refresh() }
            } label: {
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
