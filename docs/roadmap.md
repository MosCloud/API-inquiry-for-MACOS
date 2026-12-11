# API Inquiry Roadmap

Last updated: 2026-11-25

## 中文

### 当前状态

- 最新已发布版本：`v0.4.5`
- 当前主线能力：DeepSeek 余额查询（含赠送余额）、智谱 GLM Coding Plan 用量查询、Codex/ChatGPT 会话额度查询（任一窗口归零时回落显示积分）、OpenCode 用量查询与本地配置入口、WorkBuddy 积分查询（国内版，套餐与赠送分列并各自带刷新/到期时间）、菜单栏面板每种数字各有精度规则（积分取整、金额一位小数、百分比整数）、Console Home 原始 Credits 余额展示、Codex 手动重置额度展示与明细页、多供应商菜单栏展示、余额与配额供应商统一三列对齐、系统时区自适应时间展示、克制的 UI 微交互与可访问性补充、Console 首页一键刷新（含 Codex 手动重置额度）、供应商卡片拖拽排序（顺序持久化、贴边自动滚动）、质量修复与 CI 基线、双语安装窗口与 DMG 打包发布。
- 下一计划版本：`v0.4.6`，聚焦 Console 收尾（刷新间隔可配置）与菜单栏面板密度；再往后 `v0.5.0` 聚焦分发体验（自动更新、安装与卸载流程）。

### v0.3.2：中文本地化与语言切换

目标：提供完整汉化版本，并让应用语言既能跟随系统，也能由用户手动切换。

核心功能：

- 默认根据 macOS 系统语言自动适配。
  - 系统语言为中文：显示中文 UI。
  - 系统语言为非中文：显示英文 UI。
- 增加手动语言切换选项：`Auto / 中文 / English`。
- 默认语言选项为 `Auto`，用户手动选择后持久化保存。
- Console 增加语言设置入口，优先放在 Home 页面或轻量 Settings 区域。
- 菜单栏详情页、Console Home、Console API、按钮、状态、错误提示和设置反馈全部支持中英文。
- Provider 品牌名保持原文，例如 `DeepSeek`、`Zhipu GLM Coding Plan`、`OpenAI/Codex`。

实现范围：

- 引入统一本地化资源或轻量 localization layer。
- 抽离当前硬编码 UI 文案，包括菜单栏、Console、API Key 管理、状态、错误和反馈文案。
- 增加语言偏好模型与持久化存储：
  - `AppLanguage.auto`
  - `AppLanguage.zh`
  - `AppLanguage.en`
- `Auto` 模式根据系统 preferred language 选择中文或英文。
- 语言切换后尽量即时生效，不要求用户重启应用。
- 时间格式继续尊重系统 12 小时/24 小时设置。

测试与验收：

- 单测覆盖语言解析与手动覆盖逻辑。
- 单测覆盖关键状态文案：
  - DeepSeek 余额状态
  - 智谱 plan 用量状态
  - Codex 5h/Week 剩余额度状态
  - `Last updated`
  - `Resets`
  - `Plan Next Resets`
- 手动验证中文系统首次启动显示中文、英文系统首次启动显示英文。
- 手动验证切换 `Auto / 中文 / English` 后，菜单栏详情页和 Console 同步更新。
- 语言切换不影响已保存 API Key、Codex 登录态、Provider 添加状态、Primary Provider 和最后一次快照。

不纳入 `v0.3.2`：

- 不新增更多语言。
- 不做 Provider 名称自定义翻译。
- 不改 provider 查询逻辑。
- 不引入本地历史数据存储。
- 不实现历史趋势图表。

### v0.3.7：UI 体验优化（已发布）

目标：保持 API Inquiry 极简、克制、高效、轻科技的整体风格，在不改变核心功能和 Provider 架构的前提下，提升菜单栏与 Console 的顺滑度、扫读效率和可访问性。

核心方向：

