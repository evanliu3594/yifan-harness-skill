# yifan-harness-skill

**当前版本：v0.2.1**（2026-12-09；变更记录见 [CHANGELOG.md](CHANGELOG.md)）

通用项目治理 harness 技能组，核心理念只有一句：**以 `project-conventions` 为核心，「为不同类型项目定下必须遵守的铁律」**。它不接管具体领域执行（编码实现、数据审计、可视化、写作等），只用硬约束、分型目录契约与收口检查清单把项目治理管住，把「应该怎样」写成 agent 必须遵守的规程。本仓库原名 academic-superpowers，现名 yifan-harness-skill。

- **单入口调度**：一个入口技能按指令或项目体检路由到 5 个通用治理子技能；技能本体留在仓库，不进宿主扫描根，杜绝入口与子技能双通道。
- **跨项目八条铁律**：无总纲不开工、唯一事实源、三层文档与注入预算、先判级与先听后问、改动必留痕、变更必同步、配方归档与数据按可再生性处置、诚实汇报。
- **分型专属铁律**：按交付物划分为「0 通用最小底座」与 A–E 五类原型（数据分析 / 仿真实验 / 软件工程 / 文档写作 / 交互应用），各配专属铁律与目录契约，不绑死 R 语言或学术论文。
- **聚焦治理，不越界**：代码开发、数值核验、批量清理、交付命名与领域写作交由外部专业技能承接（如 `hdd`、`data-audit`、`data-retention-marking`、`data-deliver-rule` 等），本组只做项目铁律底座。

## 安装

支持 Windows（PowerShell 5.1+）与 macOS / Linux（系统自带 Bash 3.2+）；宿主需把 `~/.agents/skills` 作为用户级技能根（DeepSeek Harness、Qoder、Antigravity 等）。

**Windows（PowerShell）**：

