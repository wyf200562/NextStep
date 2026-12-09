# NextStep

NextStep 是一个 iOS 实习申请追踪与岗位发现应用：追踪投递状态，并从 Remotive 或手动粘贴的 JD 中发现和匹配岗位。

## Language

### 岗位与申请

**JobPosting（岗位发布）**:
从数据源（Remotive 或手动粘贴）获得的一条岗位信息，包含标题、公司、地点、标签、来源链接和 JD 文本。
_Avoid_: JobDescription（只是其中的 JD 文本）, Job（太泛）

**JD（职位描述）**:
JobPosting 中的职责与要求文本，是 JobPosting 的一部分，不是独立实体。
_Avoid_: 用 JD 指代整个岗位发布

**JobIntakeMethod（岗位获取方式）**:
JobPosting 进入本机的渠道：Remotive API 或手动粘贴；未来可扩展 URL 导入。
_Avoid_: source, fetchedMethod（易与 HTTP 请求方法混淆）

**JobType（岗位类型）**:
岗位发布的雇佣类型词汇，全库唯一一份：实习、全职、合同、自由职业、兼职。来源原文与存量数据读入时经统一解析归入其一，归不进的按无类型处理、原样展示。「标题像实习」的判定属于分组判定，发生在匹配评估里；摄入与表单只表达明说的类型。
_Avoid_: 用字符串字面量比对岗位类型；把标题推断出的实习写成存储值

**JobIdentityKey（岗位身份键）**:
JobPosting 的稳定身份字符串，由获取方式与外部 ID（或本地 UUID）组成，如 `remotive:12345`；用于刷新时 upsert 去重，不同于本机主键 `id`。
_Avoid_: dedupeKey（偏实现）, externalKey（手动录入并不 external）

**JobSource（岗位来源）**:
岗位数据进入 NextStep 的统一来源；每个实现对应一种获取方式（Remotive、手动粘贴、未来的 URL 导入）。
_Avoid_: JobService, JobAPI, JobProvider

**JobPostingDraft（岗位草稿）**:
来源产出的、尚未持久化的岗位数据；经 JobRepository 转换后才成为 JobPosting。
_Avoid_: JobDTO, JobPayload, RawJobPosting

**JobRepository（岗位仓库）**:
JobPosting 在本机的唯一持久化入口，负责缓存、按 identityKey 去重 upsert 与刷新节流。
_Avoid_: JobStore, JobCache, JobManager

**JobQuery（岗位查询）**:
与具体来源解耦的岗位查询条件，包含关键字、分类和数量。
_Avoid_: SearchParams, JobFilter

**Application（申请记录）**:
用户针对一个岗位建立的一条投递记录，承载状态、状态历史、截止日期、备注，并可选关联 JobPosting。
_Avoid_: JobApplication, 投递（作为实体名时）

**ApplicationDraft（申请草稿）**:
编辑器或岗位导入产出的、尚未持久化的申请数据，只含用户可编辑的六个字段；经 ApplicationRepository 转换后才成为 Application。回填的状态日期与初始状态不属于草稿，由创建调用单独携带。
_Avoid_: ApplicationForm（那是表单状态）, ApplicationDTO

**Deadline（下一个节点）**:
Application 当前的下一个节点时刻，一个申请只有一个。投递截止、OA 截止、面试、offer 回复截止都占这一个位置，节点过去后由用户推进到下一个。它由用户手动维护，因为这些时刻多由邮件、社交软件或招聘软件告知，无法自动获取。
_Avoid_: DueDate, ApplyBy（比 Deadline 更窄）, NextNode（它就是 Deadline，不是另一个概念）

**Overdue（已过）**:
Deadline 早于此刻的状态，表示用户该把它推进到下一个节点了。它不是「即将到来」的一部分，只在概览作为待更新的提示出现。
_Avoid_: isPast（实现名）, Expired（易与 offer 过期混淆）

**InterviewRound（面试轮次）**:
Application 下的一轮面试记录，包含日期、形式、备注和结果。轮次日期是那场面试的历史记录与排序依据，不参与「即将到来」的判定——「接下来」只由 Deadline 表示。
_Avoid_: Interview

**StatusChange（状态变更）**:
Application 状态的一次转换，记录 from、to、changedAt 和可选备注。
_Avoid_: StatusHistory（它是集合概念）

### 申请状态

**wishlist（想投）**:
Application 尚未提交申请时的初始状态，表示用户想投、先占位。
_Avoid_: Saved, Bookmark

**applied（已投）**:
申请已提交、等待公司回复的状态。
_Avoid_: Submitted

**OA（在线笔试/测评）**:
公司发出的在线笔试或测评阶段，是申请流程中的一个状态，不是 InterviewRound。
_Avoid_: Assessment, 笔试（英文枚举名统一用 OA）

**interview（面试）**:
申请进入面试流程的状态；具体轮次由 InterviewRound 记录。
_Avoid_: Interviewing

**offer（录用）**:
公司给出录用意向的状态；v1 视为成功终态。
_Avoid_: Accepted（v1 不区分接受/拒绝）

**rejected（被拒）**:
公司拒绝申请的状态；v1 终态，可通过显式「重新打开」回到流程中。
_Avoid_: Failed, Declined

**withdrawn（主动撤回）**:
用户主动撤回或放弃申请的状态；v1 终态，可通过显式「重新打开」恢复。
_Avoid_: Cancelled, Abandoned

### 匹配