- 为刷新、错误出现、状态变化增加克制的反馈动效。
- 修复 UI 中依赖本地化字符串判断状态的脆弱逻辑。
- 统一 warning、success、critical 等状态色在深色/浅色模式下的表达。
- 补充 provider row、quota row、状态 badge、图标按钮的无障碍语义。
- 轻量优化 Console Home 和 Console API 的操作反馈、状态表达和可访问性细节。
- 在 macOS 14+ 使用真实数值驱动的数字变化过渡和设置反馈增强，并保留 macOS 13 fallback。
- 刷新反馈使用 0.8s 前进式旋转循环，刷新结束后自然停止，并尊重 Reduce Motion。

设计边界：

- UI 必须为内容服务；不服务内容的视觉元素应删除或拒绝。
- 不做 dashboard 化、不做重动效、不引入复杂设计系统。
- 不新增供应商，不修改凭据存储或 provider 查询逻辑。
- `MenuBarContentView` 更大范围拆分继续延后，避免在 UI 收尾版本里放大风险。

### v0.3.9：Codex 手动重置额度（已发布）

目标：在不改变菜单栏主刷新链路的前提下，让 Console Home 更完整展示 OpenAI/Codex 账号当前可用的手动重置资源。

核心方向：

- OpenAI/Codex 卡片展示手动重置卡数量和到期信息。
- 手动重置查询优先使用本机 Codex 登录态，使用独立低频缓存，不进入 5 分钟主刷新。
- 指标旁提供独立刷新按钮，并使用查询中、成功、失败的轻量反馈。
- 修复重复刷新后图标速度异常累积的问题。

设计边界：

- 手动重置信息只在 Console Home 展示，不进入 Menubar 展示。
- 不展示 token、cookie、原始响应或完整唯一 ID。

### v0.3.10：手动重置详情与时区自适应（已发布）

目标：在 v0.3.9 的手动重置摘要基础上，补齐详情查看能力，修复发布前评审中优先级最高的问题，并让应用内时间展示跟随当前系统时区。

核心方向：

- Console Home 的 OpenAI/Codex 手动重置摘要可打开详情页，展示所有可用重置卡。
- 手动重置详情中的发放时间和过期时间按当前系统时区显示。
- 应用内刷新时间、重置时间和额度时间统一使用系统时区与 12/24 小时制偏好。
- Console Home 删除“更新于”指标列，为额度与手动重置详情留出更稳定的空间。
- 修复手动重置刷新中的旧结果回写、凭证变化缓存复用、未配置入口暴露和 Codex quota 毫秒字符串解析问题。

设计边界：

- 手动重置详情仍不展示 token、cookie、原始响应或完整唯一 ID。
- 不改变菜单栏主刷新链路；手动重置信息继续独立缓存、独立刷新。

### v0.3.11：质量修复与发布基线（已发布）

目标：在进入 `v0.4.0` Provider 扩展前，先修复评审中确认的高收益质量问题，降低后续扩展风险。

核心方向：

- 增加 GitHub Actions 基线，自动运行 `swift run APIInquiryCoreTestsRunner` 和 `swift build`。
- 将额度窗口的 `"5h"` / `"Week"` 从逻辑判断键收敛为语义枚举，显示文案继续由本地化层负责。
- 将 Codex 手动重置缓存的凭证变化检测从 `String.hashValue` 改为稳定 fingerprint。
- 当本机 Codex `auth.json` 已存在但格式异常或缺少 access token 时，提供非敏感诊断提示。
- 统一 Console API 页反馈通道，避免同一 Provider 下两条反馈叠显。
- 将 Console SwiftUI 内容尺寸与 AppKit 窗口尺寸收敛到单一 token 来源。
- 修复关键浅色模式描边和分隔线对比度。
- 抽取菜单栏刷新与手动重置刷新共用的刷新反馈状态。

设计边界：

- 不新增 Provider。
- 不做完整 Codex auxiliary-feed 架构。
- 不做 `ProviderSnapshot` 展示 adapter 重写。
- 不完整拆分 `MenuBarContentView`。
- 不引入 Sparkle 自动更新、Homebrew Cask 或低余额通知。

### v0.4.0：架构收敛与新供应商（已发布）

