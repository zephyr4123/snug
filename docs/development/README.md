# 开发

## 命令行

开发、发版、运营都用仓库根目录的 `snug`：`snug <分组> <命令> [参数]`。`snug help` 列出分组，`snug <分组>` 列出分组里的命令。在仓库根目录直接用 `./snug`；运行一次 `./snug self link` 后，任何目录都能直接敲 `snug`（只在 `~/.local/bin` 放一个指向本仓库的软链，不安装依赖、不改 shell 配置，`snug self unlink` 即去掉）。

| 命令 | 作用 |
| :--- | :--- |
| `snug dev check` | 门禁：先查红线（AI 标识、本机路径、公网 IP、公钥、大文件）、提交（信息不带 AI 标识、没有密钥）、文档（链接与锚点、三语标题、记忆索引），再查远控适配层的边界（见「远控适配层」）与命令行自身（语法、各分组的帮助、模块变量的写法），最后构建全部产物、运行全部测试（Swift Testing，以及 `cli/tools/` 中的 Python 单测），任一步骤失败即以非零状态退出。CI 跑的也是它，见下文「CI」 |
| `snug dev app` | 生成测试版 `.snug/build/Snug.app`（通用二进制）并签名 |
| `snug dev install` | 生成 App、安装至「应用程序」并打开；正在运行的 Snug 会先正常退出，窗口先行归位 |
| `snug dev remote-check <远控> [小时]` | 远控兼容自检（只读）：核对 Snug 依赖这家远控的几处，回看最近几小时（默认 4）的日志并输出报告；UU远程 写 `uu`，见下文「远控兼容自检」 |
| `snug dev lab <命令>` | 实验台：安卓模拟器当控制端、录被控 Mac 的信号、调远控的 MCP，见 [实验台](../../cli/lab/README.md)；怎么用它闭环验证见 [端到端闭环](end-to-end.md) |
| `snug release dist` | 生成可分发的 `.snug/dist/<版本>/Snug-<版本>.dmg`：Developer ID 签名，App 与 dmg 分别公证并装订票据；再将公证后的 App 打成应用内更新用的 `Snug-<版本>.pack` |
| `snug release ship` | 发布：前置检查 → check → dist → 生成 `update.json` → 创建 GitHub Release 草稿并上传 → 公开 → 上传国内源 → 两处均从下载地址核对 |
| `snug release mirror <版本>` | 将 GitHub 上已公开的版本补传至国内源：安装包从 GitHub 下载，校验一致后上传；有应用内更新文件的版本一并补传 |
| `snug ops media <文件…>` | 将 README 使用的图片与视频上传至国内源并输出地址；视频仅重新封装（不重新编码），并去除录制时间、地点等元数据 |
| `snug ops camo` | README 的图在 GitHub 上显示为空白时：经 GitHub 图片代理（camo）逐张核对内容指纹，坏的清掉 camo 的缓存重取；成因与判法见 `cli/tools/camo.py` 开头 |
| `snug ops stats` | 统计安装包下载量（只读）：先同步国内源的 CDN 访问日志，再将 GitHub Release 与国内源分别计算后相加，扣除自测；口径见下文「国内源」中的「下载量」 |
| `snug self link` / `unlink` | 装上 / 去掉 `snug` 命令 |

**目录**：依赖单向，入口 → 分组 → 共用部件 → `common`，分组之间互不加载。

| 位置 | 内容 |
| :--- | :--- |
| `snug` | 入口：只做分发 |
| `cli/commands/` | 每个分组一个文件（`dev`、`release`、`ops`、`self`），各自定义 `group_main` |
| `cli/lib/` | 分组共用的部件，用 `use` 按需加载：`common`（常量、输出、本机配置、版本号）、`sign`（签名）、`app`（打 App）、`gate`（门禁）、`cos`（国内源） |
| `cli/tools/` | 独立的小程序：上传国内源的 `cos.py`、统计下载量的 `download_stats.py`（含单测）；门禁用的 `package_targets.py`（读 `Package.swift`）、`redlines.py`（红线）、`docs_check.py`（文档），后两个含单测 |
| `cli/lab/` | 实验台及其小工具 |

