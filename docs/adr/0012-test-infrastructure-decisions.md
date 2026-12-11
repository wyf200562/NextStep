# 测试基建的既定决策

ADR-0008 禁注时，测试目标里的非显然决策收编于此。共同主题：测试的**独立性与确定性**——oracle 不派生自实现、时钟不读墙、桩的并发契约写明、检查器把看不见的如实记账。

- **独立转写 oracle**：`NextStepTests/Domain/ApplicationStateMachineTests.swift` 与 `NextStepTests/Features/ApplicationDetailViewModelTests.swift` 的期望集合从状态转移表独立转写（规范序），不派生自实现——表漂移时测试在两个方向都红（表：`docs/design/application-lifecycle.md`）。
- **全局桩须串行**：`NextStepTests/Support/URLProtocolStub.swift` 是进程级单例状态，用它的 suite 必须 `.serialized`；URLSession 在后台线程调协议，状态访问加锁。
- **假件不载规则**：`NextStepTests/Support/FakeMatchProvider.swift` 只按 `identityKey` 收窄给定的 evaluation、verdicts 与 gate 状态，匹配规则永远住引擎；`NextStepTests/Support/FakeApplicationRepository.swift` 只录音、返回合成模型——时钟随 init 注入、默认 `FixedDateProvider`，nil statusDate 盖 `dateProvider.now`，盖印时刻由 `NextStepTests/Support/FakeApplicationRepositoryTests.swift` 断言钉住（issue #61）。
- **固定字面量日期**：`NextStepTests/Support/MatchFixtures.swift` 的日期是字面量不读钟；`band(for:)` 只为「捏造的分数配上可信的档位」而设，引擎的档位表在 `MatchingEngineTests`，这里不是权重表。
- **注入时钟**：仓库用当前时刻盖 `lastModifiedAt`，`NextStepTests/Support/MutableDateProvider.swift` 让测试把钟从创建拨到编辑。
- **逆序插入**：`NextStepTests/Data/SwiftDataJobRepositoryTests.swift` 先插与期望相反的顺序，未排序的 fetch 过不了测试。
- **够不着的输入也要钉**：编辑模式藏起状态选择器，`ApplicationEditorViewModelTests` 仍显式设 `initialStatus` 走 UI 够不着的路径，钉住「保存忽略状态」。
- **Doc 路径守卫**：文档互指的路径没有别的守护，死链要等新人上当才可见——`DocPathTests` 读文档树（无 `@testable` import）校验反引号路径与相对链接。
- **三基解析序**：文档里命名的路径按「文档自身目录（markdown 链接）→ 仓库根（`docs/adr/`）→ 源码根（`Domain/` 即 `NextStep/Domain/`）」解析（`NextStepTests/Conventions/RepositoryTree.swift` 的 `resolves`）。
- **检查器盲区如实记账**：`MatchingSeamTests` 的禁止集从匹配模块自身声明推导，新内部类型免登记、白名单才需要决策；看不见的：经允许类型成员够到的助手、运行时拼名、模块外声明。`PresentationLayoutTests` 看不见嵌套类型、字符串里的名字、extension 成员——它抓「整个文件放错地方」，不做依赖图。`LayerBoundaryTests` 单模块下 Domain 调 Data 无语法痕迹，只查框架 import、文件归属与 Data 命名，其余留给 review。

## Considered Options

- **逐条就地注释。** 被否：ADR-0008 已禁止；oracle 与盲区说明是跨 suite 的契约，一处一份才不会漂。
- **假件时钟记成裸 `var now: Date`。** 被否：真仓库吃 `any DateProvider`，假件取同一形状才能共用 `MutableDateProvider` 的拨钟用法；盖印断言也只认注入时刻，不认墙钟。
- **写进各 design doc。** 被否：测试基建的读者是写测试的人，单一入口比散在四份 design doc 里可发现。

## Consequences

- 盲区清单随检查器能力变化而更新此账本；新增测试基建（新桩、新假件、新检查器）先在此记一行再写代码。
- Oracle 独立性以「表只有一份、期望独立转写」为前提；表搬家（如从 design doc 到 issue）时，两边同步改。
- `.serialized` 契约是硬约束：并发 suite 复用进程级桩时，构建闪烁就是违反了这条。
