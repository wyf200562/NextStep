import SwiftUI

/// Wrapping skill tags plus the compact card's "+N" overflow markers.
struct MatchSkillTagFlow: View {
    let tags: [SkillTag]
    var extraMatchedCount = 0
    var extraMissingCount = 0

    var body: some View {
        TagFlowLayout(spacing: 6, lineSpacing: 6) {
            ForEach(tags) { tag in
                SkillTagView(tag: tag)
            }
            if extraMatchedCount > 0 {
                overflowTag("+\(extraMatchedCount)")
            }
            if extraMissingCount > 0 {
                overflowTag("+\(extraMissingCount) 缺")
            }
        }
    }

    private func overflowTag(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color(uiColor: .tertiarySystemFill)))
    }
}
