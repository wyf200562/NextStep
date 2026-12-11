# 删除注释收编的行为决策账本

ADR-0008 禁注时，散落在注释里的非显然行为决策需要家。它们不是框架行为（那类进 `docs/adr/0010-framework-behaviors-ledger.md`），而是产品与模块的既定决策：代码说不出的「为什么是这样」。每条带站点；未来 `/delete-comment` 收编新散点时在此追加。

**编辑器与提示**

- 提示只提示：过期与滞后 deadline 提示无按钮、无确认、不影响保存校验（`NextStep/Presentation/Applications/ApplicationEditorView.swift`）。
- 编辑基线的 deadline 走与实时值同一条合成管线（秒清零、09:00 默认），存量数据里的散秒不会读成「有未保存修改」（`NextStep/Presentation/Applications/ApplicationEditorViewModel.swift`）。
- 提示门槛是「deadline 被编辑过」——未动的默认值是噪音不是警告（同上）。
- 已结束状态免过期提示：它们没有节点可展示，承诺「已过」是撒谎（同上）。
- 滞后提示的触发：deadline 恰与某轮次同刻而状态仍是 applied 或 oa；状态只用来决定要不要提醒，从不参与节点标题（同上）。
- wishlist 等于「还没投」：没有状态日期可回填，状态日期选择器对它隐藏（语义见 GLOSSARY；同上）。

**加载与空态**

- 首次加载完成前粘贴入口不渲染任何东西，空态卡片不会在转圈前闪一下（`NextStep/Presentation/Discover/DiscoverViewModel.swift`）。
- `refresh()` 无加载态：原地重取不许闪屏，只有 `load()` 有（`NextStep/Presentation/Applications/ApplicationDetailViewModel.swift`）。

**归属与预览**

- `ProfileViewModel` 由 `NextStep/Presentation/Profile/ProfileTabView.swift` 持有：tab 根的编辑器，「离开」就是切 tab，确认弃改要挂在 tab 切换上。
- 概览 `#Preview` 的快照手搭而非派生：派生规则改了预览不动，预览展示的是「给定输入的输出」（`NextStep/Presentation/Overview/DashboardHelpers.swift`）。

**Deadline 窗口**

- 比较按精确时刻：选时刻的控件只存整分钟，09:00 的 deadline 在 09:00:00 即过期，不等这一分钟走完（`NextStep/Domain/ApplicationDeadlineWindow.swift`）。
- `isPast` 是 deadline 过去比较的唯一家：`isOverdue` 与编辑器的过期提示同源，不会漂移（同上）。
- `upcomingDayCount` 单独 `nonisolated`：列表过滤的中文标签引用它不必跳 actor，枚举其余随 `Application` 留主 actor（同上）。

**匹配模块内规**

- 地点只按同一 region 或祖先后代相认；US 与 Canada 这类兄弟不通过共同父级相认（`NextStep/Domain/Matching/LocationLexicon.swift`）。
- `evaluate(jobs:)` 一批只读一次画像；`results` 缺谁的键谁就是未评分——今天 ready 态恒填满，该容忍条款是为换法留的（`NextStep/Domain/Matching/MatchProviding.swift`）。
- 技能 `id` 稳定、改名改 `name`：`UserProfile.skills` 存的是规范名，改名会丢已选技能——改前先迁移（`NextStep/Domain/Matching/SkillLexicon.swift`）。

**画像与杂项**

- `ProfileDraft.skills` 只装规范名，别名在装载与勾选时经 `SkillID` 归一（`NextStep/Presentation/Profile/ProfileHelpers.swift`）。
- 「清空演示数据」只在 debug 存在：黄金路径要能反复演示，release 编译掉整段（`NextStep/Presentation/Profile/AboutComponents.swift`）。
- 发现页页面标题刻意是英文「Discover」，tab 标签仍是「发现」——不要「修」它（`NextStep/Presentation/Discover/DiscoverTabView.swift`）。
- 状态历史行在 `NextStep/Presentation/StatusHistory/StatusHistoryHelpers.swift` 排版、cell 只赋文本；日历与 locale 注入，测试确定性。

## Considered Options

- **散进各 design doc。** 被否：家分散后，下一次 `/delete-comment` 又要全库找家；账本集中、按域分节、逐条带站点。
- **逐条一个 ADR。** 被否：散点不成体系，各立 ADR 是噪音。

## Consequences

- 追加式维护；条目与代码漂移时以代码为准并当场改账本。
- 能用断言钉住的优先进测试（如提示门槛已有 `ApplicationEditorViewModelTests` 的用例），账本条目才不会是唯一权威。
- 「接下来 N 天」标签硬编码的缺陷（#62）已修：这句文案只住在 `ApplicationListFilter.upcoming.displayName`（插值 `upcomingDayCount`），看板标题、计数与申请空态都引用它，窗口上界与标签同读一个数。
