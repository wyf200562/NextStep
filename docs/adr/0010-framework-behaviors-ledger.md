# 框架与存储行为账本

框架与存储层有若干「代码绕着走」的行为，散点不足以各立 ADR，就地注释已被 ADR-0008 禁止，故收编为一册账本。每条记三样：框架行为、绕法、站点。新增绕开时在此追加，能先用测试钉住的先钉测试。

- **OSLog**：`OSLogMessage` 不能用 `+` 拼接——汇总日志先拼普通 `String`，以单次 public 插值进日志（`NextStep/Data/Sources/RemotiveJobSource.swift`）。
- **SwiftData 删除先置空逆关系**：删 `InterviewRound` 前先取 `round.application`，删除后 owner 仍在、`lastModifiedAt` 有处可写（`NextStep/Data/Repositories/SwiftDataApplicationRepository.swift`；行为无测试钉住）。
- **SwiftData to-many 无序**：轮次的展示顺序与 id 平手在 `NextStep/Presentation/Applications/ApplicationDetailViewModel.swift` 强加，与申请列表同一规则。
- **`ModelContext` 不持有容器**：in-memory 容器必须活得比仓库久（`NextStepTests/Data/ApplicationRepositoryTests.swift`、`NextStepTests/Features/ProfileViewModelTests.swift`）。
- **枚举 raw 值是落库 schema 的一部分**：`NextStep/Domain/ApplicationStatus.swift` 与 `NextStep/Domain/JobIntakeMethod.swift` 的 raw 值不经迁移不得改（`JobType` 的存量宽容解析已由 ADR-0007 记录）。
- **SwiftUI 同一视图多个 `.sheet` 不共存**：`NextStep/Presentation/Applications/ApplicationDetailView.swift` 用一个 enum 绑定承载编辑器、状态变更、轮次编辑、状态历史四张纸。
- **SwiftUI 纸 dismissal 中 present 的 alert 会被吞**：「标为面试」提示从 `onDismiss` 里发，不从纸内发（同上文件）。
- **SwiftUI 纸在时压制 alert**：每张纸内联展示同一错误，弹窗加内联等于一次失败报两遍（同上文件）。
- **SwiftUI 想在离开时确认就得干掉系统返回**：`NextStep/Presentation/Discover/ManualImportView.swift` 有内容时用自定义取消键替换返回键，swipe-back 随之失效；空表单直接离开。
- **UIKit**：`NextStep/Presentation/StatusHistory/StatusHistoryViewController.swift` 每次呈现新建控制器，无刷新路径——重开即重查。
- **存储生命周期**：`NextStep/Data/Persistence/DemoDataResetter.swift` 先删子后删父（轮次/状态记录 → 申请 → 岗位 → 画像），级联规则不必二次开火；账本清空放在 save 成功之后，save 失败配额不动、可重试。`NextStep/Data/Persistence/NextStepMigrationPlan.swift` 只允许 v1.x 加法式轻量迁移；破坏性变更必须清库并向用户明说。

## Considered Options

- **逐条一个 ADR。** 被否：十来条散点各立 ADR 是噪音；账本集中、可追加。
- **就地留一行「为什么」。** 被否：ADR-0008 已否决——就地注释是第三份拷贝，会腐化。

## Consequences

- 条目与代码漂移时以代码为准，当场改账本。
- 账本条目带站点不带行为细节：细节住在代码与测试里。
- 未被测试钉住的框架行为（如删除置空逆关系）是账本里最脆的一类，补测试优先于补文字。
