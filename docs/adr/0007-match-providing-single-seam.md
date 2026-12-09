# 匹配：所有匹配知识收进 MatchProviding 一条接缝

匹配的领域规则曾以 33 处依赖（生产 22、测试 11）泄漏在接缝外：表现层复写实习判定与第四份岗位类型词表、直取引擎门槛常量、从空字典反推匹配可用性。决定：`MatchProviding` 保持唯一接缝，收口为三个永不抛错的方法——`evaluate(jobs:)` 返回 `MatchEvaluation`（匹配可用性 + 按 `identityKey` 的逐岗位结果，单岗位即批量之一）、`eligibility(jobs:)` 恒可调并内部降级（原表现层「第三层」兜底判定住进这里：词典在按岗位类型与地点，词典挂只按类型、地点宁放行不误报）、`profileGateStatus(skills:targetRoles:)` 回答画像门槛（词典不可用回 nil）；匹配可用性与门槛执法都归模块，`matchProvider` 恒在（词典加载失败时装配自报不可用的 `MatchService(lexicon: nil)`）；词典访问统一经零方法的 `MatchingLexicon` 容器，技能名随 `Skill` 值随行；typed `JobType` 落领域，摄入只搬运、不做标题推断。外接 LLM 复用同一协议的承诺是语义上的「单门不变」。

## Considered Options

- 接口摆「判定 + 可用性标签」两块、调用方组装。被否：降级组装权应收进模块——「恒可调、内部降级」让表现层不再裁决哪条判定权威。
- 现在预留 async 位使换法非破坏。被否：承诺的是单门不变，方法签名与 actor 隔离是实现形状；`JobSource` 的 async 统一有当下事实撑腰（Remotive 本就是网络调用），这边唯一的 async 消费者是假想的。
- 另造 `MatchSkill` 承载匹配结果的技能。被否：它是 `Skill` 减分类的零行为映射，`matchedSkills` / `missingSkills` 直接用 `[Skill]`。
- `MatchingLexicon` 加转发方法（`skill(named:)` 一类）方便调用方。被否：零方法容器过 deletion test，价值在「唯一被加载、持有、注入的形态」；Presentation/App 持有子词表值即 Conventions 测试失败。
- Profile 的注入入口捆成聚合结构。被否：两条接缝可用性不同轴（接口恒在、词典 Optional），直传两参零行为损失。
- 把 `docs/design/matching-engine.md` 归并进本 ADR。被否：ADR 记决策、design doc 记引擎机制，两个家分开；机制文档原地保留，执行期对齐接缝一节。

## Consequences

- 表现层删除三份可用性反推、实习字面量、复写的岗位类型词表与词典直传；`MatchingEngine`、`ResolvedProfile`、门槛常量、文本归一化的匹配半边沉为模块私有，通用半边（NFKC / 标点 / 词边界搜索）拆去 Core，JD 高亮与 Data 的 HTML 清洗共用。「只看实习」与分组改吃 `JobVerdict`（`isInternship` 随判定出接缝），标题推断出的实习不再被漏掉。
- Conventions 机械执法（盘点证实此前对匹配符号零命中）：Presentation/App 出现子词表类型即测试失败；再加匹配符号扫描（白名单为接缝类型），照 `presentationNamesNoDataImplementation` 先例。
- 换法代价（外接 LLM 时照付）：`evaluate` 演化 async ⇒ 三个读分 ViewModel、两个协议替身与相应断言连带改写；`unavailable` 成因改述为「服务不可达 / 计费」；批量面保留——按次计费下批量恰是控成本形状；LLM 正位 `evaluate`，`eligibility` 与 `profileGateStatus` 保持本地恒量（微秒级查表、可降级、离线可用，热路径不走网络）。调用面今天在主 actor 同步可用，`@MainActor` 只为 SwiftData 读取——async 化既为 LLM 开门，也为批量计算挪出主线程开门。
- `MatchResult` 字段分层：协议承诺 `eligibility`、`score`、`band`、`matchedSkills` / `missingSkills`、`reason`（换法仍保证，UI 可长期依赖）；`components`（含 `maxima`）、`confidence`、`evidence` 是引擎实现细节，换法不保证。画像门槛只承诺执法归属（没满不给分），「3 个可解析技能 + 1 方向」的判据措辞随换法可重述。
- 摄入只搬运：「未选岗位类型且标题含 intern / 实习 → 保存为 internship」条款（`docs/design/ingestion.md`、`docs/design/ingestion-architecture.md`、`docs/design/project-overview.md` 三处）由本 ADR 取代，执行期随 `ManualJobSource` 的推断一起移除；ADR 0003 本身不含该句，无需注记。岗位类型存量零迁移：存储列改名 `jobTypeRaw`（typed view 占用 `jobType`），宽容解析接住旧拼写，`JobTypeOption` 删除。
- Profile 装配：`matchProvider` 恒在非 Optional，`matchingLexicon` 保持 Optional（nil 即词典挂，仅剩技能选择器一个消费者）；「门槛提示静音 ⇔ 选择器接管『技能词典暂不可用』」是装配不变量，由组合根同一词典局部量喂两处保证。
- 引擎机制见 `docs/design/matching-engine.md`（本 ADR 只记接缝决策）；33 条泄漏点的逐条去向见[落稿票决议](https://github.com/wyf200562/NextStep/issues/46)。
