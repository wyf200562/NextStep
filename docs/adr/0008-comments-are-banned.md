# 注释全面禁止：决策进 ADR，存量走棘轮

注释会变老，而 agent 把注释当事实读——一条过期注释会把下一次改动引向错误决定（`CODING_STANDARDS.md` 的删除测试由此而来——删与不删，全凭 review 一双眼）。全库逐行盘点后决定：`NextStep/` 与 `NextStepTests/` 的 Swift 源码禁止注释，机械执法收进 Conventions——`NextStepTests/Conventions/CommentPolicyTests.swift`，与 `scripts/comments` 共用同一套扫描语义：只认 `//` 与 `///`，字符串字面量里的 `//` 不算，`/* */` 与 raw 多行字符串直接拒收。存量钉在 `NextStepTests/Conventions/CommentBaseline.txt`：只降不升，未列出的文件额度为零；唯一收窄途径是 `/delete-comment` skill。`// MARK:` 豁免：它是 Xcode 的导航元数据，不承载会腐化的信息。

## Considered Options

- **一次删净，不留基线。** 被否：Decision Record 的搬迁要逐条判断，一次删净等于承诺所有决策当场搬完；搬不干净的会连信息一起被删。棘轮把存量钉住，清理期不新增、只递减。
- **豁免 `///` 文档注释。** 被否：QuickHelp 的便利不足以抵消腐化；API 契约与稳定性承诺的家在 ADR 与 design doc，期望值的家在测试断言。
- **用 SwiftLint 执法。** 被否：repo 的机械门禁统一在 Conventions，测试失败即构建失败；`.swiftlint.yml` 只承担放宽长度规则的职责。
- **代码里保留一行「为什么」指回 ADR（CODING_STANDARDS 曾允许）。** 被否：指针同样会腐化；决策由 ADR 承载、路径由 Conventions 校验，代码里的指针是第三份拷贝。

## Consequences

- 新注释 = 构建失败。决策、不变量、别处看不到的约束写进 ADR 或 design doc；期望值写进测试断言；其余一切靠名字、类型、常量与断言自陈。
- Excuse 类注释删除时，被原谅的 hack 本身开 GitHub issue 追踪，不随注释消失。
- 基线只随源码同 PR 收窄，源码与基线一起提交；`CommentPolicyTests` 与 `scripts/comments` 的扫描语义须保持一致，冲突时以测试为准。
- 存量清零后基线文件保留：它是「额度为零」的机器可读形态，也是任何漏网注释的显式档案。
