import SwiftUI

/// The pieces `JobDetailView` composes: the card shell, the header facts, the JD, the source card,
/// the import bar, and the match region with its four states. The match region is the largest of
/// them, so its own components (score hero, component bars, skill tags) live here as well.

// MARK: - Cards

struct DetailCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color(uiColor: .separator).opacity(0.35), lineWidth: 0.5)
            )
    }
}

struct JobHeaderCard: View {
    let job: JobPosting

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(job.companyName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(job.title)
                            .font(.title2.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    SourceBadge(method: job.intakeMethod)
                }

                VStack(alignment: .leading, spacing: 7) {
                    if let location = job.location, !location.isEmpty {
                        fact(location, systemImage: "mappin.and.ellipse")
                    }
                    if let jobType = JobTypeOption.displayName(forJobType: job.jobType) {
                        fact(jobType, systemImage: "briefcase")
                    }
                    if let publishedAt = job.publishedAt {
                        fact(
                            "发布于 \(ApplicationDateFormatting.monthDay(publishedAt))",
                            systemImage: "calendar"
                        )
                    }
                    if let salary = job.salary, !salary.isEmpty {
                        fact(salary, systemImage: "banknote")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if !job.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(job.tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color(uiColor: .tertiarySystemFill)))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private func fact(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(Color.accentColor)
        }
    }
}

struct SourceBadge: View {
    let method: JobIntakeMethod

    private var color: Color {
        method == .remotive ? .secondary : .accentColor
    }

    var body: some View {
        Text(method.displayName)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.13)))
            .foregroundStyle(color)
    }
}

struct JobDescriptionCard: View {
    let job: JobPosting
    /// `nil` when no match result exists (profile gate or matching unavailable); plain text then.
    let highlightSegments: [JDHighlightSegment]?

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("岗位描述")
                    .font(.headline)

                if job.descriptionPlainText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("暂无 JD 正文")
                        .foregroundStyle(.secondary)
                } else if let highlightSegments {
                    JDHighlightedText(segments: highlightSegments)
                } else {
                    Text(job.descriptionPlainText)
                        .font(.body)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct JobSourceCard: View {
    let job: JobPosting
    let remotiveSampleCount: Int

    private var remotiveSampleText: String {
        remotiveSampleCount > 0
            ? "数据来源 Remotive · 本机 \(remotiveSampleCount) 条样本之一"
            : "数据来源 Remotive · 本机样本之一"
    }

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("来源")
                    .font(.headline)

                switch job.intakeMethod {
                case .remotive:
                    Text(remotiveSampleText)
                        .font(.subheadline)
                    Text("本机样本不代表 Remotive 全量岗位。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .manual:
                    Text("手动导入")
                        .font(.subheadline)
                    Text("这条岗位由你粘贴 JD 导入，仅保存在本机。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .url:
                    Text("链接导入")
                        .font(.subheadline)
                }

                if let jobURL = job.jobURL {
                    Link(destination: jobURL) {
                        Label("打开原岗位", systemImage: "arrow.up.right.square")
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
    }
}

// MARK: - Import CTA

struct ImportCTABar: View {
    let viewModel: JobDetailViewModel
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            if case .viewExisting = viewModel.importAction {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("已有进行中的申请")
                            .font(.subheadline.weight(.semibold))
                        Text("不会重复创建记录")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Button("查看", action: onTap)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
            } else {
                if viewModel.importRequiresConfirmation {
                    Text("此岗位已有已结束的申请，导入会新建一条记录。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: onTap) {
                    HStack(spacing: 8) {
                        if viewModel.isImporting {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(viewModel.importRequiresConfirmation ? "再次导入为申请" : "导入为申请")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.accentColor)
                    )
                    .foregroundStyle(Color.white)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isImporting)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }
}

/// The job detail match region, inserted between the header and the JD.
///
/// Variant A: four states — profile gate, eligible (score hero), ineligible (danger banner only),
/// and matching unavailable. Everything here is derived from the injected match provider; nothing
/// is persisted.
struct JobMatchSection: View {
    let availability: MatchAvailability
    let match: MatchResult?
    let skillDictionary: SkillDictionary?
    let onOpenProfile: () -> Void

    @ViewBuilder
    var body: some View {
        switch availability {
        case .profileIncomplete:
            ProfileGateCard(onOpenProfile: onOpenProfile)
        case .unavailable:
            MatchUnavailableCard()
        case .ready:
            if let match {
                VStack(alignment: .leading, spacing: 10) {
                    if case .ineligible(let reason) = match.eligibility {
                        IneligibleMatchCard(
                            match: match,
                            reason: reason,
                            skillDictionary: skillDictionary
                        )
                    } else {
                        EligibleMatchCard(match: match, skillDictionary: skillDictionary)
                    }

                    if match.confidence == .low {
                        LowConfidenceBanner()
                    }
                }
            } else {
                MatchUnavailableCard()
            }
        }
    }
}

// MARK: - Eligible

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

// MARK: - Ineligible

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

// MARK: - Banners and gates

struct LowConfidenceBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(Color.orange)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("低置信度")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.orange)
                Text("描述为空或未识别到技能，分数仅供参考。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.orange.opacity(0.09))
        )
    }
}

struct ProfileGateCard: View {
    let onOpenProfile: () -> Void

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                    Text("画像还差一点")
                        .font(.headline)
                }

                Text("至少填写目标方向和 3 个技能后显示匹配分。岗位信息仍然可以先看。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 7) {
                    Text("还需要满足")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    condition("目标方向：至少 1 个")
                    condition("技能：至少 3 个")
                }

                Button(action: onOpenProfile) {
                    Text("去完善画像")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(Color.accentColor)
                        )
                        .foregroundStyle(Color.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func condition(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "circle.dashed")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
        }
    }
}

struct MatchUnavailableCard: View {
    var body: some View {
        DetailCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "sparkles.slash")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("匹配暂不可用")
                        .font(.subheadline.weight(.semibold))
                    Text("岗位仍可浏览、导入。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Tags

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

/// Renders plain JD text with matched skills green and missing skills red.
struct JDHighlightedText: View {
    let segments: [JDHighlightSegment]

    private var attributedText: AttributedString {
        var result = AttributedString()
        for segment in segments {
            var piece = AttributedString(segment.text)
            switch segment.kind {
            case .matched:
                piece.foregroundColor = .green
                piece.backgroundColor = Color.green.opacity(0.13)
            case .missing:
                piece.foregroundColor = .red
                piece.backgroundColor = Color.red.opacity(0.11)
            case nil:
                break
            }
            result.append(piece)
        }
        return result
    }

    var body: some View {
        Text(attributedText)
            .font(.body)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The large detail-screen hero: score out of 100, band, confidence and match count.
struct MatchScoreHero: View {
    let match: MatchResult

    private var band: MatchBand? { match.band }
    private var tint: Color { band?.tint ?? .secondary }
    private var scoreText: String { MatchCardPresenter.scoreText(for: match) ?? "—" }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(scoreText)
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                    Text("/100")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    if let band {
                        Text(band.displayName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(band.tint)
                    }
                    if match.confidence == .low {
                        Text("低置信度")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.orange.opacity(0.15)))
                            .foregroundStyle(Color.orange)
                    }
                }
                Text(MatchCardPresenter.matchCountText(for: match))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(match.reason)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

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
