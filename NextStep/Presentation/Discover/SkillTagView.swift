import SwiftUI

/// One matched (green) or missing (red) skill tag.
struct SkillTagView: View {
    let tag: SkillTag

    private var tint: Color {
        switch tag.kind {
        case .matched: .green
        case .missing: .red
        }
    }

    var body: some View {
        Text(tag.name)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Capsule().fill(tint.opacity(0.14)))
            .foregroundStyle(tint)
            .accessibilityLabel("\(tag.name)，\(tag.kind == .matched ? "已匹配" : "缺失")")
    }
}