- 新增分组：在入口的 `GROUP_SUMMARY` 中登记，再写 `cli/commands/<分组>.zsh`；两边对不上时门禁报错
- 模块在函数中加载，顶层变量一律用 `typeset -g`（`readonly` 在函数中定义的是局部变量，函数返回即失效），门禁会查
- 命令参数中的相对路径按敲命令时所在的目录解析

**生成的文件**都在仓库内的 `.snug/`（整体不纳入版本控制）；Swift 的编译缓存仍在 SwiftPM 固定的 `.build/`。

| 位置 | 内容 |
| :--- | :--- |
| `.snug/build/Snug.app` | 测试版；出包时也在这里组装 |
| `.snug/dist/<版本>/` | 可分发的安装包与它出自哪个提交，`ship` 中断后重跑时复用 |
| `.snug/machine.env` | 本机配置（见下） |
| `.snug/venv/` | 上传国内源用的 Python 环境，依赖锁定在 `cli/tools/cos-requirements.txt`，缺失时自动安装 |
| `.snug/lab/`、`.snug/android-sdk/` | 实验台的录制、截图、小工具与安卓 SDK |

**环境要求**：Xcode 26 或更新（代码用了 Swift 6.2 的写法；内置的 PermissionFlow 要 Swift 6.1），不需要开发者账号。CI 在 Xcode 26.0.1 与最新版上各运行一遍，守住这条下限。门禁扫密钥用的 gitleaks 用 `brew install gitleaks` 装上，与 CI 的版本保持一致。

**签名**：钥匙串中有唯一一张「Developer ID Application」证书时自动使用；否则采用 ad-hoc 签名，此时每次重新构建后都需要重新授权辅助功能。

**CI**（`.github/workflows/ci.yml`）：推送任意分支、提交 PR 时，在 GitHub 的 macOS 机器上运行门禁 `snug dev check`，再用 `snug dev app` 打一次 App；最低支持的 Xcode 与最新版各运行一遍。不需要任何密钥，也不需要开发者账号，fork 后在自己仓库的 Actions 页启用即可。

- CI 与本地运行同一条命令，CI 报的错可在本地复现；问题标注在 PR 的对应行，测试数量写在运行摘要里
- main 的分支保护（仓库规则）：禁止强推和删除；PR 要等汇总项「CI 通过」才能合并，矩阵里换 Xcode 版本不用改规则。管理员推送 main 可以绕过（本地已跑过同一套门禁），CI 在推送后照常运行
- 提交检查的范围：CI 给定（PR 为它的全部提交，推送为本次推送的提交）；本地默认查尚未推送的提交，可用环境变量 `SNUG_COMMITS=<范围>` 指定。给外部贡献者署名的 `Co-authored-by` 不受限制，只拦 AI 工具的尾注
- 密钥扫描用 gitleaks，本机与 CI 都运行：CI 固定 8.30.1 并核对校验值，本机用 Homebrew 装的同一版本；升级时同步改 `ci.yml` 里的 `GITLEAKS_VERSION` 与 `GITLEAKS_SHA256`。fork 后还没装的，门禁提示安装并跳过这一步
- 红线检查中形如公网 IP、实际不是 IP 的四段数字（如版本号），登记在 `cli/tools/redlines.py` 的 `NOT_IPS` 并写明是什么；示例地址用文档专用段（`192.0.2.x`、`198.51.100.x`、`203.0.113.x`）
- 问题反馈与功能建议使用表单（`.github/ISSUE_TEMPLATE/`），收集版本、机型、远控、控制端设备、屏幕模式与日志

**发布流程**

