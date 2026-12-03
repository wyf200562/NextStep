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

判据不看「这是不是业务规则」，看**几个消费者**。屏是目录，目录里一套四件：`XView`（屏）、`XViewModel`（状态）、`XComponents`（子组件）、`XHelpers`（派生、格式化、文案）。缺的那件不建空文件。

```text
Presentation/
├── Common/                            两个以上屏在用
│   ├── CommonComponents.swift         跨屏视图：状态徽章、分数胶囊、技能流
│   ├── ApplicationPresentation.swift  申请节点、节点文案、列表筛选
│   ├── MatchPresentation.swift        匹配可用性、分档着色、卡片文案
│   ├── DateFormatting.swift           日期文案（申请、看板）
│   └── JobTypeOption.swift            岗位类型选项
├── Discover/                          一个功能一个目录
│   ├── DiscoverView.swift             ┐
│   ├── DiscoverViewModel.swift        │ 发现屏这一套
│   ├── DiscoverComponents.swift       │
│   ├── DiscoverHelpers.swift          ┘
│   ├── JobDetailView.swift            ┐
│   ├── JobDetailViewModel.swift       │ 岗位详情屏这一套
│   ├── JobDetailComponents.swift      │
│   ├── JobDetailHelpers.swift         ┘
│   ├── ManualImportView.swift           手动导入屏：没有 helper 就不建那一件
│   ├── ManualImportViewModel.swift
│   ├── ManualImportComponents.swift
│   ├── DiscoverTabView.swift            壳：tab 与导航栈
│   └── DiscoverRoute.swift              壳：路由枚举
└── …
```

三句话，第一句有答案就停：

1. **两个以上屏在用** → `Presentation/Common/`。带业务概念的展示件也算，所以不进 `Core/`——那一层不装业务。
2. **只一屏用，本身就是界面里的一件** → 那一屏的 `XComponents.swift`。卡片、行、徽章、空态都在这里，一件不占一个文件。
3. **只一屏用，不是界面** → 那一屏的 `XHelpers.swift`。派生、分组、格式化、中文文案、只被本屏读的枚举。

「屏」是那个 `View` 类型，不是目录：`Presentation/Discover/` 里放着三个屏（发现、岗位详情、手动导入），靠文件名看出哪四个是一套。文件名就是类型名，`grep -l JobDetailViewModel` 直接落到文件上。

四件之外只有三种壳，它们不画东西：`XTabView`（tab 与导航栈）、`XRoute`（路由枚举）、`XSheet` / `XViewController`（从别处推入或弹出的屏、唯一的 UIKit 屏）。

两处代价要认：

- `Presentation/Common/` 是「通用」的落点，不是新的 `Shared`。门槛是「两个以上屏」，不是「懒得想它属于谁」：一条测试要求 `Presentation/Common/` 里的文件至少被两个屏读，另一条要求屏目录里没有跨屏件，两边一起把文件挤到正确的一侧。
- 组件文件里的件是 `internal`，不再是 `private`——同屏的 `XView.swift` 要把它们组合进来。`private` 只留给文件内部的实现细节。

导航不算组合：被两处推入或弹出的屏（`ApplicationDetailView` 被两个 tab 推入、`StatusHistorySheet` 从详情弹出）仍然属于它自己的目录，搬到 `Presentation/Common/` 反而把它从所属功能里摘走。入口屏的名字以 `View` / `Sheet` / `Controller` 结尾，检查跳过这些名字。

这些不是口头约定：`NextStepTests/Conventions/PresentationLayoutTests` 守着文件名、主件、`Presentation/Common/` 的门槛和两个方向，违反会让 `scripts/ios test` 变红。

## 目录

一行一个目录的清单在 [README 的分层表](../../README.md#架构与分层)，这里不重复。要让文件落对地方，看上面「文件归属」；「不装什么」由 `NextStepTests/Conventions/` 的测试守着，违反会让 `scripts/ios test` 变红。

## 并发与错误

- Swift 6 语言模式，默认 MainActor 隔离；网络与解码在后台，落库回主线程。
- Data 层抛 typed error（`JobSourceError`、`RepositoryError`、`ApplicationTransitionError`），中文文案长在错误类型的 `message` 上（`JobSourceError` 是样板）；ViewModel 只留每流程一条 fallback，原始 error 只进 `os.Logger`，不展示给用户。
- 日志按 `app / data / matching / ui` 分 category，全仓库无 `print`。
