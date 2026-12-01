import SwiftUI

struct IneligibleMatchCard: View {
    let match: MatchResult
    let reason: IneligibilityReason
    let skillDictionary: SkillDictionary?

    private var matchedTags: [SkillTag] {
        MatchCardPresenter.tags(
            for: match.matchedSkills,
            kind: .matched,
            dictionary: skillDictionary
        )
    }

    private var missingTags: [SkillTag] {
        MatchCardPresenter.tags(
            for: match.missingSkills,
            kind: .missing,
            dictionary: skillDictionary
        )
    }

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color.red)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("岗位不符合")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.red)
                        Text(match.reason)
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("仍展示、不隐藏；不计算总分。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.red.opacity(0.08))
                )

                Text(MatchCardPresenter.skillCountText(for: match))
                    .font(.subheadline.weight(.semibold))

                SkillTagGroup(
                    title: "匹配了哪些",
                    tags: matchedTags,
                    emptyText: "没有命中项"
                )
                SkillTagGroup(
                    title: "缺少哪些",
                    tags: missingTags,
                    emptyText: "没有缺失项"
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("岗位不符合：\(reason.displayName)")
    }
}

