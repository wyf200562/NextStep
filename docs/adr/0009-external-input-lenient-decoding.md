# 外源输入一律宽容解码，身份字段决定可用性

外部数据（Remotive API 载荷、用户粘贴的 URL 与 JD）不可控也不可复现，决定统一走「字段级容错」：任何单个字段坏掉只让该字段为 nil 或跳过该条目，绝不炸掉整批；条目是否可用只由身份与展示必需字段决定。落到三处：

- `NextStep/Core/WebURL.swift` 是 Remotive 载荷与所有用户输入共用的唯一校验器，同一字符串处处同判。补全规则（无自身 scheme 的输入补 `https://`）以**形状**为准——`://` 或先于任何斜杠的冒号——绝不以「解析失败」为准，否则 `mailto:a@b.com` 会被补全成假 web 域名；补全后的 host 必须含点，一个词不是域名，补前缀不降低对垃圾的门槛。
- `NextStep/Data/Sources/RemotiveDTO.swift` 按字段 `try?` 解码：`job-count` / `total-job-count` 等元数据只作诊断，类型漂移解码为 nil 即可，绝不连累每日样本；`id` 今天是数字、也接受数字字符串，格式漂移保条目不弃条目；`publication_date` 无时区（如 `2026-11-06T08:51:01`）按 Remotive 发布 UTC 的既定事实以 GMT+0 解析。
- `NextStep/Domain/Jobs/JobPostingDraft.swift` 的 `unclassifiedJobTypeText`：岗位类型文本归不进 `JobType` 时原样保留展示，不丢弃。

## Considered Options

- **引第三方 HTML/URL 解析库。** 被否：repo 零第三方依赖，且宽容语义要自定义，库的严格性恰是负担。
- **每个入口各写各的校验。** 被否：同一字符串两处不同判是实际会发生的 bug 形态；`WebURL` 单点收口。
- **元数据解码失败即整体失败。** 被否：诊断字段为一次类型漂移炸掉整批可用数据，代价倒挂。

## Consequences

- 一个字段坏 = 该字段 nil 或该条目跳过；`RemotiveDTOTests` 的跳过用例钉住边界，另需一条「元数据类型漂移样本仍出草稿」的用例钉死元数据契约。
- 「补全只认形状」与「补全 host 必须含点」由 `WebURLTests` 的 mailto 与无点 host 用例钉住。
- 外部事实（UTC、数字 id）是假设不是承诺：上游漂移时先改这两处假设，测试同步。
- 归不进的类型文本原样保留后，`docs/design/ingestion.md` 的映射行已同步（原「归不进的丢弃」与代码不符，已更正）。
