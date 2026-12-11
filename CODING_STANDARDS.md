# CODING_STANDARDS.md

Review 时执行这份文件。

## 注释

`NextStep/` 与 `NextStepTests/` 的 Swift 源码零注释（`// MARK:` 除外），构建即执法；政策见 `docs/adr/0008-comments-are-banned.md`，存量收窄走 `.opencode/skills/delete-comment/SKILL.md`。diff 里的 `NextStepTests/Conventions/CommentBaseline.txt` 只许随源码下调。

每类知识长在它自己的家里，review 查的是家：

- **文案、规则、期望值长在代码里。** 常量、类型、断言是它们的家；期望值写在测试断言里，不写在 fixture 的旁白里。
- **要活过这个文件的决策与不变量长在 ADR 或 design doc。** `docs/adr/`、`docs/design/` 是它们的家；历史属于 ADR 的 Considered Options。

执法够不着的文件（脚本、文档示例）过**删除测试**：删掉它，代码还缺信息吗？不缺，删。缺，先让代码说——更好的名字、抽出的类型、一个常量、一条断言、一个测试都比注释活得久，而且受检查、不会说谎；真说不出的那一小类，一两行留在该行正上方。
