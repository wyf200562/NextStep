import SwiftUI

struct EligibleMatchCard: View {
    let match: MatchResult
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
                MatchScoreHero(match: match)

                Divider()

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

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("分数怎么来的")
                        .font(.subheadline.weight(.semibold))
                    MatchComponentBars(components: match.components)
                    Text("总分 = 技能 + 方向 + 地点 + 岗位类型；满分 100。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

