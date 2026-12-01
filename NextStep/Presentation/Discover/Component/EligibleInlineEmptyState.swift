import SwiftUI

struct EligibleInlineEmptyState: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("这一批岗位里没有适合你的")
                .font(.subheadline.weight(.semibold))
            Text("条件不符的岗位仍然列在下方。也可以点右上角的 ＋ 粘贴一份 JD，用本地匹配看看。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.accentColor.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    Color.accentColor.opacity(0.35),
                    style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                )
        )
    }
}

