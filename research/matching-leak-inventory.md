# 泄漏盘点：全库还有谁在碰匹配

- 票：[#48 泄漏盘点：全库还有谁在碰匹配](https://github.com/wyf200562/NextStep/issues/48)（图 [#44 匹配深模块](https://github.com/wyf200562/NextStep/issues/44) 的事实底座）
- 盘点基线：`main` @ `f50e09c`（2026-12-08）
- 范围：`NextStep/` 全层 + `NextStepTests/` + `NextStepTests/Conventions/`
- 方法：按符号穷举 grep（`MatchProviding` / `MatchService` / `MatchingEngine` / `MatchingLexicon` / `MatchingTextNormalizer` / `SkillDictionary` / `Eligibility` / `MatchResult` / `MatchBand` / `MatchAvailability` / `SkillID` / `IneligibilityReason` / `JobTypeOption` / 岗位类型字面量），再逐文件读上下文；历史结论用 `git log -S`、`git blame`、`git show`。
- 一手资料：仓库源码、git 历史、ticket 22 的 Answer（`.scratch/nextstep/issues/22-match-explanation-ui.md`，untracked，git 里见 `0b68aa2:.scratch/nextstep/issues/22-match-explanation-ui.md`）。

## 结论摘要

1. **共 33 条记录：生产代码 22 条、测试 11 条。** 其中真正「复写领域规则」的是 P1、P2、P4、P5、P9、P11、P13、P15、P16、P19；其余是类型/常量/词典/装配从接缝外露。`NextStepTests/Conventions/` 对匹配符号**零命中**——约定测试只守目录结构，不守「表现层不许碰匹配」。
2. **第三层 `storedJobTypeEligibility` 不是给「画像不足」兜底的，而是给「词典不可用 ⇒ `matchProvider == nil`」兜底的。** 它和 `eligibility(jobs:)` 在 ticket 22 的**同一个 commit**（`9b48d9f`，2026-11-09）一起加入；ticket 22 的 Answer 明确写了动机。今天这个动机仍成立，但「把第三份表写在表现层」没有必要——模块可以提供一个不依赖词典的岗位类型判定（`0bca107` 已证明这个形状）。
3. `docs/design/matching-engine.md` 的规则表与代码一致；唯一实质出入是第 13 行把接缝写成只有 `evaluate(job:)` / `evaluate(jobs:)`，漏了 `eligibility(jobs:)`；第 47 行也没记录「词典不可用时只按岗位类型分组」这条降级。

---

## 1. 泄漏清单

每条记录给出位置、它复写/依赖的匹配规则、以及一句话根治建议。P 开头为生产代码，T 开头为测试/约定侧。

### 1.1 生产代码（22 条）

| # | 位置 | 复写/依赖的匹配规则 | 根治建议 |
|---|---|---|---|
| P1 | `NextStep/Presentation/Discover/DiscoverHelpers.swift:42, 67-90` | `storedJobTypeEligibility`：`MatchingEngine.evaluateJobType`（`MatchingEngine.swift:405-430`）的第三份关键词表——3 类实习键、13 类非实习键，外加第 85 行的实习标题别名表。 | 删除；由匹配模块提供不依赖词典的岗位类型判定（见 §3 与 `0bca107` 的 `MatchingEngine.jobTypeEligibility(jobType:title:)`）。 |
| P2 | `DiscoverHelpers.swift:132-134` | `isInternship` 只认 `jobType?.lowercased() == "internship"`；不做 normalize/trim，不认 `intern`/`实习`，也不看标题。与本文件 P1 的判定天然不一致（「只看实习」会把 `intern`、标题推断出的实习挡掉）。 | 模块提供 `isInternship(job:)`，分组过滤和计数都用它。 |
| P3 | `DiscoverHelpers.swift:39-43` | 表现层自己组合三层 eligibility 优先级（result → gate-independent map → stored type），等于在接缝外决定「哪条判定权威」。 | 接缝返回权威 eligibility（含降级态）；分组只消费，不组合。 |
| P4 | `NextStep/Presentation/Discover/DiscoverViewModel.swift:71` | 「只看实习」过滤器复写岗位类型规则（字面量 `"internship"`）。 | 同 P2。 |
| P5 | `DiscoverViewModel.swift:105-109` | `remotiveInternshipCount` 复写同一字面量判定。 | 同 P2。 |
| P6 | `DiscoverViewModel.swift:270-303` | 可用性推断：`evaluate(jobs:)` 返回空字典 ⇒ `.profileIncomplete`，抛错/provider 为 nil ⇒ `.unavailable`，并在画像不足时补调 `eligibility(jobs:)`。这是对 `MatchService` 内部语义的反向解码。 | 接缝显式表达 gate/availability（返回类型或查询方法），删掉空字典推断。 |
| P7 | `NextStep/Presentation/Discover/JobDetailViewModel.swift:141-160` | 同一套可用性推断的单岗位副本（`nil` ⇒ `.profileIncomplete`，`throw` ⇒ `.unavailable`）。 | 同 P6。 |
| P8 | `NextStep/Presentation/Applications/ApplicationDetailViewModel.swift:278-301` | 同一套可用性推断的第三份副本。 | 同 P6。 |
| P9 | `NextStep/Presentation/Profile/ProfileViewModel.swift:55-60` | 直取 `MatchingEngine.minimumResolvableSkills`（画像门槛常量，`MatchingEngine.swift:15`）。 | 门槛值经接缝暴露（例如返回还差几个可解析技能），VM 不引引擎。 |
| P10 | `ProfileViewModel.swift:95-102` | `resolvableSkillCount` 用 `skillDictionary.skill(named:)` 重算「可解析技能」——复写 `MatchingEngine.resolveProfile`（`MatchingEngine.swift:18-48`）的第一步。 | 接缝返回 gate 明细（已解析数/剩余数）。 |
| P11 | `ProfileViewModel.swift:62-65` | 用 `TagList.normalized` 复写「至少 1 个非空目标方向」门槛；真正的门槛在 `MatchingEngine.swift:39`。 | 与 P9/P10 合并为模块的 gate 状态。 |
| P12 | `NextStep/Presentation/Common/MatchPresentation.swift:4-18` | `MatchAvailability`（`ready` / `profileIncomplete` / `unavailable`）是匹配状态，却定义在表现层；注释还把 `docs/design/matching-engine.md` 当规则来源。 | 状态枚举移进匹配模块；文案（`fallbackMessage`）留在表现层 switch。 |
| P13 | `MatchPresentation.swift:60-175` | `MatchCardPresenter` 接收 `SkillDictionary?`，自行把 `SkillID` 解析成名字（161 行）、未知 ID 回退原 ID；`matchCountText`（143-146）用 `matched + missing` 反推 required 数；标签上限 3/2 是纯展示，可留。 | 若 `MatchResult` 自带展示名/别名（#44 已列为开放问题），presenter 不再需要词典；否则接缝提供名字查询，且「未知 ID 回退」策略归模块。 |
| P14 | `NextStep/Presentation/Discover/JobDetailHelpers.swift:29-47` | `JDHighlighter.aliases(for:dictionary:)` 从 `SkillDictionary` 重建扫描别名（`name` + `aliases`），等于在表现层重跑词典的 alias 派生规则。 | 高亮所需的别名随结果/接缝给出，表现层不重建词典语义。 |
| P15 | `JobDetailHelpers.swift:109-160` | 复写 `MatchingTextNormalizer` 的 ASCII 词边界规则（139 行注释自认「same boundary rule」）；且用 `.caseInsensitive` 原串搜索，绕过了 NFKC/标点/空白归一，和引擎的匹配结果可能对不上。 | 复用匹配模块唯一的搜索原语，别 fork 边界与归一化。 |
| P16 | `NextStep/Presentation/Discover/JobDetailComponents.swift:581, 616-625` | 硬编码评分权重 60/20/10/10 与总分 100（`MatchComponentBars` 注释与数值）。权重是匹配规则，不是布局常量。 | `MatchResult`/`MatchComponents` 暴露各维上限（或比例），条形图不再写死权重。 |
| P17 | `NextStep/Presentation/Discover/DiscoverView.swift:83`；`JobDetailView.swift:82, 109` | 视图直接读 `container.matchingLexicon?.skillDictionary` 并把 `SkillDictionary` 往下传（`DiscoverComponents.swift:142,172,210`；`JobDetailComponents.swift:248,286,342`）。 | 词典不再穿过接缝；改由接缝提供展示所需数据，或收窄成只读查询接口。 |
| P18 | `NextStep/Presentation/Common/JobTypeOption.swift:5-41` | 第四份岗位类型词表：raw value（`internship` / `full_time` / …）+ 中文标签 + `displayName(forJobType:)`，与引擎表、`ManualJobSource`、P1 各自维护。 | 领域层一个 typed `JobType`（raw value + 标签各一份），引擎/摄入/表单共用；涉及 `JobPosting.jobType` 的存储类型，作为 #44/#45 的显式决策。 |
| P19 | `NextStep/Data/Sources/ManualJobSource.swift:54-67` | 数据层做实习推断：用 `MatchingTextNormalizer.indicatesInternshipInTitle` 并写入规范值 `"internship"`。岗位类型判定因此横跨 Data 与 Domain 两层。 | 推断归匹配/领域（或摄入时统一成 typed `JobType`），来源只负责搬运。 |
| P20 | `NextStep/Presentation/Profile/ProfileHelpers.swift:40-67` | 技能搜索用 `MatchingTextNormalizer.normalize` 并对 `skill.aliases` 做 `contains`——表现层借用匹配归一化和词典别名结构。 | 用通用文本归一（Core）或词典自带的搜索 API；别名不外露。 |
| P21 | `NextStep/App/AppContainer.swift:23-28, 68-88` | 组合根决定匹配可用性：词典加载失败 ⇒ `matchingLexicon = nil` 且 `matchProvider = nil`；并把 `MatchingLexicon?` 暴露给表现层（`ProfileTabView.swift:33`）。 | provider 始终存在、自行报告 availability；组合根只装配，不解释「词典失败」对匹配意味着什么。 |
| P22 | `NextStep/Domain/Matching/MatchingTextNormalizer.swift:1-97`（尤其 22-31 的 `internshipTitleAliases` / `indicatesInternshipInTitle`） | 位于匹配目录，却被引擎、Data 手动来源、DiscoverHelpers、ProfileHelpers 四方共用；其中「实习标题别名」是匹配规则，「NFKC/标点/空白」是通用文本能力。 | 拆分：通用归一进 Core；实习别名规则归匹配模块（或由 typed `JobType` 在摄入时固化）。 |

### 1.2 测试与约定（11 条）

| # | 位置 | 依赖的匹配知识 | 处理建议 |
|---|---|---|---|
| T1 | `NextStepTests/Support/FakeMatchProvider.swift:1-37` | 实现 `MatchProviding` 三方法；默认返回空字典，等价于复述「空 ⇒ 门槛未满」。 | 随接口形状更新；保持为纯接缝替身，不承载规则。 |
| T2 | `NextStepTests/Support/MatchFixtures.swift:32-57` | 手搓 `MatchResult`：`score` 与 `band` 可互相矛盾（如 score 60 + `.strong`），`MatchComponents` 写死 50/20/10/10，默认 `score=80, band=.strong`。 | 领域工厂按分数派生 band，或要求成对一致；fixture 不复制权重常量。 |
| T3 | `NextStepTests/Features/MatchCardPresenterTests.swift:8-15, 32-61, 143-175` | 自建 `SkillDictionary` 供 presenter 解析名字；断言标签上限、低置信度 `*`、ineligible 文案。 | presenter 若不再吃词典，这一层测试随之改写。 |
| T4 | `NextStepTests/Features/Discover/DiscoverJobGroupingTests.swift:211-237, 239-284` | 锁死第三层行为（stored job type + 标题推断）和「只看实习」的纯字面量语义；这两条断言本身就是泄漏的规格化。 | 换成模块判定后重写；保留「unknown 不误判」「ineligible 不混排」等不变量。 |
| T5 | `NextStepTests/Features/Discover/DiscoverViewModelTests.swift:166-238` | 锁死三种 availability 迁移、缺 provider 时按 stored type 分组、evaluate 抛错降级。 | availability 收进接缝后重写。 |
| T6 | `NextStepTests/Features/Discover/JobDetailViewModelTests.swift:381-454`；`NextStepTests/Features/ApplicationDetailViewModelTests.swift:701-765` | 锁死单岗位/申请详情的 `.ready` / `.profileIncomplete` / `.unavailable` 判定。 | 同 T5。 |
| T7 | `NextStepTests/Features/ProfileViewModelTests.swift:107-144, 233` | 锁死「再选 N 个技能」数值与「填写目标方向」门槛文案，即 P9-P11 的行为。 | 若 gate 明细来自接缝，改为断言接缝输出 + 文案映射。 |
| T8 | `NextStepTests/App/AppContainerTests.swift:9-13, 65-98` | 自带 `StubMatchProvider`（三方法）；`matchingDegradesToNilWhenTheLexiconCannotLoad` 锁死「词典失败 ⇒ provider nil」。 | 这是当前降级策略的规格；改 availability 归属时必须同步改。 |
| T9 | `NextStepTests/Features/JDHighlighterTests.swift:7-99` | 锁死复写的词边界/别名行为（`Swift` 不命中 `SwiftUI`、最长优先、大小写）。 | 行为可保留，来源换成匹配模块的搜索原语。 |
| T10 | `NextStepTests/Domain/MatchingEngineTests.swift`、`MatchingLexiconTests.swift`、`MatchServiceTests.swift`、`NextStepTests/GoldenPathIntegrationTests.swift:79-107` | 直接 `MatchingEngine()` / `MatchingLexiconLoader` / `MatchService`；这是模块自己的测试，属于合法白盒。集成测试用 loader + service 走端到端。 | 模块内部私有化时只影响集成测试的装配方式；领域测试可保留。 |
| T11 | `NextStepTests/Features/Discover/ManualImportViewModelTests.swift:176-185` | 锁死 `JobTypeOption` 的 raw value 映射（`internship` / `full_time` / …）。 | 若引入 typed `JobType`，同步更新。 |

### 1.3 负面发现（同为事实）

- `NextStepTests/Conventions/DocPathTests.swift`、`LayerBoundaryTests.swift`、`PresentationLayoutTests.swift`、`RepositoryTree.swift` 对匹配符号**零引用**（grep `match|intern|skill|lexicon|band|eligib` 只命中正则变量名）。今天没有任何机械守卫阻止表现层重新引入 P1-P5 这类规则。
- 分档阈值 75/50 只存在于 `MatchingEngine.swift:451-455`，Domain/Matching 之外无副本；技能/方向/地点/类型的 60/20/10/10 也只在 P16 的展示代码里被复制。
- `MatchBand.displayName`（`MatchResult.swift:12-18`）已是领域层给文案，`MatchBand.tint`（`MatchPresentation.swift:20-28`）是展示扩展——这一处职责切得干净，可作为 #45 处理 `MatchAvailability` 的参照。
- `MatchingLexiconLoader` 只被 `AppContainer`、测试和两个 `#Preview` 调用（`ProfileView.swift:257`、`SkillPickerView.swift:100`），生产视图不直接加载词典。

---

## 2. 谜题：既然有 `eligibility(jobs:)`，为什么还要 `storedJobTypeEligibility`？

### 2.1 引入事实

- **引入 commit**：`9b48d9f1cae895717e0874663f6a9256b3a3d9ce`，2026-11-09 20:33:35 +0800，`feat: add match explanation UI`（ticket 22），同日经 merge commit `0b68aa23ef12dd523e62750eb16e3da7c820d2b7` 合入。
- **两者同一 commit 引入**：`MatchProviding.eligibility(jobs:)`（+6 行）、`MatchService.eligibility(jobs:)`（+14 行）、`MatchingEngine.eligibility(profile:job:lexicon:)`（+30 行）与同文件新增的 `storedJobTypeEligibility` 一起落地。不是「先有 eligibility，后来发现不够才补第三层」。
- **blame**：`DiscoverHelpers.swift` 第 40-42 行（取用链）与第 67-90 行（第三层实现）全部指向 `9b48d9f1`，此后再无修改（文件只被 `0e0fe5a`、`d216556` 平移改名）。

ticket 22 的 Answer（`.scratch/nextstep/issues/22-match-explanation-ui.md`，git 内路径同）写明了动机，两处原文：

> 「词典不可用（`matchProvider == nil`）时退化为仅按已存储 `jobType` / 标题推断分组，地点未知不误判（原因仅「非实习」）。」

> 「**词典不可用的地点降级**：`matchProvider == nil` 时没有 LocationLexicon，只能按已存储岗位类型（含 title intern/实习 推断）判 ineligible；地点不符无法判定，按 eligible 处理而不是误报。」

所以答案不是「画像不足」，而是「**整个匹配服务不存在**」时的降级分组。

### 2.2 三层取用链分别在什么场景生效

| 层 | 生效条件 | 覆盖规则 | 证据 |
|---|---|---|---|
| 1. `match?.eligibility` | 画像门槛满足，`evaluate(jobs:)` 为每个岗位产出 `MatchResult`。 | 全部规则：技能扫描、方向、地点、岗位类型。 | `DiscoverHelpers.swift:40`；`MatchService.swift:32-43`。 |
| 2. `fallbackEligibility[job.identityKey]` | 有缓存岗位但 `evaluate(jobs:)` 返回空字典 ⇒ 画像门槛未满足；`eligibility(jobs:)` 调用成功。`MatchService` 为**每个** job 产出条目，所以正常时第三层不可达。 | 岗位类型 + 地点（复用 `evaluateLocation` / `evaluateJobType`，跳过技能解析和门槛）。 | `DiscoverViewModel.swift:278-290`；`MatchService.swift:45-57`；`MatchingEngine.swift:146-167`；`MatchServiceTests.swift:89-125`。 |
| 3. `storedJobTypeEligibility(for:)` | (a) `matchProvider == nil`：`AppContainer` 词典加载失败（或测试/预览显式注入 nil）；(b) `evaluate(jobs:)` 抛错，`DiscoverViewModel` 清空两张表并置 `.unavailable`；(c) `eligibility(jobs:)` 抛错（画像读取失败）。 | 仅岗位类型 + 标题推断；地点**不做判定**，未知一律 eligible。 | `DiscoverViewModel.swift:270-275, 285-290, 295-302`；`DiscoverJobGroupingTests.swift:211-237`；`DiscoverViewModelTests.swift:196-238`。 |

`AppContainer` 的装配（`AppContainer.swift:68-88`）：词典只加载一次；`MatchingLexiconLoader.load()` 任一资源缺失/不可读/JSON 坏/重复 id 都会抛（`Data/Matching/MatchingLexiconLoader.swift:4-63`），此时 `matchingLexicon = nil`、`matchProvider = nil`。生产环境词典在 bundle 里，失败概率低但路径真实存在，并由 `AppContainerTests.swift:83-98` 锁死。

### 2.3 动机今天是否成立

- **场景成立**：`eligibility(jobs:)` 是**实例方法**，而 `matchProvider` 为 nil 时根本没有实例可调；即使强行造一个无词典的 `MatchService`，地点规则（`evaluateLocation`）也依赖 `LocationLexicon`，无法判定。第三层不是「多余的安全垫」，它服务的是「匹配整体不可用」这一真实降级态。
- **画像不足路径不需要它**：第 2 层已覆盖所有岗位；第三层只会在 `eligibility(jobs:)` 抛错时兜底。
- **实现位置不成立**：降级态需要的是「不依赖词典的岗位类型判定」，这是一条匹配规则，应该由模块拥有。`0bca107`（2026-12-01，分支 `integration/30-view-splits`）已经做过这件事——commit message 原话：

  > 「重复的作业类型判定：`DiscoverJobGrouping.storedJobTypeEligibility` 是 `MatchingEngine.evaluateJobType` 的第三份关键词表，并进引擎（`MatchingEngine.jobTypeEligibility`），第三份删除。」

  该 commit 新增 `MatchingEngine.jobTypeEligibility(jobType:title:) -> Eligibility`（`internship`/`unknown` ⇒ eligible，`nonInternship` ⇒ ineligible），并把取用链第三层改为调用它。但 `0bca107` **未合入 main**：`git merge-base --is-ancestor 0bca107 HEAD` 为假，`git branch --contains 0bca107` 只有 `integration/30-view-splits`；HEAD 上 `grep jobTypeEligibility` 无命中。也就是说，团队已经判定它是泄漏并写好了形状，只是随废弃分支一起丢了。

**结论**：第三层「判定」今天仍必要；第三层「实现」应删除。把无词典的岗位类型判定收进模块后，接缝外不再需要任何岗位类型词表，降级路径也仍能工作。如果 #44 最终决定「provider 永远存在、availability 由模块给」，那么这条降级判定也变成模块内部的 `availability` 分支，表现层连「三层取用链」都不需要知道。

---

## 3. `docs/design/matching-engine.md` 与现状核对

一句话：**规则表与代码一致，接缝清单和降级路径两处没跟上。**

- 一致项：四维权重 60/20/10/10（doc 39-42 行 ↔ `MatchingEngine.swift:84-111`）、分档 75/50（doc 44 行 ↔ `MatchingEngine.swift:451-455`）、门槛 3 技能 + 1 方向（doc 47 行 ↔ `MatchingEngine.swift:15,39`）、低置信度定义（doc 45 行 ↔ `MatchingEngine.swift:82-89`）、eligibility 规则（doc 43-46 行 ↔ `MatchingEngine.swift:438-449`）、别名最长优先（doc 30 行 ↔ `SkillDictionary.swift:69-72`）、词典全有或全无降级（doc 21/25 行 ↔ `AppContainer.swift:68-88`）。
- 出入 1：doc 第 13 行说 `MatchService`「暴露 `evaluate(job:)` / `evaluate(jobs:)`」，漏了 `eligibility(jobs:)`（`MatchProviding.swift:15-19`）；同句「Discover、岗位详情、申请详情只依赖它」也被 P17 打破——视图还直接读 `container.matchingLexicon?.skillDictionary`。
- 出入 2：doc 第 47 行说画像不足时「仍按岗位类型和地点分组」，但没写词典不可用时只有岗位类型可判、地点按 eligible 处理（P1 / ticket 22 Answer）。

---

## 4. 对「接口形状」票（#45）有用的事实

1. **availability 目前有三个生产者、零个所有者。** `DiscoverViewModel`、`JobDetailViewModel`、`ApplicationDetailViewModel` 各自把「空结果 / nil / 抛错」翻译成 `MatchAvailability`（P6-P8），枚举却住在 `MatchPresentation.swift:4-18`。接口若返回 availability，三处推断可一起删除。
2. **gate 只能从空字典反推。** `MatchProviding` 没有 gate/availability 查询；`evaluate(jobs:)` 的文档只说「没有结果的岗位省略」（`MatchProviding.swift:12`）。「有岗位但空字典 ⇒ 门槛未满」是 `MatchService` 的实现语义，不是协议承诺。要么协议显式表达，要么把 `MatchService` 的行为写进契约——#45 必须选一个。
3. **画像页需要 gate 明细，不只是布尔。** `ProfileViewModel` 要「还差几个技能 / 缺目标方向」（P9-P11），所以接口只给 `profileIncomplete` 不够，至少要给 `resolvedSkills`、`remainingSkills`、`hasTargetRole` 一类数据。
4. **`eligibility` 是降级分组的唯一正确落点，但需要一条「无词典」分支。** 现存 `eligibility(jobs:)` 依赖 `LocationLexicon`；`0bca107` 的 `jobTypeEligibility(jobType:title:)` 给出了无词典形状。接口可以选择：`MatchProviding` 常驻 + 内部 availability，或保留「模块级无状态判定」静态入口；后者已有一个可复用的历史实现。
5. **技能名/别名是接口的一道分水岭。** `MatchResult` 只有 `SkillID`（`MatchResult.swift:76-89`），于是 presenter（P13）和 JD 高亮（P14）都要字典。若结果自带 `name`/`aliases`，#44 的开放问题即被回答，P13/P14/P17 三处可一起消失；代价是 `MatchResult` 变大、且要在评分时做词典查询。
6. **岗位类型有四份词表，接口收口前先决定要不要 typed `JobType`。** 引擎（`MatchingEngine.swift:411-421`）、`ManualJobSource`（P19）、`JobTypeOption`（P18）、`DiscoverHelpers`（P1）各一份。typed `JobType` 会同时解决 P1/P2/P4/P5/P18/P19，但改 `JobPosting.jobType: String?` 的持久化形状（`Domain/Models/JobPosting.swift`），属于独立决策，不宜混进接口票悄悄改。
7. **归一化该拆成两件事。** `MatchingTextNormalizer` 的 NFKC/标点/空白是通用文本能力（Data 的 HTML 清洗、Profile 搜索都需要）；`internshipTitleAliases` / `indicatesInternshipInTitle`（`MatchingTextNormalizer.swift:22-31`）是岗位类型规则。接口票要决定：匹配模块拥有岗位类型判定后，Data 层是否还直接 import `MatchingTextNormalizer`（P19/P22）。
8. **词典访问的现状比 #44 的偏好更松。** 偏好是「经 `MatchingLexicon` 容器，`SkillDictionary` 不单独外露」，实际上视图层直接取 `skillDictionary` 并下传（P17），`MatchCardPresenter` / `JDHighlighter` 的签名都收 `SkillDictionary?`。移动这些签名会连带 T3、T9 两个测试文件。
9. **接口变动的测试面积已可枚举。** 两个协议替身（`FakeMatchProvider`、`AppContainerTests.StubMatchProvider`）+ 三个 ViewModel 的 availability 测试（T5/T6）+ gate 文案（T7）+ 降级装配（T8）。三方法是否都必要（单岗位/批量能否合一）是 #44 的开放问题，但每增删一个方法，这批测试都要同步。
10. **目前没有机械守卫阻止回潮。** `Conventions` 里可以加一条和 `presentationNamesNoDataImplementation`（`LayerBoundaryTests.swift:30-37`）同构的检查：表现层源码不得出现 `MatchingEngine.` / `MatchingTextNormalizer.` / `SkillDictionary` / `minimumResolvableSkills`（白名单：接缝类型 `MatchResult`、`Eligibility`、`MatchBand`、`MatchAvailability`）。这是把「一次盘点」变成「长期不泄漏」的最低成本手段。
11. **约定测试对新文件的约束。** `PresentationLayoutTests` 要求屏目录四件套、`Common/` 至少被两个屏读（`PresentationLayoutTests.swift:4-8, 88-112, 209-236`）；`LayerBoundaryTests` 禁止 `Domain` import SwiftUI/UIKit。把 `MatchAvailability` 移进 Domain 不触发任何现有守卫；把 presenter 的职责移进模块则需要新的文件归属决策。
12. **批量/单岗位的分裂是真实需求，不是历史包袱。** Discover 走 `evaluate(jobs:)`/`eligibility(jobs:)`（一次读画像），详情/申请走 `evaluate(job:)`。批量接口的「一次读画像」已被 `MatchServiceTests.swift:63-75` 锁死；接口票若要合一，必须保留这个性能不变量。

---

## 5. 复核方式

```bash
cd /Users/wuyifan/repo/NextStep
# 符号级穷举
grep -rn --include='*.swift' -E 'MatchingEngine|MatchProviding|MatchService|MatchingTextNormalizer|MatchingLexicon|SkillDictionary|Eligibility|MatchBand|MatchResult|MatchAvailability' NextStep NextStepTests | grep -v '^NextStep/Domain/Matching/'
# 历史
git log -S 'storedJobTypeEligibility' --all -- NextStep
git blame -L 38,44 NextStep/Presentation/Discover/DiscoverHelpers.swift
git show 9b48d9f -- NextStep/Features/Discover/DiscoverViewModel.swift
git show 0bca107 -- NextStep/Domain/Matching/MatchingEngine.swift NextStep/Presentation/Discover/DiscoverJobGrouping.swift
git show 0b68aa2:.scratch/nextstep/issues/22-match-explanation-ui.md
```

所有行号以 `f50e09c` 为准。
