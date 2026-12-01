import SwiftUI

struct SkillTagGroup: View {
    let title: String
    let tags: [SkillTag]
    let emptyText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            if tags.isEmpty {
                Text(emptyText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                TagFlowLayout(spacing: 6, lineSpacing: 6) {
                    ForEach(tags) { tag in
                        SkillTagView(tag: tag)
                    }
                }
            }
        }
    }
}

