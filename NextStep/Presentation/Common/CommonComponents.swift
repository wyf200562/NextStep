import SwiftUI

struct ApplicationStatusBadge: View {
    let status: ApplicationStatus

    var body: some View {
        Text(status.displayName)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(tint)
            .background(tint.opacity(0.15), in: Capsule())
            .accessibilityLabel("状态：\(status.displayName)")
    }

    private var tint: Color {
        switch status {
        case .wishlist: .gray
        case .applied: .blue
        case .oa: .orange
        case .interview: .purple
        case .offer: .green
        case .rejected: .red
        case .withdrawn: .secondary
        }
    }
}

struct SourceBadge: View {
    let method: JobIntakeMethod
    var compact = false

    private var color: Color {
        method == .remotive ? .secondary : .accentColor
    }

    var body: some View {
        Text(method.displayName)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, compact ? 2 : 4)
            .background(Capsule().fill(color.opacity(0.13)))
            .foregroundStyle(color)
            .lineLimit(1)
    }
}

struct MatchScorePill: View {
    let text: String
    var tint: Color = .secondary

    var body: some View {
        Text(text)
            .font(.caption.weight(.bold))
            .monospacedDigit()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(tint.opacity(0.15)))
            .foregroundStyle(tint)
            .accessibilityLabel("匹配分 \(text)")
    }
}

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

struct TagFlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        layout(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let result = layout(
            proposal: ProposedViewSize(width: bounds.width, height: proposal.height),
            subviews: subviews
        )
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: ProposedViewSize(result.sizes[index])
            )
        }
    }

    private func layout(
        proposal: ProposedViewSize,
        subviews: Subviews
    ) -> (size: CGSize, origins: [CGPoint], sizes: [CGSize]) {
        let maxWidth = proposal.width ?? .infinity
        var origins: [CGPoint] = []
        var sizes: [CGSize] = []
        var cursorX: CGFloat = 0
        var cursorY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if cursorX > 0, cursorX + size.width > maxWidth {
                cursorX = 0
                cursorY += rowHeight + lineSpacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: cursorX, y: cursorY))
            sizes.append(size)
            rowHeight = max(rowHeight, size.height)
            totalWidth = max(totalWidth, cursorX + size.width)
            cursorX += size.width + spacing
        }

        return (CGSize(width: totalWidth, height: cursorY + rowHeight), origins, sizes)
    }
}

struct TagPillView: View {
    let title: String
    var onRemove: (() -> Void)?

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.subheadline)
                .lineLimit(1)

            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .imageScale(.small)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("移除 \(title)")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.accentColor.opacity(0.12), in: Capsule())
    }
}
