# 层目录用角色名，不用范围名

第一层目录名回答「这一层在系统里扮演什么角色」，不回答「这块属于产品哪个功能」：`App / Features / Domain / Data / Core` 里的 `Features` 改为 `Presentation`。角色名才和同层的 `Domain`、`Data` 同维度，`Presentation–Domain–Data` 是用了二十年的经典三元组；而 `Feature` 在 Now in Android、isowords 这类项目里意味着自带状态与规则、常含数据访问的纵切，本仓这一层一条规则都不含，属标签过度承诺——占着这个词，以后就没法拿它指真正的纵切。功能与主题的划分都退到第二层。本 ADR 补充 ADR-0001 而非取代它：单 target、靠目录与协议约定、不拆 SPM 的决策不变，被取代的只是 0001 正文里逐字列举的层名。

## Considered Options

- **`UI`**：更短，先例更多（Bitwarden、Signal、Apple 示例、Android 对单模块应用的 `ui` 包建议）。被否：`UI / Domain / Data` 换不来那套对称，且 `UI` 容易被读成「不含 ViewModel」——这一层装着 7 个 ViewModel 和全部文案与格式化代码，这点简短要用「每次有人把 ViewModel 放错地方」来付账。
- **保留 `Features`**：Kickstarter 就是单 target MVVM-C 配 `Features/<Feature>/{Controller,Datasource,Views}`，Flutter 官方也说 feature 是用户中心的、因此由 UI 层定义，所以现名不算事实错误。被否：省下的只是一次 `git mv`（见 Consequences），代价是 `Feature` 长期在两种含义之间反复。
- **`Views` / `Screens` / `Scenes`**：`Views` 会让 ViewModel 无处安放；`Screens` 只有 Bluesky 的 `src/screens` 一个先例，且同样只覆盖 View；`Scenes` 无先例。

## Consequences

- 改名是纯 `git mv`：`Features` 不出现在 `NextStep.xcodeproj/project.pbxproj`，整个 `NextStep/` 是单个 `PBXFileSystemSynchronizedRootGroup`。成本只落在文档与测试目录镜像上。
- 这条规则只约束第一层。第二层的划分维度（屏幕、主题，还是别的）不在本 ADR 内。
- 「这个文件该放哪」不由层名判定，由 `docs/design/architecture.md` 的「文件归属」一节按消费者数量判定；本 ADR 只管这一层叫什么。
- 词条与 _Avoid_ 项见 `GLOSSARY.md` 的 `Presentation（表现层）`。
