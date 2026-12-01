# 架构与分层

NextStep 是单 app target 的 SwiftUI 应用：一个 `ModelContainer`、一条主线程 `ModelContext`、一组仓库协议，以及按 `App / Presentation / Domain / Data / Core` 分层的目录。没有 SPM 模块，也没有第三方依赖。

## 依赖方向

```mermaid
flowchart LR
    App[App<br/>组合根 · 路由] --> Presentation[Presentation<br/>SwiftUI 页面 + ViewModel]
    Presentation --> Domain[Domain<br/>模型 · 状态机 · 匹配 · 仓库协议]
    Data[Data<br/>SwiftData 仓库 · 来源 · 词典加载 · 刷新账本] --> Domain
    App --> Data
    Presentation --> Core[Core<br/>LoadState · 日志 · 日期 · HTML 归一化]
    Data --> Core
    Domain --> Core
```

- `Domain` 不依赖 Presentation / Data / App；允许 `import SwiftData`（仅 `@Model` 声明），不 `import SwiftUI`。
- `Presentation` 只依赖 `Domain` 的协议和值类型，不直接创建 Data 层实现。
- `Data` 实现 `Domain` 的仓库与来源协议；SwiftData 只出现在这一层和 `@Model`。
- `App` 是唯一的组合根：`NextStepApp` 创建 `AppContainer`，通过 SwiftUI environment 注入。

相关 ADR：[0001 单 target + 分层目录](../adr/0001-single-target-layered-folders.md)。

## 组合根

`AppContainer`（`@Observable @MainActor`）持有并装配：

- `ModelContainer` / `mainContext`；
- `SwiftDataApplicationRepository`、`SwiftDataUserProfileRepository`、`SwiftDataJobRepository`；
- `JobSourceFactory`（Remotive + 手动粘贴）、`RefreshLedger`；
- `MatchingLexicon` / `MatchService`（词典加载失败时为 nil，匹配与技能选择降级）；
- `AppRouter`（跨 tab 导航，不是 ViewModel）。

容器创建只发生一次；若本地 store 打不开，`AppRootView` 显示阻塞式中文错误页 + 重试，Debug 构建还可从「关于」清空数据后重启。

## 状态与数据流

- 所有写操作走仓库：Application、JobPosting、UserProfile 各有一个 `@MainActor` 协议 + SwiftData 实现。
- 页面按 spec 选择形态：
  - 只读页面（概览、申请列表、岗位列表）用 `@Query` + 纯函数派生，不配 ViewModel；
  - 有异步、表单或多步操作的页面用 `@Observable @MainActor` ViewModel；
  - 状态历史是唯一的 UIKit/MVC 页面，直接注入 `ApplicationRepository`。
- ViewModel 不持有 `ModelContext`，也不使用 `@Query`；它只调用仓库/匹配服务并映射中文文案。
- 匹配结果是派生数据：不写入任何表，每次读取重新计算。

相关 ADR：[0004 表现层边界](../adr/0004-presentation-boundaries.md)、[0002 @Model 兼作领域模型](../adr/0002-swiftdata-models-as-domain-model.md)。

## 领域模型与删除规则

5 个 `@Model`：`Application`、`JobPosting`、`InterviewRound`、`StatusChange`、`UserProfile`，全部属于 `SchemaV1` 并预留 `SchemaMigrationPlan`。

| 关系 | 删除规则 |
|---|---|
| `Application.interviewRounds` → `InterviewRound` | cascade |
| `Application.statusChanges` → `StatusChange` | cascade |
| `JobPosting.applications` → `Application` | nullify（Application 快照字段保留） |

`Application` 的公司、职位、链接、地点是快照，即使关联的 `JobPosting` 被删除仍可完整显示。`UserProfile` 由仓库 fetch-or-create 保证单例。

## 文件归属

判据不看「这是不是业务规则」，看**几个消费者**。按顺序问三句，第一句有答案就停：

1. **两个以上屏在用** → 提进层根，独立文件。
2. **只一屏在用，且要那一屏的 ViewModel 才成立** → 同目录 `View+职责.swift`，用 extension 拆。
3. **只一屏在用，且自己就是一件 UI**（只吃数据值或闭包）→ 本屏 `Component`，一件一文件。

第 2 与第 3 的分界不靠「够不够独立」这种话，靠一句能 `grep` 的话：**这个件里出不出现本屏的 `XxxViewModel`**。出现，它就是那一屏的一部分（样本头、筛选、分组、刷新提示），进 `+职责`；不出现，它是一块能搬到别处的 UI（卡片、行、徽章、空态），进 `Component`。

一个屏 = 一个 `View` 类型 = 一个主文件；摊开是 `屏/XView.swift` + `XView+职责.swift`。把屏的装配拆成同级散文件不算拆好：读代码时看不出哪些文件属于同一个屏。`Component` 是屏自己的抽屉，不是第二个 `Shared`——层根不允许出现 `Component`。

两条代价要认：

