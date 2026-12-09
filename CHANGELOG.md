# Changelog

版本变更记录。版本号遵循语义化版本：主版本.次版本.修订号。

## 0.2.1（2026-12-09）

- **收编 `downstream-sync` 为第五个治理子技能**：新增 `skills/downstream-sync/`（`SKILL.md`、`references/sync-templates.md` 及两套只读清扫脚本 `scripts/scan-generations.ps1`、`scripts/scan-stale.ps1`），完整覆盖四类不一致诊断、五类变更触发、归档边界三问、影响面清单、四类锚点表、同步十步、三通道清扫与逻辑对读。
- **去领域化与组内口径对齐**：移除原技能中的特定科研项目专有案例，将其旧代数据处置口径与 `asset-retention` 统一（`deprecated/` 只收生产配方，不收数据）；清扫脚本补齐 UTF-8 读写编码与绝对/相对输出路径兼容，并保留 UTF-8 BOM 以适配 Windows PowerShell 5.1。
- **下游全仓同步**：更新单入口 `yifan-harness-skill/SKILL.md`、`references/routing.md`、`project-conventions/SKILL.md`、`asset-retention/SKILL.md` 与 `README.md`（升级为 1 入口 + 5 治理子技能，将 `downstream-sync` 从外部技能指针表转正为组内子技能）。
- **新增 macOS / Linux 安装脚本**：新增 `scripts/install.sh`（兼容 macOS 默认 Bash 3.2，支持 `--check`、`--target-dir`、`--uninstall`，自动将入口路径转为 POSIX `/` 分隔符），并在 `.gitattributes` 锁定 `*.sh` 为 LF 行尾。

## 0.2.0（2026-12-08）

以 `project-conventions`（「为不同类型项目定下必须遵守的铁律」）为核心，重构为面向各类项目的通用项目治理技能组。

- **架构重组（1 入口 + 4 通用治理子技能）**：移除五个学术研究阶段技能（`research-design`、`code-implementation`、`result-verification`、`data-visualization`、`manuscript-writing`）、`docs/workflow.md` 及 R 专用脚本模板（`step_script_template.R`、`fig_script_template.R`）；重组为入口 `yifan-harness-skill` 与四个通用治理子技能 `project-conventions`、`project-init`、`session-handoff`、`asset-retention`。
- **原型去学术化与通用最小底座**：新建 `project-init` 承接项目判型、分型专属铁律、目录契约与绿地/棕地初始化；原型去学术化改写为 A 数据分析与实证计算、B 仿真与建模实验、C 软件包与工程开发、D 文档与研究写作、E 交互应用与服务，新增「0 通用最小底座」兜底，去掉 R 语言与论文强绑定，并更新语言无关的通用脚手架模板。
- **萃取通用决策治理与外部专业技能分工**：从旧设计流程中萃取任务分级（快改 / 小改 / 项目）、先听后问与回放确认、执行选择归属与代理决策、探索性试算隔离及无上下文接手者审查，并入 `project-conventions/references/decision-protocol.md`。领域专业执行经轻量「外部专业技能指针表」转交 `hdd`、`data-audit`、`data-retention-marking`、`downstream-sync`、`data-deliver-rule` 等外部技能。
- **资产归档与清理独立成技能**：新建 `asset-retention`，确立按可再生性处置过时数据的协议：只归档生产配方至根 `deprecated/`；过时数据经全量原料存在性扫描与原配方复跑双锁核验（对接 `data-retention-marking`）并由用户确认后删除；不可再生数据留作准原料请用户酌情处置；过时文档按取代关系删除；临时件用完即删。
- **会话交接独立成技能**：新建 `session-handoff`（附去学术化 `handoff_template.md`），独立承接开工建档、收口七段快照、引用不复制、敏感信息脱敏、Git 入库与跨会话续接冲突裁决。
- **安装自检与修复**：`scripts/install.ps1` 新增 `-Check` 只读核对入口与仓库是否一致（一致返回 0，漂移返回 1，仓库入口缺失返回 2，识别未安装、未替换占位符、仓库变动与旧入口残留）；同时将安装后校验的局部变量 `$check` 更名为 `$installedText`，修复与 `[switch]$Check` 参数在 PowerShell 大小写不敏感下的变量碰撞。
- **仓库纪律**：新增根 `AGENTS.md`，确立版本号变更纪律（未经用户明确要求不动版本号）。

## 0.1.0（2026-11-18）

yifan-harness-skill 首个版本：学术研究全流程的 harness 技能组。

- **七个技能**：入口 `yifan-harness-skill` 调到底座 `project-conventions` 与五阶段 `research-design` →
  `code-implementation` → `result-verification` → `data-visualization` → `manuscript-writing`。
  入口按指令或项目现状路由，技能本体留在仓库、不进宿主扫描根。
- **文档分层**：`AGENTS.md` 路标（注入预算 ≤9 KB）、各目录 `README.md` 信息表、专门规范文件、
  `handoff/` 交接；每道阶段闸门 G1–G5 写明放行条件与未过的代价。
- **目录契约分原型**：A 数据分析（默认）、B 仿真/方法研究、C 软件包、D 手稿/综述、E 应用/仪表盘；
  空仓库与已有仓库两条初始化路径。
- **归档与删除**：只归档 recipe（产出生产结果的计算脚本与管线配置）；过时的中间数据、结果、报告与
  旧文档直接删除，只在当次 handoff 记一行；临时件用完即删。
- **CSV 术语表**：文章写作开工即建 `term_glossary.csv`，六列写清全称、缩写、具体含义、适用范围、
  禁用写法、定稿日期；全文用词与表一致，禁止概念漂移。模板见
  `skills/manuscript-writing/references/term-glossary-template.csv`。
- **需求确认**：口径歧义先听后问、回放确认；代理决策必须说出口并登记。
- **安装**：`scripts/install.ps1` 自包含安装，把入口镜像到 `~/.agents/skills/yifan-harness-skill/` 并写入
  仓库路径，带 `-Uninstall`；也可用 `skills-group-router` 分发。
- **来源**：流程范式取自 [obra/superpowers](https://github.com/obra/superpowers)（MIT）；研究约定
  蒸馏自实战项目「202508 食品生产的大气 PM2.5 健康负担与不公平性」。许可 MIT。