**MatchProviding（匹配接缝）**:
匹配模块对外的唯一接口：评分、分组判定、画像门槛查询都从这条接缝出，表现层不接触任何匹配实现；外接 LLM 时复用同一协议，承诺这条门不变。
_Avoid_: MatchService（接缝的本地实现，不是接缝本身）, 绕过接缝直取 MatchingEngine

**UserProfile（用户画像）**:
用于匹配的全局用户信息：技能、目标方向、地点/时区、可实习时间和毕业年份。
_Avoid_: Profile, Resume

**TargetRole（目标方向）**:
UserProfile 中用于匹配的岗位方向列表，例如「iOS 开发实习」「移动端」；匹配时与 JobPosting 的 title/tags 比对。
_Avoid_: TargetDirection（代码与文档统一用 TargetRole）

**匹配词典（MatchingLexicon）**:
技能、方向、地点三份数据驱动词表的总和，也是词典数据的唯一形态——加载、持有、注入都以它为单位。需要词典内容的调用方从它取用；Domain/Matching 与 Data/Matching 之外不持有任何一张子词表。
_Avoid_: 词典容器（「容器」是实现形状，不是数据本身）, 词库, 子词表名单独外露（SkillLexicon 等只在匹配模块内部传递）

**Skill（技能词条）**:
匹配词典中的一条 canonical 技能，包含 id、名称、中英文别名和分类；用于从岗位文本中识别技能、在技能选择器中展示，匹配结果直接携带本词条。它是词典数据，不是独立持久化实体。
_Avoid_: SkillEntity（v1 不建实体）, SkillLabel, MatchSkill（单一概念单一类型，已否——匹配结果不再另造技能类型）

**MatchResult（匹配结果）**:
由 UserProfile 与 JobPosting 计算出的派生结果，包含分数、匹配技能、缺失技能、分项解释和 eligibility；不持久化在 Application 上。
_Avoid_: MatchScore（只是其中一部分）

**MatchingEngine（匹配引擎）**:
由 UserProfile、JobPosting 和匹配词典计算 MatchResult 的纯计算模块；不读写存储。
_Avoid_: MatchCalculator, Matcher

**Eligibility（符合性）**:
岗位侧的分组判定，回答「这个 JobPosting 进符合组还是不符合组」。只依据岗位类型与地点两条硬规则：非实习、地点不符 ⇒ 不符合；技能与方向不参与，它们影响的是匹配分，不是资格。词典不可用时仍可判定，降级为仅岗位类型、地点宁放行不误判。
_Avoid_: isInternship（同一条类型规则导出的岗位属性，供「只看实习」过滤用，不是判定本身）

**MatchAvailability（匹配可用性）**:
用户侧状态，回答「这轮给不给得出匹配分、为什么」：ready（画像门槛已满足）、profileIncomplete（门槛未满，补齐即可）、unavailable（词典不可用或画像读取失败）。由匹配模块显式报告，不靠空结果暗示；门槛未满与不可用对用户的行动建议不同。
_Avoid_: MatchStatus（「状态」过宽，这个词特指匹配能不能产出分）

**ProfileGate（画像门槛）**:
匹配的前置规则：UserProfile 至少有 3 个词典可解析的 Skill 和 1 个非空 TargetRole。不满足 ⇒ 不给匹配分（MatchAvailability 为 profileIncomplete），分组判定照给。门槛归匹配模块：它执法，其他层只查询（profileGateStatus），不自算、不重写。
_Avoid_: Gate（裸词，不指明是谁的门槛）, Threshold（门槛是复合规则，不是单个数字）

**技能标签**:
匹配解释中表示一项技能的小标签，分“已匹配/缺失”两种状态；是展示元素，不是领域实体。
_Avoid_: Chip, SkillLabel

### 代码分层

**App（组合根）**:
应用的入口与装配处：`NextStepApp` 创建 `AppContainer`，把仓库、来源、匹配服务和路由装好后注入 SwiftUI environment。
_Avoid_: Application（那是申请记录）, 根视图（`RootTabView` 是视图，属表现层）

**Presentation（表现层）**:
SwiftUI 页面与 ViewModel 所在的层，只依赖 `Domain` 的协议和值类型。
_Avoid_: UI（容易被读成"不含 ViewModel"，已否）, Features（旧名）, 界面层

**屏（Screen）**:
一个 `View` 类型，对应的文件是 `XView.swift`；它下面可能还有 `XViewModel` / `XComponents` / `XHelpers`，一套最多四件，同屏共用的就这几件。
_Avoid_: 页面（和 tab 混）, 模块（那是层的名字）

**Common（跨屏件目录）**:
`Presentation/Common/`：两个以上屏在用的展示件落在这里。门槛是消费者数量，不是「不知道放哪」。
_Avoid_: Shared（旧名，已否）, Utils, Helpers（那是单屏的件）

**Domain（领域层）**:
模型的形状与业务规则所在层：`@Model`、状态机、匹配引擎、仓库与来源协议。
_Avoid_: 业务层, Model 层, Core（Core 无业务依赖）

**Data（数据层）**:
`Domain` 协议在本机的实现：SwiftData 仓库、Remotive 与手动来源、词典加载、刷新账本。
_Avoid_: 数据库层, 持久层（来源与词典不属于持久化）

**Core（基础设施层）**:
无业务概念的基础设施：`LoadState`、`DateProvider`、`HTMLTextNormalizer`、`AppLogger`、`WebURL`。
_Avoid_: 公共层, Utils

**Resources（资源目录）**:
技能、方向、地点词典的 JSON 数据，不含代码。
_Avoid_: Assets（`Assets.xcassets` 装的是图和颜色）
