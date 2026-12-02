import SwiftUI

/// Four component bars: 技能 60 / 方向 20 / 地点 10 / 岗位类型 10.
struct MatchComponentBars: View {
    let components: MatchComponents

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            row("技能", value: components.skills, maximum: 60)
            row("方向", value: components.direction, maximum: 20)
            row("地点", value: components.location, maximum: 10)
            row("岗位类型", value: components.jobType, maximum: 10)
        }
        .accessibilityElement(children: .contain)
    }

    private func row(_ label: String, value: Int, maximum: Int) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 56, alignment: .leading)
            ProgressView(value: Double(value), total: Double(maximum))
                .tint(value == 0 ? Color.secondary : Color.accentColor)
            Text("\(value)/\(maximum)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) \(value) / \(maximum)")
    }
}