- 新增 OpenCode 供应商，并在 Console 提供本地配置入口。
- 统一供应商快照语义，删掉 `planUsage` 双轨结构，余额与配额共用同一套展示模型。
- 菜单栏面板重构：主区只保留当前窗口，其余窗口收成一行摘要；次要供应商统一三列。
- 清理架构债务：死代码、凭证读取缓存、版本与 User-Agent 来源。

未纳入本版本：供应商排序/隐藏/启停、自定义 endpoint 或 plugin provider —— 留待后续版本。

### v0.4.3：Console 体验（已发布）

目标：让 Console 从「只能看」变成「能操作」——现在想立刻更新数据只能等自动刷新或回菜单栏，想调整供应商顺序则完全做不到。

- **首页刷新按钮**：一次刷新所有已添加的供应商，不用等 5 分钟；Codex 在列时连带刷新手动重置额度，失败互相隔离。(#109)
- **供应商卡片拖拽排序**：首页按自己的顺序排列，顺序持久化；拖动时实时让位、贴边自动滚动；只改展示顺序，不改变菜单栏显示的 primary。三种入口（抓手拖动、右键菜单、可访问性动作）共用一条代码路径。(#110)
- **滚动条不再压住卡片**：列表滚动时滚动条住在窗口右边距里，卡片左右边距保持对称。(#114)

排序是 v0.4.0 明确留到后续的项（当时记的是「供应商排序/隐藏/启停」）；本版本只做排序，隐藏与启停仍不做。

### v0.4.4：面板展示语义（已发布）

目标：让面板上的每种数字都说得清自己是什么——积分的精度、单位与它所在的行，由「这是积分」这个事实决定，而不是由它碰巧属于哪个供应商。

- **面板展示语义**：WorkBuddy 的非英雄区尾列从单位改成下次刷新日期；Codex 任一额度窗口归零后，菜单栏、英雄区、非英雄区一起回落到积分，额度与积分同时归零时保留 `0%`。(#124、#123)
- **积分精度与行结构**：积分在三个表面统一按整数读取（截断），金额保留一位小数，百分比仍是整数；额度归零时保留额度行、在其下方追加一行积分，不再用积分行替换额度行；积分单位统一为 `Credits` / 「积分」。(#126)
- **WorkBuddy 套餐识别修复**：套餐包按 `CapacityType 2` 读取、切片资源（4）丢弃。此前把 4 当成月包，于是每个真实套餐都被当成一次性赠送包——面板永远拿不到刷新日期，套餐积分也被算进赠送列。这个缺陷从 v0.4.1 起影响所有用户，是数据正确性问题，不是显示问题。

本版本原计划还包含刷新间隔与面板密度；两者都是独立的大功能，已移到 v0.4.5，让这个版本的内容与编号相符。

### v0.4.5：WorkBuddy 读取链修复（已发布）

目标：WorkBuddy 桌面端更新之后，积分重新读得出来。这是一个**修复版**，原计划的功能继续顺延。

- **凭据搬家**：桌面端 5.13.0 把登录文件迁到 `~/.workbuddy/auth` 却保留旧文件（迁移标记为 `"result":"copied"`），只读旧路径会拿到一份已吊销的凭据，正常账号被报成无效。迁移后的目录成为首选，旧路径保留给未升级的安装；判定依据是**目录**在不在，不是文件在不在——迁移后两份文件都在，文件存在性区分不出死活。(#132)
- **客户端身份**：计费网关开始校验 `User-Agent`，缺失时对健康凭据回 `403 code 10085`。UA 是唯一硬性新增项，其余客户端头逐个加减都没有影响，因此只加这一个。(#132)

本版本不含新功能。原计划的刷新间隔、面板密度与文案约定都移到 v0.4.6。

### v0.4.6：Console 收尾与面板密度（计划中）

- **自动刷新间隔可配置**：设置页提供固定档位与「关闭」，改动立即生效、重启后保留；需要先定下限与限流影响。(#111)
- **菜单栏面板密度策略**：面板最多显示 5 个供应商（含英雄区），Home 用眼睛开关选择谁进面板；可见的排在 Console 上方、隐藏的自动下沉。(#116)
- **文案命名约定（chore）**：`LocalizedStrings` 的后缀语义目前不统一（`Label` 用了 3 次、含义各不相同），定一条可执行的约定；不改变任何显示字符串。(#127)

面板密度这条还留了两个待确认：英雄区能否被隐藏、跨分区能否拖拽——开工前先拍。另外，折叠不得让积分行脱离额度行，否则它与纯余额行同形（见 #116 边界条件第 10 条）。

### v0.5.0：分发体验优化

- 自动更新机制。
- 更完善的首次安装、升级和卸载体验。

### v1.0.0：稳定主版本

- 多供应商、语言切换、菜单栏体验、打包分发都稳定。
- 文档、release、tag 和分支流程固定。
- API Key 管理、安全策略、失败恢复和测试覆盖达到长期维护标准。

## English

### Current Status

- Latest released version: `v0.4.5`
- Current mainline capabilities: DeepSeek balance checks, Zhipu GLM Coding Plan usage checks, Codex/ChatGPT session quota checks (falling back to credits when either window is drained), OpenCode usage checks with a local config entry, WorkBuddy credit checks (CN region, with plan and granted credits separated and dated), one precision rule per kind of number in the menu bar panel (whole credits, one decimal for money, whole percentages), raw Credits balance display on Console Home, Codex manual reset credit display and details, multi-provider menu bar display, Console management, system-time-zone-aware time display, detail-panel quota health colors, restrained UI microinteractions and accessibility polish, one-tap refresh from Console Home (including the Codex manual-reset credits), drag-to-reorder provider cards with a persisted order and edge auto-scroll, quality fixes with a CI baseline, and a two-language install window with DMG release packaging.
- Next planned version: `v0.4.6`, focused on Console polish (a configurable refresh interval) and menu bar panel density; `v0.5.0` follows with distribution experience (automatic updates, install and uninstall flows).

### v0.3.2: Chinese Localization and Language Switching

Goal: provide a fully localized Chinese UI while allowing the app language to either follow the system language or be manually selected by the user.

Core features:

- Automatically adapt to the macOS system language by default.
  - Chinese system language: show Chinese UI.
  - Non-Chinese system language: show English UI.
- Add a manual language switcher: `Auto / 中文 / English`.
- Keep `Auto` as the default language option and persist manual user choices.
- Add the language setting in Console, preferably on Home or in a lightweight Settings area.
- Localize the menu details panel, Console Home, Console API, buttons, statuses, errors, and settings feedback.
- Keep provider brand names unchanged, such as `DeepSeek`, `Zhipu GLM Coding Plan`, and `OpenAI/Codex`.

Implementation scope:

- Introduce shared localization resources or a lightweight localization layer.
- Extract current hardcoded UI copy, including menu bar, Console, API key management, status, error, and feedback text.
- Add a language preference model and persistent storage:
  - `AppLanguage.auto`
  - `AppLanguage.zh`
  - `AppLanguage.en`
- In `Auto` mode, resolve Chinese or English from the system preferred language.
- Apply language changes immediately where possible, without requiring an app restart.
- Continue respecting the system 12-hour/24-hour time setting.

Testing and acceptance:

- Unit-test language resolution and manual override behavior.
- Unit-test key localized status text:
  - DeepSeek balance status
  - Zhipu plan usage status
  - Codex 5h/Week remaining quota status
  - `Last updated`
  - `Resets`
  - `Plan Next Resets`
- Manually verify Chinese UI on first launch with a Chinese system language and English UI with a non-Chinese system language.
- Manually verify that switching `Auto / 中文 / English` updates both the menu details panel and Console.
- Confirm language switching does not affect saved API keys, Codex login state, added providers, Primary Provider, or the last snapshots.

Out of scope for `v0.3.2`:

- No additional languages.
- No custom translation for provider names.
- No provider query logic changes.
- No local history data storage.
- No historical trend charts.

### v0.3.7: UI Experience Polish (Released)

Goal: keep API Inquiry minimal, restrained, efficient, and lightly technical while improving the menu bar and Console smoothness, scanability, and accessibility without changing core features or provider architecture.

Core directions:

- Add restrained feedback motion for refresh, error appearance, and state changes.
- Remove fragile UI logic that depends on localized string comparison.
- Unify warning, success, and critical state colors for dark and light modes.
- Add accessibility semantics for provider rows, quota rows, status badges, and icon buttons.
- Lightly improve Console Home and Console API operation feedback, state expression, and accessibility details.
- Use real numeric values for macOS 14+ numeric transitions and settings feedback enhancements while preserving the macOS 13 fallback.
- Make refresh feedback a 0.8s forward-only rotation loop that stops when refresh ends and respects Reduce Motion.

Design boundaries:

- UI must serve the content; visual elements that do not serve content should be removed or rejected.
- No dashboard-style Console, heavy motion, or complex design system.
- No new providers, credential storage changes, or provider query changes.
- Larger `MenuBarContentView` splitting stays deferred to avoid expanding release risk.

### v0.3.9: Codex Manual Reset Credits (Released)

Goal: show the current OpenAI/Codex manual reset resources in Console Home without changing the menu bar's main refresh chain.

Core directions:

- Show manual reset-card count and expiration details on the OpenAI/Codex card.
- Prefer local Codex login state for manual reset checks, use a separate low-frequency cache, and keep it out of the 5-minute main refresh.
- Provide an independent refresh button next to the metric with lightweight in-progress, success, and failure feedback.
- Fix refresh icons accumulating rotation speed across repeated refreshes.

Design boundaries:

- Manual reset information appears only in Console Home, not in the menu bar.
- Do not display tokens, cookies, raw responses, or full unique IDs.

### v0.3.10: Manual Reset Details and Time Zone Adaptation (Released)

Goal: extend the v0.3.9 manual reset summary with a detail view, fix the highest-priority release review issues, and make in-app time display follow the current system time zone.

Core directions:

- Open the full manual reset card list from the OpenAI/Codex summary in Console Home.
- Show manual reset granted and expiration times in the current system time zone.
- Make refresh, reset, and quota times consistently follow system time zone and 12-hour/24-hour preferences.
- Remove the last-updated metric column from Console Home so quota and manual reset details have more stable space.
- Fix stale manual reset refresh writes, credential-scoped cache reuse, unconfigured Codex detail entry exposure, and Codex quota millisecond-string reset parsing.

Design boundaries:

- Manual reset details still do not display tokens, cookies, raw responses, or full unique IDs.
- Do not change the menu bar's main refresh chain; manual reset information remains independently cached and refreshed.

### v0.3.11: Quality Fixes and Release Baseline (Released)

Goal: fix the highest-leverage quality issues confirmed by review before entering the `v0.4.0` provider expansion, reducing risk for later extensibility work.

Core directions:

- Add a GitHub Actions baseline that runs `swift run APIInquiryCoreTestsRunner` and `swift build`.
- Move quota-window `"5h"` / `"Week"` logic from display labels to semantic enum values, keeping copy in the localization layer.
- Replace `String.hashValue` credential-change tracking in Codex manual-reset cache with a stable fingerprint.
- Provide a non-sensitive diagnostic warning when local Codex `auth.json` exists but is malformed or missing an access token.
- Unify Console API feedback so one provider cannot show stacked feedback messages.
- Use a single token source for the Console SwiftUI content size and AppKit window size.
- Fix key light-mode stroke and separator contrast issues.
- Extract shared refresh feedback state for menu refresh and manual-reset refresh.

Design boundaries:

- No new providers.
- No full Codex auxiliary-feed architecture.
- No `ProviderSnapshot` display-adapter rewrite.
- No full `MenuBarContentView` split.
- No Sparkle automatic updates, Homebrew Cask, or low-balance notifications.

### v0.4.0: Architecture Consolidation and a New Provider (Released)

- Added the OpenCode provider, including a local configuration entry in the Console.
- Unified the provider snapshot model and removed the parallel `plan usage` shape; balance and quota providers share one presentation model.
- Rebuilt the menu bar panel: the hero area keeps only the current window and folds the rest into a summary line; secondary providers share one three-column grid.
- Cleared architecture debt: dead code, credential read caching, version and User-Agent sources.

Not in this release: provider ordering/hiding/enabling, custom endpoints or plugin providers.

### v0.4.3: Console Experience (Released)

Goal: let the Console act, not only observe. Updating data immediately used to mean waiting for the automatic refresh or going back to the menu bar, and reordering providers was impossible.

- **Refresh control on Home**: refreshes every added provider at once, plus the Codex manual-reset credits when that provider is present, with failures kept isolated. (#109)
- **Drag to reorder provider cards**: Home keeps the order the user gives it, and that order persists. The list reflows live while dragging and auto-scrolls at the edges. Three entry points (the grip, the context menu, accessibility actions) share one code path. It changes presentation only — the provider shown in the menu bar stays independent. (#110)
- **The scroller no longer covers cards**: while the list scrolls, the scroller sits inside the window's right margin and the cards keep symmetric margins. (#114)

Ordering is the item v0.4.0 explicitly deferred ("provider ordering/hiding/enabling"); this release does ordering only — hiding and enabling stay out.

### v0.4.4: Panel Display Semantics (Released)

Goal: every number in the panel should say what it is. A credit's precision, its unit and the row it lives in follow from "this is a credit", not from which provider it happens to belong to.

- **Panel display semantics**: WorkBuddy's secondary row moves from a unit to its next refresh date in the trailing cell; when either Codex window is drained the menu bar, the hero and the secondary row all fall back to credits, and a drained window with no credits left keeps `0%`. (#124, #123)
- **Credit precision and row structure**: credits read as whole units on all three surfaces at once, money keeps one decimal and percentages stay whole; a drained provider keeps its quota rows and gains a credit row below them instead of trading the windows for it; the unit is `Credits` / 「积分」 everywhere. (#126)
- **WorkBuddy plan-package fix**: plan packages are read as `CapacityType 2` and slice rows (4) are dropped. The old code treated 4 as the monthly type, so every real package was filed as a one-off grant — the panel never got a refresh date and the plan's credits counted as granted. That defect affected everyone since v0.4.1 and is a data-correctness bug, not a display one.

The refresh interval and panel density this version originally planned are both sizeable features of their own; they moved to v0.4.5 so the version's contents match its number.

### v0.4.5: WorkBuddy Read-Path Fix (Shipped)

Goal: WorkBuddy credits read again after the desktop app updated. This is a **fix release**; the features it was originally scoped for keep their place in the queue.

- **The credential moved**: desktop 5.13.0 relocated the sign-in to `~/.workbuddy/auth` but kept the old file (its migration marker says `"result":"copied"`), so reading only the legacy path returned a revoked credential and a healthy account was reported as invalid. The migrated directory is now the first candidate and the legacy path stays for installs that never upgraded; the test is whether the **directory** exists, not the file — after a migration both files exist, so file presence cannot tell the live one from the dead one. (#132)
- **Client identity**: the billing gateway began checking `User-Agent` and answers `403 code 10085` for a healthy credential that omits it. That header is the only mandatory addition — every other client header was added and removed alone with no effect, so only this one is sent. (#132)

This version ships no new features. The refresh interval, panel density and copy-convention work all moved to v0.4.6.

### v0.4.6: Console Polish and Panel Density (Planned)

- **Configurable refresh interval**: Settings offers fixed steps plus Off; changes take effect immediately and survive a relaunch. The lower bound and rate-limit impact have to be settled first. (#111)
- **Menu bar panel density**: the panel shows at most five providers including the hero; Home gains an eye toggle for who appears there, visible providers sort to the top and hidden ones sink. (#116)
- **Copy naming convention (chore)**: `LocalizedStrings` suffixes are inconsistent (three different meanings behind `Label`), so the guide needs one rule; no displayed string changes. (#127)

The density work still has two open decisions: whether the hero can be hidden, and whether cards can be dragged across the two groups. Collapsing must also keep a credit row with its quota rows — on its own it is indistinguishable from a plain balance row (see #116 boundary item 10).

### v0.5.0: Distribution Experience Polish

- Automatic updates.
- Better first-install, upgrade, and uninstall flows.

### v1.0.0: Stable Major Version

- Multi-provider support, language switching, menu bar experience, and release packaging are stable.
- Documentation, release, tag, and branch workflows are fixed.
- API key management, security policy, failure recovery, and test coverage are ready for long-term maintenance.