```powershell
# 在仓库根目录执行
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

**macOS / Linux（Bash）**：

```bash
# 在仓库根目录执行
bash ./scripts/install.sh
```

脚本做三件事：把入口镜像到 `~/.agents/skills/yifan-harness-skill/`；把入口里的 `<GROUP_ROOT>` 换成仓库实际路径（macOS / Linux 自动转为 `/` 路径分隔符）；检查旧入口目录残留。

| Windows 参数（`install.ps1`） | macOS / Linux 参数（`install.sh`） | 作用 |
|---|---|---|
| `-TargetDir <目录>` | `--target-dir <目录>` | 改安装位置，默认 `~/.agents/skills/yifan-harness-skill` |
| `-Uninstall` | `--uninstall` | 卸载入口 |
| `-Check` | `--check` | 只核对入口与仓库是否一致，不写文件；一致返回 0，漂移返回 1，仓库入口缺失返回 2 |

改完仓库入口后跑一次 `install.ps1 -Check`（或 `bash ./scripts/install.sh --check`），确认已装副本没有过期。入口记录的是仓库绝对路径，仓库搬家或改名后需重新执行安装脚本。装好后重开宿主会话，确认技能列表出现 `yifan-harness-skill`。

## 使用

- **有明确治理指令**：直接说明要做什么，入口按路由表落到对应子技能，例如「给这个新项目定铁律和骨架」「接管这个老项目并整理旧 CLAUDE.md」「重构超预算的 AGENTS.md」「写收口交接」「归档旧脚本并盘点哪些旧数据能删」「口径改了，同步全项目文档并清扫旧表述」。
- **无指令直接接管**：入口执行只读三问体检。体系完整则读最新交接续接；有内容无体系或文档失真则走已有仓库考古接入；空仓库则按交付物判型并建最小骨架。
- **兼容触发词**：旧称 `yifan-harness`、`academic-superpowers`、`asp` 仍保留为入口触发词。

## 技能清单

六个技能分两类：一个单入口调度，五个通用项目治理子技能（以 `project-conventions` 为核心）。

| 技能 | 定位 | 一句话职责 |
|---|---|---|
| `yifan-harness-skill` | 入口（单入口调度） | 有指令按路由表加载目标子技能；无指令先只读三问体检（续接 / 考古接入 / 初始化）再路由 |
| `project-conventions` | **核心（跨项目铁律）** | 八条跨项目不变铁律、三层文档分层与注入预算、经验四级晋升（不设 EXPERIENCE.md）、任务分级与需求回放/代理决策/试算隔离、外部专业技能指针 |
| `project-init` | 判型与初始化 | 按交付物判型（0 通用底座 + A–E 五型）并确立各型专属铁律与目录契约、空仓库建最小骨架、已有仓库考古接入与旧 AGENTS/CLAUDE 验证继承、提供通用脚手架模板 |
| `session-handoff` | 会话交接与续接 | 开工建档、收口七段快照、引用不复制、敏感信息脱敏、Git 入库纪律、跨会话续接冲突裁决与旧 HISTORY.md 迁移 |
| `asset-retention` | 资产归档与清理 | 生产配方唯一归档根 `deprecated/`、过时数据按可再生性处置（对接 `data-retention-marking` 双锁核验，可再生经确认删、不可再生留作准原料）、过时文档按取代关系删除、临时件用完即删 |
| `downstream-sync` | 变更后全项目同步 | 四类不一致诊断、五类变更触发、归档边界三问、影响面清单、四类锚点表、同步十步、自带代次/旧表述只读清扫脚本与逻辑对读 |

通用脚手架模板见 [skills/project-init/templates/](skills/project-init/templates/) 与 [skills/session-handoff/templates/](skills/session-handoff/templates/)。

## 项目原型一览

判型只看**最终交付物**，不看语言或工具（完整专属铁律与目录契约见 [archetypes.md](skills/project-init/references/archetypes.md)）：

| 原型 | 典型交付物 | 核心专属铁律要点 |
|---|---|---|
| **0 通用最小底座** | 综合事务、早期探索、个人知识库或暂不匹配 A–E | 不建空壳目录，只留总纲、README 与 handoff；随真实产物生长 |
| **A 数据分析与实证计算** | 统计汇总表、图表、分析报告与洞察 | 原始源只读、单向数据流、跨源映射持久化、整代切换、结果数字不写死 |
| **B 仿真、建模与实验** | 模拟证据、模型训练、消融与基准实验 | 配置与种子冻结、小规模试跑先行、基准复现核验、重型产物留存先拍板 |
| **C 软件包与工程开发** | 可安装复用的库、CLI、SDK 或工程服务 | 测试即放行门、版本与兼容先拍板、自动生成衍生物禁手改、凭据禁入库 |
| **D 文档、研究写作与知识产出** | 技术方案、调研报告、论文、标书、手册或书籍 | 纯文本唯一维护源、关键数字与事实溯源、术语表锁定用词、外源素材留凭证 |
| **E 交互应用与服务产品** | Web 应用、仪表盘、静态站点或在线 API | 版本锁定取代取最新、配置与密钥分离、内置数据变更走对账、冒烟测试与回滚点 |

## 核心架构（一张图）

```text
                    yifan-harness-skill（单入口调度 + 只读体检）
                                         │
        ┌────────────────────────────────┴────────────────────────────────┐
        ▼                                                                 ▼
┌───────────────────────────────────────────┐   ┌───────────────────────────────────────┐
│ project-conventions（核心：跨项目铁律）     │   │ project-init（判型与初始化）           │
│ · 八条不变铁律 · 三层文档与注入预算          │◄─►│ · 0 通用底座 + A–E 五型专属铁律       │
│ · 经验四级晋升 · 分级/回放/代理决策/试算隔离 │   │ · 空仓库最小骨架 / 已有仓库考古接入    │
│ · 变更必同步底线 · 诚实汇报与外部技能指针    │   │ · 旧 AGENTS/CLAUDE 验证继承与通用模板  │
└─────────────────────┬─────────────────────┘   └───────────────────────────────────────┘
                      │ 日常运转三翼
        ┌─────────────┼─────────────────────────────┐
        ▼             ▼                             ▼