- 跨文件的 extension 读不到 `private`，被扩展读的 `@State` / `@Environment` 由 `private` 变 `internal`。状态仍留在主文件，扩展只读不写。
- `Component` 里的件仍然只属于这一屏。同一个 card 被两屏用到，它该上层根，不该两边各放一份。

大文件先认病灶再拆，两种病灶两副药：

| 病灶 | 判别 | 药 |
|---|---|---|
| 组件堆 | 屏里出现 `private struct …: View` | 按上面第 2 / 3 条分家 |
| 方法堆 | `grep -cE "private (func|var).*some View"` 高 | `View+职责.swift`，一个职责一个文件 |

`+职责` 的文件名要说清它装什么（`+Header`、`+Sections`、`+States`、`+Bindings`），不是笼统的 `+Layout`。`+Action` 是唯一按「改状态」命名的例外：它不画东西，只把按钮的意图交给 ViewModel。

这一轮按上面的分法拆过一遍，各处落点即判例：`DiscoverView` 的 16 个内嵌件里，7 个读本屏 ViewModel 的进了 `DiscoverView+Header` / `+Filter` / `+Sections` / `+States`，9 个只吃数据的进了 `Discover/Component`；`JobMatchSection` 的 6 个、`JobDetailView` 的 5 个（含通用的 `DetailCard`）全部自足，一并进 `Discover/Component`；`ManualImportView` 的表单和 `JobDetailView` 的导入条要本屏 ViewModel，成了 `+Form` / `+ImportCTA`；`AboutView` 那个 DEBUG section 自成一件，进 `Profile/Component`。方法堆三处按职责拆：`DashboardView` 的 `+Agenda` / `+Progress` / `+RecentUpdates` / `+Chrome`，`ApplicationDetailView` 的 `+Content` / `+Rounds` / `+States` / `+Bindings`，`ProfileView` 的 `+Form` / `+Actions`。

已判例并已执行（原在 `Presentation/Applications/`）：`ApplicationDeadlineWindow` 下沉到 `Domain/`——它装的是 ADR-0005 的截止窗口，不是展示；`ApplicationNodeCopy`、`ApplicationDateFormatting`、`ApplicationListFilter` 的枚举上到层根；`ApplicationListFilter` 里的 `isActive` / `isEnded` 归 `Domain/ApplicationStatus`。同批被反方向检查揪出来的还有 `ApplicationStatusBadge`、`TagFlowLayout`：被两屏组合进各自界面，按同一条规则上了根。`ApplicationListBuilder`、`ApplicationJobPostingSummary`、`ApplicationsRoute` 只服务本屏，留。

**公共目录就是表现层的根**：跨屏件平铺在层根下，不建子目录，不起第二个名字——`MatchAvailability.swift` 直接放在表现层的根上。根目录的名字已经是层名，所以「那一格叫什么」不需要回答：它不需要存在。`Core/` 不合格：它装「无业务概念的基础设施」，而跨屏的展示件带业务概念（画像门槛）和界面文案；同级新目录不合格：里面只有表现层的东西，不成层。

层根现在九件，共同点是「没有独属某一屏」：`MatchAvailability`、`MatchScorePill`、`MatchCardPresenter`、`MatchBand+Display`（匹配展示，Discover + Applications）、`ApplicationNodeCopy`、`ApplicationStatusBadge`（申请行与看板行共用）、`ApplicationDateFormatting`（三屏）、`ApplicationListFilter`（枚举被 App 路由与两屏共用）、`TagFlowLayout`（Discover 与 Profile 的标签流）。

层根与屏目录之间由 `NextStepTests/Conventions/PresentationLayoutTests` 双向守着：层根下的 `.swift` 只被一个屏引用、或没有屏引用，变红；屏目录里的类型被另一个屏引用，也变红。屏内那三分法另有四条：屏里出现内嵌的 `private struct …: View` 变红（它没归位），`Component` 下的文件不是恰好一个 `View` 变红，`Component` 下的文件提到本屏 `XxxViewModel` 变红（它不是独立 UI），层根出现 `Component` 目录变红。**导航不算组合**：被两处推入或弹出的屏（`ApplicationDetailView` 被两个 Tab 推入、`StatusHistorySheet` 从详情弹出）仍然属于它自己的目录，搬到根反而把它从所属功能里摘走。入口屏的名字以 `View` / `Sheet` / `Controller` 结尾，检查跳过这些名字；不叫这些名字却被两屏用到，说明它没有自己的屏——那正是共享零件的样子。

## 目录

一行一个目录的清单在 [README 的分层表](../../README.md#架构与分层)，这里不重复。要让文件落对地方，看上面「文件归属」；「不装什么」由 `NextStepTests/Conventions/` 的测试守着，违反会让 `scripts/ios test` 变红。

## 并发与错误

- Swift 6 语言模式，默认 MainActor 隔离；网络与解码在后台，落库回主线程。
- Data 层抛 typed error（`JobSourceError`、`RepositoryError`、`ApplicationTransitionError`），ViewModel 映射中文文案；原始 error 只进 `os.Logger`，不展示给用户。
- 日志按 `app / data / matching / ui` 分 category，全仓库无 `print`。