1. 修改并提交仓库根目录的 `VERSION`（版本号只记录在这里）
2. 打上带说明的同名标签并推送：`git tag -a v2.0.0 -m "…"`。Release 的说明与 App 内的更新日志都取自标签说明：第一行去掉「Snug <版本>：」后作为标题；正文中的「安装」一节只出现在 Release 上
3. 执行 `snug release ship`

- 已发布的版本不再更改：GitHub 上已公开、而本机的安装包与之不同时，发布会被拒绝，需提升版本号
- `ship` 中断后可直接重新执行，`.snug/dist/<版本>/` 中出自同一提交的安装包会被复用；国内源上已有且内容一致的文件会跳过

**本机配置**存放在不纳入版本控制的 `.snug/machine.env`（模板为 `cli/machine.env.example`），只记录名称，不存放密钥：

| 键 | 含义 |
| :--- | :--- |
| `MAC_SIGNING_IDENTITY` | 签名证书；`-` 表示 ad-hoc |
| `MAC_NOTARY_PROFILE` | `xcrun notarytool store-credentials` 存储的公证档案名 |
| `GH_CONFIG_DIR` / `GITHUB_ACCOUNT` | 发布所用的 GitHub 账号 |
| `COS_BUCKET` / `COS_REGION` | 国内源所在的 COS 桶与地域 |
| `COS_CREDENTIAL` / `COS_SECRETS_LOADER` | 腾讯云密钥的凭据名与按需加载器（提供 `withkey`），上传与拉取访问日志共用；环境中已有 `TENCENTCLOUD_SECRET_ID` / `TENCENTCLOUD_SECRET_KEY` 时可留空 |

## 国内源

安装包与 README 媒体同时发布到腾讯云 COS，经 CDN 分发，地址前缀为 `https://dl.zephyrxiang.com/snug/`。桶为私有，仅允许 CDN 读取。

| 路径 | 内容 | 缓存 |
| :--- | :--- | :--- |
| `v<版本>/Snug-<版本>.dmg`、`.sha256` | 各版本安装包，发布后不再更改 | 一年 |
| `v<版本>/Snug-<版本>.pack`、`update.json` | 应用内更新所用的分块包及其说明（见下文「应用内更新」） | 一年 |
| `latest/Snug.dmg` | 固定的最新版下载地址（README 与官网使用），只向更新的版本切换，下载文件名带版本号 | 5 分钟 |
| `latest/update.json` | App 启动时检查的地址，只向更新的版本切换 | 5 分钟 |
| `media/<名称>.<指纹>.<后缀>` | README 的图片与视频，内容变化时地址随之变化 | 一年 |

- 每个对象记录 sha256：重复上传时内容一致即跳过，不一致即拒绝
- 上传与拉取访问日志使用的 Python 环境位于 `.snug/venv`（不纳入版本控制），依赖版本锁定在 `cli/tools/cos-requirements.txt`，缺失时自动安装
- GitHub 的 README 不播放外链视频：README 中的动态演示使用动图，完整视频以链接形式提供

**下载量**（`snug ops stats`，同步日志位于 `cli/tools/cdn_logs.py`，计算位于 `cli/tools/download_stats.py`，单测随 `snug dev check` 运行）

- GitHub Release：只计 `.dmg`。`update.json`（App 检查更新）、`.sha256` 与 `.pack` 的下载数单独列出，不计入；每个版本扣除一次 `ship` 从下载地址的核对
- 国内源：读取 CDN 访问日志，按「传输字节 ÷ 安装包大小」折算为完整下载次数，同一 IP 同一天最多计一次；`latest/Snug.dmg` 按当时最新的版本折算
- 每次运行先将下载域名的 CDN 访问日志（按小时分文件，国内与海外分开）同步到 `.snug/stats/logs/`，只下载未缓存或大小与 CDN 不一致的文件，需要腾讯云密钥。首次运行补齐 CDN 保留的 30 天，之后每次只下载新增的一两份；缓存长期保留，因此每月至少运行一次即可连续统计。日志含用户 IP，只存放在本机。日志最后一行超过 6 小时时会提示 CDN 日志延迟
- 自测来源：每次运行记录的本机出口（只存 IP 的 sha256，位于 `.snug/stats/self-ips.json`），以及用 curl 拉取版本目录下 `update.json` 或 `.pack` 的来源（仅 `ship` / `mirror` 核对时如此）。用 curl 拉取 `media/` 或安装包的来源不视为自测：Linux 上的 curl、读取 README 的 AI 工具、替用户安装的 AI 助手都会这样请求