┌─────────────────┐ ┌───────────────────────┐ ┌───────────────────────────┐
│ session-handoff │ │ asset-retention       │ │ downstream-sync           │
│ · 开工建档/收口 │ │ · 配方归根 deprecated/ │ │ · 五类变更/归档边界三问   │
│ · 脱敏与入库    │ │ · 可再生双锁核验清理  │ │ · 四类锚点/同步十步       │
│ · 跨会话续接    │ │ · 过时文档/临时件清理 │ │ · 三通道只读清扫脚本      │
└─────────────────┘ └───────────────────────┘ └───────────────────────────┘
                      │ 领域专业执行（按需转交外部技能）
                      ▼
       hdd · data-audit · data-retention-marking · data-deliver-rule · 领域写作/科研技能
```

## 目录结构

```text
yifan-harness-skill/
├── README.md                            # 本文件
├── AGENTS.md                            # 仓库工作纪律（agent 必读）
├── CHANGELOG.md                         # 版本记录
├── LICENSE                              # MIT
├── scripts/
│   ├── install.ps1                      # Windows 入口安装、自检与卸载
│   └── install.sh                       # macOS / Linux 入口安装、自检与卸载
└── skills/                              # 六个技能：1 入口 + 5 通用治理子技能
    ├── yifan-harness-skill/             # 单入口调度（路由表 + 只读三问体检）
    ├── project-conventions/             # 核心：跨项目铁律、文档架构、记忆与决策协议
    ├── project-init/                    # 判型、六类原型专属铁律、初始化与通用模板
    ├── session-handoff/                 # 会话交接规程与交接模板
    ├── asset-retention/                 # 生产配方归档与过时资产清理规程
    └── downstream-sync/                 # 变更后十步同步、模板与只读清扫脚本
```

安装只复制入口。技能本体与通用模板留在 `skills/`，由入口用 Read 按路径读入。

## 维护

入口也可配合外部 `skills-group-router` 做布局核对：

```powershell
$router = '<skills-group-router 仓库>\scripts'
$repo   = '<本仓库根>'

# 分发入口（只镜像，不写路径）
powershell -NoProfile -ExecutionPolicy Bypass -File "$router\sync-entry.ps1" -SrcEntryDir "$repo\skills\yifan-harness-skill"

# 布局断言
powershell -NoProfile -ExecutionPolicy Bypass -File "$router\check-group.ps1" `
  -EntryPath "$env:USERPROFILE\.agents\skills\yifan-harness-skill\SKILL.md" `
  -GroupRoot "$repo\skills" `
  -SupportNames yifan-harness-skill
```

注意 `sync-entry.ps1` 直接镜像源文件，不替换 `<GROUP_ROOT>`。用 router 分发后仍需再跑一次 `scripts/install.ps1`，或手工把该标记换成本仓库路径。

## 来源与致谢

- 流程范式取自 Jesse Vincent 的 [superpowers](https://github.com/obra/superpowers)（MIT）：Iron Law、放行检查清单、反模式对照、渐进披露与 brainstorming 对话回放机制。
- 项目治理约定最初蒸馏自实战数据分析项目实践（三层文档分层、上下文注入预算、经验晋升管线、需求确认与资产可再生清理），经去学术化抽象为面向各类项目的通用治理铁律。
- 变更后全项目同步规程与清扫脚本收编自作者全局技能 `downstream-sync`（已去领域化并与 `asset-retention` 规则对齐）；批量可再生数据核验衔接作者全局技能 `data-retention-marking`。

## 许可

MIT，见 [LICENSE](LICENSE)。