## 应用内更新

每个版本只多发布两个文件，GitHub Release 与国内源各一份，内容相同：

- `Snug-<版本>.pack`：将 App 按内容切块（FastCDC，平均 128 KiB），去重后逐块 LZMA 压缩，首尾相接
- `update.json`：版本号、2.1.0 以来各版本的更新日志，以及清单（每块在包中的位置、每个文件由哪几块组成）

App 将本机已安装的 Snug 按同样方式切块，只按字节范围从最新的包中读取本机缺少的块，因此从任何旧版本都能直接升到最新版，无需逐版本的补丁。格式与打包逻辑位于 `SnugCore/Update`，发布工具 `snug-release`（`Sources/SnugRelease`）与 App 共用同一份实现：`dist` 时打包，并照清单拼装、核对签名，通过后才交出；`ship` 时生成 `update.json`。

## 远控兼容自检

远控更新后，先用手机照常连一次（切到 Snug 的屏），再运行 `snug dev remote-check <远控>`，数秒内输出报告。判定：❌ 问题 · ⚠️ 需留意 · ✅ 正常 · ℹ️ 待下次核对；有问题时以非零状态退出。各家核对什么、取证材料在哪，见各自的适配说明（[UU远程](../remotes/uu/README.md#兼容自检)、[CrossDesk](../remotes/crossdesk/README.md#验证)、[连连控](../remotes/asklink/README.md#兼容自检)、[RustDesk](../remotes/rustdesk/README.md#兼容自检)、[ToDesk](../remotes/todesk/README.md#兼容自检)）。

## 代码结构

代码分为三层，加上可替换的远控适配器和单独维护的功能模块，依赖单向向下：

| 目标 | 内容 |
| :--- | :--- |
| `SnugCore` | 纯逻辑：远控适配层的端口与连接判定、会话、自检报告 `RemoteCheck`、走 ScreenCaptureKit 的远控共用的推流日志解析 `CaptureLog`、推流表 `CaptureStreams` 与自检条目 `CaptureCheck`、跟读远控日志文件 `LogFollower`（`Remote/`）、屏幕调度（见下）、屏幕适配 `ScreenFit`、可调分辨率 `ScreenResolution`、机型库 `DeviceCatalog`、字号分档 `ZoomSteps`、手势层（各家整理的端口 `TouchNormalizer`、分派 `TouchPipeline`、共用翻译 `TouchTranslator`，`Touch/`）、截图 `Screenshots`、还原记录、配置、日志、启动参数、更新包格式。系统能力抽象为协议，测试中使用假实现 |
| `SnugSystem` | 系统层：`CGVirtualDisplay` 建屏与撤屏、辅助进程切换分辨率档位与开回内建屏、设主屏与摆屏 `DisplayArrangementService`、辅助功能接口移动窗口、按进程发送字号快捷键、手势事件监听 `TouchTap`、ScreenCaptureKit 截图、盯推流日志 `CaptureLogWatcher`、读远控日志文件新追加的行 `LogTail`、按可执行文件名查内核进程表 `ProcessTable`、远控自检的取证工具 `RemoteCheckTools`、读盖子状态、认真显示器、开回内建屏 `Lid`（IOKit，及 CoreDisplay、SkyLight 的未公开接口） |
| `RemoteUU`、`RemoteUUSystem` | UU远程 的适配器：纯逻辑一个目标、调系统一个目标（见「远控适配层」） |
| `RemoteCrossDesk`、`RemoteCrossDeskSystem` | CrossDesk 的适配器：按「共享桌面」电源断言判在场、手势整理（iOS、安卓两种发法）、跟读日志推算各格推的屏（它在没人连着时重新登记屏）、兼容自检与诊断命令 |
| `RemoteAskLink`、`RemoteAskLinkSystem` | 连连控的适配器：浮窗加推流两路判在场、按连上时列出的屏推算这次连接选不到哪几块（它每次连接时认屏）、兼容自检与诊断命令；手势直通 |
| `RemoteRustDesk`、`RemoteRustDeskSystem` | RustDesk 的适配器：看被控端日志的开推、停推判在场、认推流屏，手势整理（按键位置按最近一次移动纠正，长按的右键交给共用的长按松手）、兼容自检与诊断命令 |
| `RemoteToDesk`、`RemoteToDeskSystem` | ToDesk 的适配器：按进程表里每次连接单独起的会话进程判在场、推流日志认推流屏、兼容自检与诊断命令；手势直通 |
| `Dock`、`DockSystem` | 程序坞不移入 Snug 屏幕：纯逻辑算程序坞在底部时拦哪几条底边、在两侧时把哪几块 Snug 屏挪到主屏另一头（`DockPlan`）；系统目标拦底边的 HID 层监听、盯程序坞换边、挪屏，对外只有 `DockKeeper.keep`。核心、系统层不认识它，只由 `AppController` 接线 |
| `Snug` | 应用层：登记远控 `Remotes`、AppController、应用内更新 `Updater`、触摸模式屏上的 App 资源库（`Screens/`）、指示条与截图裁剪、设置（屏幕、触控、通用三页）、添加屏幕与屏幕详情、关于、桌面模式的 App 资源库（`Desktop/`）、欢迎页、菜单栏 |

发布工具 `SnugRelease` 只依赖 `SnugCore`，由 `snug release` 调用。

测试目标与代码目标对应。`SnugCoreTests` 测共用逻辑（含手势翻译的黄金母本），`RemoteUUTests`、`RemoteCrossDeskTests`、`RemoteAskLinkTests`、`RemoteRustDeskTests`、`RemoteToDeskTests` 测各自的信号、手势整理（CrossDesk、RustDesk 用录制回放）和自检。`RemoteContractTests` 用同一组断言核对每家适配器。`DockTests` 测程序坞的拦法与挪屏，排布取自实测。

### 远控适配层

核心不认识任何一家远控。每家远控一个适配器，实现 `SnugCore/Remote/RemoteAdapter` 的端口：身份（日志名、界面名、自家 App、注入事件的进程），每拍交一份中性的观测（在不在场、控制端、推流屏、信号快照）。连接判定、会话、归属、建屏、手势翻译都在核心，各家共用。

```
SnugSystem      → SnugCore
RemoteUU        → SnugCore                         纯逻辑：信号怎么认、怎么算在场（只 import Foundation、SnugCore）
RemoteUUSystem  → RemoteUU, SnugSystem, SnugCore   调系统：实现 RemoteAdapter、诊断命令
Snug            → SnugCore, SnugSystem, 每家的系统目标（RemoteUUSystem、RemoteCrossDeskSystem、RemoteAskLinkSystem、RemoteRustDeskSystem、RemoteToDeskSystem）；只有 Snug/App/Remotes.swift 认识适配器
RemoteContractTests → SnugCore, 每家的纯逻辑目标（RemoteUU、RemoteCrossDesk、RemoteAskLink、RemoteRustDesk、RemoteToDesk）
```

`Snug/App/Remotes.swift` 是唯一登记处：`AppController` 的适配器列表、资源库的排除名单、手势接管的进程、诊断命令都从这里取。`snug dev check` 先查边界：核心、系统层、核心测试的代码行不出现任何一家远控的名字，只有登记处 import 适配器，适配器的纯逻辑只依赖 SnugCore，测试目标与 `Tests/` 目录一一对应，`Sources/Remotes` 下每家都有三个目标、登记和契约驱动（条目见 [接入新的远控](../remotes/README.md#防回潮)）。接一家新的远控见 [接入新的远控](../remotes/README.md)。

`SnugCore` 的目录依赖单向：`Model`（屏的身份 `ScreenID`、设备的类别和数值等纯值类型）← `Config`、`Persistence` ← `Screens`。配置怎么翻成屏的身份和比例只在 `ScreenPlan` 写一处。

屏幕调度在 `SnugCore/Screens`，分四块，依赖单向：

| 类型 | 管什么 |
| :--- | :--- |
| `ScreenPlan` | 纯函数：按配置和远程状态算出这一刻要哪几块屏（`ScreenWish`；设为主屏的那块不在远程也要，即常驻），每块用什么模式（`ScreenBehavior`：触摸或桌面，即有没有面板、翻不翻译手势、铺不铺满、调不调字号）。模式只在这里定：拨过开关按开关，没拨过按型号的类别；下游只认它、不认类别，`DeskState` 把它发布给界面 |
| `ScreenSet` | 屏幕拓扑的唯一来源：加屏、撤屏、换档、换比例、重试、最短在线时间、设为主屏与还原排列、合着盖时把被关掉的内建屏开回来（#88、#92） |
| `Desk`、`TouchDesk`、`DesktopDesk`、`DeskCore` | 一块屏上的事，按模式分两种，都实现协议 `Desk`：`TouchDesk` 铺满、换档、字号、换窗口（还原记录 `placed/<屏 id>.json`），`DesktopDesk` 只挪过来居中，可以好几个（挪过来的窗口一个一份）。两种共用的身份、状态（`DeskState`，`mode` 带各自的那部分）、排号（`DeskCore.Ticket`）、提示、按账放回在 `DeskCore`，各模式组合它、不继承。跨屏转交经 `lend` 交出 `Handover` |
| `DeskSet` | 管所有 `Desk`：在同一条 `SerialLane` 上排队，处理跨屏的事（窗口从一块屏转到另一块、退出 App 时各屏归位、撤屏前清场、在手机上退出某块屏、换模式时先放回窗口再换一种 `Desk`）；只属于一种模式的动作才认具体是哪种；留下的账交给 `LeftBehindLedger`，盯退出和关窗交给 `RequestWatcher` |

`AppController` 每拍把各家远控的观测交给会话层（`RemoteSession`），再按会话状态调 `ScreenPlan.wishes` 交给 `DeskSet.setWishes`（结论没变就什么都不做），界面只读 `AppState.desks`（每块屏的状态）。

设计令牌：`design/design-tokens.json` 是界面数值的唯一来源。`Sources/Snug/UI/DesignTokens.swift`（`MacTokens`、`TouchTokens`、`MotionTokens`）由测试生成，不手改；`DesignTokensTests` 校验两边一致。改了令牌后重新生成：

```bash
SNUG_WRITE_TOKENS=1 swift test --filter DesignTokensTests
```

手势翻译分两半：`SnugCore/Touch` 是纯状态机，一次手势只认一块范围 `TouchRegion`（位置与缩放倍数），不依赖哪块屏；`SnugSystem` 中 `TouchTap` 负责监听线程，持有每块屏的范围，按下时按落点选定这次手势用哪一块，`TouchEvents` 负责读入与拼装事件。`AppController` 只决定范围：开着手势时，每块触摸模式的屏各一块范围，正在裁剪截图的那块除外。新增一种手势时，在状态机里加判定与 `TouchCommand`，在 `TouchEvents` 里拼装要补发的事件，再在 `TouchTap` 按命令分派处补上一支。

## 启动参数

参数有误时会打印用法。

| 参数 | 作用 |
| :--- | :--- |
| `--render-<界面> <目录>` | 将界面渲染为 PNG：`settings` / `welcome` / `about` / `legacy` / `menu` / `screens` / `library` / `update`（不启动监控，不改动屏幕）。`screens` 是触摸模式屏上的面板，覆盖手机竖横、平板竖横；`library` 是桌面模式的 App 资源库浮层和小竖条 |
| `--preview-screens` | 正常启动，但不等待连接即创建屏幕列表中开着的屏，无需控制端即可查看屏上的列表（**会真实创建屏幕**；设了主屏的同样会设） |
| `--dump-remote <远控>` | 打印从这家远控读取到的原始信号与当前屏幕；UU远程（`uu`）是界面里的文字、表格与行、认出的控制端 |
| `--check-remote <远控> [小时]` | 远控兼容自检（`snug dev remote-check` 调用）：输出报告，有问题时以非零状态退出；回看默认 4 小时，最多 72 |
| `--probe-screens <规格…>` | 实测用（多屏的 V1～V12，结论见记忆 project-multi-screen）：每份规格建一块实验屏，打印各档模式与 2 倍是否可用，按 Ctrl-C 撤屏并还原排布。规格是逗号分隔的 `键=值`：`modes=宽x高+…`（必填）、`name`、`serial`（默认用 999000001 起的实验身份）、`cap=像素宽x像素高`、`pattern=on\|off`（校准图）、`main=on`（设为主屏，最多一块）。**会真实创建屏幕**，测试时随测随撤，免得指针跑到看不见的屏上 |
| `--set-mode <屏幕编号> <宽> <高>` | 辅助进程模式：将一块 Snug 的屏切换至该档的 2 倍模式后立即退出（供主程序内部调用；高由主程序按型号的比例算好传入） |
| `--restore-mode <屏幕编号> <模式编号> <宽> <高> <像素宽> <像素高> <刷新率> session\|permanent` | 辅助进程模式：将一块屏幕设回该模式后立即退出，只对当前登录生效或连同永久配置（供主程序内部调用：创建、移除 Snug 的屏时被系统改变模式的屏幕） |
| `--turn-on <屏幕编号>` | 辅助进程模式：将合着盖时被 macOS 关掉的内建屏开回来后立即退出，只对当前登录生效（供主程序内部调用） |

## 数据与日志

| 位置 | 内容 |
| :--- | :--- |
| `~/Library/Application Support/Snug/config.json` | 设置，含屏幕列表 `screens`（每块的模式 `behavior` 没选过不写）、主屏 `mainScreen`。兼容 2.5 的 `phoneScreen`、`phone` 取第一块竖屏手机，也支持沿用原先那块已识别为 iPad 的竖屏。旧字段过两个大版本再停写。降级后，2.5 写盘时会丢掉 `screens`、`mainScreen`、`nextSerialBlock`，再升级只保留旧字段记录的那块屏 |
| `~/Library/Application Support/Snug/placed/<屏 id>.json` | 各块屏上窗口的还原记录；桌面模式挪过来的窗口一个一份，`placed/<屏 id>~<pid>-<窗口号>.json`。2.5 的 `phone-screen.json` 启动时挪成 `placed/phone.json` 再按它还原；手机屏已经有账时挪成 `placed/phone-2.5.json`，一样还 |
| `~/Library/Application Support/Snug/zoom.json` | 各 App 记忆的字号级数，手机、平板各一份 |
| `~/Library/Application Support/Snug/left-behind.json` | 在 Snug 之外关闭的窗口待还原的位置与字号（保留两周） |
| `~/Library/Logs/Snug.log` | 日志 |

实现细节见 [工作原理](../architecture/how-it-works.md)。
