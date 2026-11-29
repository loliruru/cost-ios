# Cost iOS 实施计划

日期：2026-11-15（Asia/Singapore）。执行顺序来自[原始计划](../cost-ios-codex-plan.md)，一次只做一个获批 Phase，完成提交后停止。Android 的完成状态不等于 iOS 完成。

## 状态总览

| Phase | 目标 | 状态 |
|---:|---|---|
| 0 | 项目初始化与 Android 审计 | 完成（2026-11-15，随本阶段首次提交交付） |
| 1 | Windows→GitHub→macOS→IPA 构建链路 | 完成（2026-11-15，Actions/IPA 下载复核通过） |
| 2 | 精确数值、GRDB、schema、Migration、Repository | 完成（2026-11-16，36 项 Swift tests / Build / IPA 通过） |
| 3 | 账单/分类/账户/标签/受管视觉/可选账户资金 | 完成（build 4，自动验证与用户真机验收通过） |
| 4 | 快捷模板 | 完成（build 5，72 项 Swift 测试、4 项 UI 测试、Build / IPA 通过） |
| 5 | 周期记账 | 完成（build 6，自动验证通过，2026-11-20 用户确认通过） |
| 6 | 统计与异常 | 完成（build 9，自动验证通过，2026-11-21 用户确认通过） |
| 7 | Fiat FX 与 Crypto 基础 | 完成（build 10，2026-11-22 用户确认通过） |
| 8 | CSV、完整备份与跨平台恢复 | 通过（用户确认，真机 Files 与 Android 应用互导未测试） |
| 9 | 原生 Glass 与 UI 精修 | 完成（0.9.1 / build 13，2026-11-22 用户确认通过） |
| 10 | 全量测试与稳定性 | 完成（1.0.0 / build 14，自动验证通过，按用户要求跳过 24 小时真机观察） |

## 共用交付门禁

实现 → 当前阶段检查/测试 → 检查 diff/敏感文件 → 更新状态/决策 → 仅暂存本阶段并创建清晰提交 → 简短汇报 → **停止并等待用户批准下一阶段**。不把未运行测试、默认跳过的真实服务契约或 Android 历史结果标为 iOS 通过。

Phase 0/1 优先。端到端链路未通过，不开发业务。其后各阶段需 macOS Build + 对应 Swift Testing/XCTest；迁移/事务/快照有数据库测试，UI 有客观语义及状态验证；仅美感/材质/动效观感由用户主观真机验收。

## Phase 0 — 项目初始化与 Android 审计

范围：审阅 Android 文档与关键代码、确认 Phase 20/schema v10，建立独立 Git、忽略规则、AGENTS、六份长期文档与额外审计、XcodeGen 配置、空 App/Container、资源/Info.plist、hosted test 源码及完整目录。

验收清单：

- [x] Android 只读审计和 schema/source hash 基线；差异及待验证边界记录。
- [x] AGENTS 与 PRODUCT_SPEC/ARCHITECTURE/DATA_MODEL/DESIGN_SYSTEM/IMPLEMENTATION_PLAN/DECISIONS 齐全。
- [x] 主 App、Core、Feature、Resources、CostTests 目录及最小源文件齐全。
- [x] .gitignore 覆盖构建产物、数据库/导出、凭据、签名与配对。
- [x] YAML/Plist/资源 JSON、相对链接、忽略规则及审计基线检查通过。
- [x] Git 初始化；本阶段以首次提交 `docs(phase-0): iOS project foundation and Android audit` 交付，实际提交标识以 Git 日志为准。

实际验证（2026-11-15）：`scripts/verify_foundation.py --android-root <Android参考目录>` 全部通过：YAML 安全解析及重复键检查、App/Test target 与 shared schemes、Info.plist/资源 JSON、必需文件/目录、文档本地链接、35 个敏感/生成文件忽略探针及仓库候选文件检查。Android 19 份文档（AGENTS + docs 下 18 份）、33 份关键源码/测试、v10 schema 共 53 个 SHA-256 与源文件一致；HEAD 与 tracked diff 未变，原有未跟踪 CSV 保留且未打开。

本地工具检查只发现 Git/Node；Python 由 Codex bundled runtime 提供，PyYAML 6.0.3 仅安装在忽略的 `.tools/python`。首轮忽略探针发现 Windows stdin 的 CRLF 会被 Git 当作路径字符，检查脚本改用 NUL 分隔后重新验证全部通过；不是绕过忽略规则。暂存审查另发现 Windows 的 `backup/` 模式误忽略 Feature/Backup，改为根目录 `/backup/`，并增加每个计划目录必须有可跟踪内容的检查，保证 clone 后结构完整。schema 快照规范为 LF，原始 Android 文件与规范快照分别保存摘要，避免 checkout 行尾差异。

无 Mac/Xcode/Swift 工具链，因此本阶段不运行 Swift 编译、Swift Testing、XcodeGen 生成、IPA 或真机测试；这些属于 Phase 1。Phase 0 无主观视觉验收项。Git diff/staged diff 的空白检查与最终状态在提交时核对。本阶段完成后停止，**尚未开始 Phase 1**。

## Phase 1 — 端到端构建链路验证

用户已明确批准执行本阶段，并指定公开远端 `https://github.com/loliruru/cost-ios.git`。创建 build.yml；把空入口改为 Text("Cost")；确认公开远端、推送；macos-15 安装 XcodeGen、记录实际 Xcode/SDK/GRDB 版本、解析 SPM、Simulator Build、CostTests hosted Test、unsigned iphoneos Archive、打包并上传 IPA。runner 与可用模拟器须在执行时核验，不能盲猜固定运行时。

验收：Actions 全 green；有效 artifact、`Payload/Cost.app/`、设备架构/Info.plist/可执行文件正确；构建日志不含敏感信息。失败按真实日志修复重跑。SideStore/Sideloadly 最后一环由用户手动完成。完成提交 `ci(phase-1): end-to-end build pipeline verified` 后停止。

实际结果（2026-11-15）：[run 43722646105](https://github.com/loliruru/cost-ios/actions/runs/43722646105) 全部 green；XcodeGen/SPM、Simulator Build、2 项 hosted Swift tests、unsigned device Archive、IPA 打包/校验/上传全部通过。Windows 下载后复核 Payload、Info.plist、arm64/iOS device Mach-O、未签名状态、可执行权限及 SHA-256，与 CI JSON/校验文件一致。IPA 1,283,261 bytes，版本 0.1.0 / build 1。工具链、GRDB revision、失败首轮根因、hash、artifact 链接和限制见 [Phase 1 构建链路](PHASE1_BUILD.md)。

本地静态检查（含 11 段 Bash 语法、35 项忽略探针及 Android 53 文件 hash）和 6 项 IPA 校验器测试通过。保留 xcresult 与过滤后日志；没有用户密钥或 Apple 账户注入。以 `ci(phase-1): end-to-end build pipeline verified` 独立收尾提交。此阶段无主观视觉验收项。2026-11-16 用户报告通过 Sideloadly 签名安装成功，打开居中显示 Cost、无其他元素，与最小验证版一致，手动安装/启动最后一环完成；随后明确批准 Phase 2。

## Phase 2 — 数据层基础

Money/DecimalRate、GRDB 初始化/WAL/显式 Migration、Android v10 语义的 18 实体、seed、Domain 协议和 Repository 基础 CRUD。保留视觉、规则标签、恢复 outbox 和资金表，不按简化清单漏表。iOS migration version 独立于 Room；详见 DATA_MODEL。

验收：0...18 scale、严格输入位数、Int64 极值/溢出、精确 rescale、HALF_EVEN、38/18 与中间精度向量、原始 JSON 数字不经 Double；seed 不覆盖用户设置；CRUD/FK/唯一键/事务回滚/软删除/快照/Migration 测试；Actions Build+Test。记录 ZIP/WebP 与跨 ORM 格式待办，不在此实现业务页面。

实际结果（2026-11-16）：[run 43886521271](https://github.com/loliruru/cost-ios/actions/runs/43886521271) 全 green，验证代码提交为 `05ebe9461e78308485c745009d199ec8f5d9ca55`。36 项 hosted Swift tests（含 264 组独立精度向量）、Simulator Build、unsigned device Archive/IPA 均通过；下载后的 Payload/架构/版本/未签名状态和 SHA-256 与 CI 一致。18 表、62 guard、seed/类型/FK/层边界及 Android 53 文件只读基线检查通过。首次测试编译的 throws 标注问题已修复并重跑。实现、产物、限制见 [Phase 2 数据基础](PHASE2_DATA_FOUNDATION.md)。本阶段无主观视觉验收项，完成后停止，Phase 3 未开始。

## Phase 3 — 核心账单与基础资料

2026-11-17 用户明确批准开始。实现与验证见 [Phase 3 记录](PHASE3_CORE_LEDGER.md)。用户回复「通过。开始执行phase4。」后，Phase 3 真机验收记为通过。

分类两级/排序/停用与受引用删除保护；账户默认/停用；标签规范化复用/确认删除；受管 emoji/图片/背景与引用清理；账单列表/搜索/筛选、快速录入、详情/编辑、删除/撤销、原生主 TabView。先实现本币与完整 identity 快照，联网估值仍待 Phase 7；不可写不完整外币账单。

包含 Android 已有可选账户资金：revision 起点、未设置≠零、可用金额/成本、同币本金转账、关联损益原子保存/编辑/撤销/恢复与冲突/幂等保护。实现图片前先验证 ADR-006 的系统编码/交换方案。

验收：全部 CRUD 主路径、资金计算/事务/守恒/旧账不追扣/受管损益保护、引用感知媒体生命周期、输入/IME/恢复/VoiceOver/Dynamic Type。Actions Build+Test；用户真机布局与风格验收后提交停止。

实际自动验证（2026-11-18）：[run 44124799270](https://github.com/loliruru/cost-ios/actions/runs/44124799270) 全 green，源码 `6f542851f76531bd6c872a0a66d154a01b06b632`。66 项 hosted Swift tests（含 264 精度向量）、2 项原生 UI tests、Simulator Build、unsigned device Archive/IPA 全部通过；Windows 下载后复核版本 0.3.0 / build 3、arm64 iOS device、未签名状态、SHA-256 与 CI 一致，随包含准确 libwebp 许可证。系统 WebP 编码实验失败后，用户明确批准最小 libwebp-Xcode 1.6.0 依赖例外（ADR-011），没有改交换格式或新增其他依赖。详情、产物及验收步骤见 [Phase 3](PHASE3_CORE_LEDGER.md)。本阶段保留待真机视觉验收状态，未标记全部完成；技术交付后停止，不开始 Phase 4。

build 4 修复分类与账户排序标签的可见性。[Intel 验证](https://github.com/loliruru/cost-ios/actions/runs/44328711441)通过 66 项 Swift tests、3 项 UI tests 与 Build/IPA 检查。用户随后确认真机验收通过。

## Phase 4 — 快捷模板

Fiat 模板 CRUD、排序、停用/恢复/确认删除、一键防重和编辑后保存；模板不保存当次估值，引用停用时明确失败。撤销一键记账原子回退 transaction/usage/lastUsed。网络 FX 依赖 Phase 7，当前没有完整估值则保留草稿，不能伪称外币自动保存可用。

验收：并发 request key 防重、usage 只增一次、撤销/失败回滚、稳定四级排序、删除保留历史交易、编辑不回写模板；Build+Test 后独立提交停止。

实际验证（2026-11-19）：[CI run 44340678945](https://github.com/loliruru/cost-ios/actions/runs/44340678945) 的 72 项 Swift 测试、4 项 UI 测试、Simulator Build、设备 Archive 与 IPA 打包通过。Windows 下载复核为未签名 arm64 iOS IPA 0.4.0 / build 5，SHA-256 与 CI 一致。外币模板仅在缺少估值时保留可编辑草稿。实现、证据与试用步骤见 [Phase 4 记录](PHASE4_QUICK_TEMPLATES.md)。

## Phase 5 — 周期记账

规则 CRUD、六种频率、月末、时区、起止、暂停/恢复/补记策略；occurrence/execution/cursor 原子幂等；前台补处理、BGAppRefreshTask 和本地提醒。后台不承诺准点，规则/模板独立。网络历史/latest 分支在 Phase 7 完成前用固定 Provider 验证，生产无估值则明确待处理。

验收：gap/overlap 的 Android 固定向量、跨月/年/闰年、两种补记、取消/重启/并发生成一次、失败重试/跳过、删除保留已有账单；前台补执行与系统任务验证；Build+Test 后提交停止。

用户于 2026-11-19 确认 Phase 4 通过并批准 Phase 5。实现和真机验收步骤见 [Phase 5 记录](PHASE5_RECURRING.md)。

实际验证（2026-11-19）：模拟器 Build、83 项 Swift 测试、5 项 UI 测试、未签名 Archive 和 IPA 校验通过。Windows 下载复核为 0.5.0 / build 6，arm64 iOS，后台刷新标识符和 `fetch` 模式已打包。真机通知、后台实际调度和主观视觉待验收。 [CI run 44541018112](https://github.com/loliruru/cost-ios/actions/runs/44541018112)

2026-11-20 用户确认 Phase 5 通过并批准 Phase 6。

## Phase 6 — 统计与异常

冻结金额 SQL 聚合（防整数溢出）、7/30/90/自定义、自然日补零与均值、分类组成/趋势/收支、环比/同比/partial、混合历史本位币分组。Swift Charts 原生图表与可读摘要；本地有界稳健异常检测、开关/灵敏度与持久反馈。

验收：零消费日、零基准、partial/闰年边界、不同 scale/base、缓存刷新不影响历史；样本不足/过多、排除循环、±20% 正常反馈；有界查询/索引与可访问摘要；Build+Test 后提交停止。

实现与验收步骤见 [Phase 6 记录](PHASE6_STATISTICS.md)。

实际验证（2026-11-21）：模拟器 Build、90 项 Swift 测试、6 项原生 UI 测试、未签名设备 Archive 与 IPA 校验通过。Windows 下载复核为 0.6.0 / build 7，arm64 iOS，SHA-256 与 CI 一致。真机图表、深色模式和大字体布局待用户确认。 [CI run 44777713588](https://github.com/loliruru/cost-ios/actions/runs/44777713588)

0.6.1 / build 8 在基线不足时显示实际截止日期及单笔、单日和分类的样本要求。新增回归测试覆盖 5 个支出日随检测期间滚动进入基线的边界。91 项 Swift 测试、6 项原生 UI 测试、模拟器 Build、设备 Archive 和 IPA 下载校验均通过。 [CI run 44883877509](https://github.com/loliruru/cost-ios/actions/runs/44883877509)

0.6.2 / build 9 完成 V1 金额异常、覆盖管理和今日累计临时检测。频率页面提供完整业务日的描述性统计。105 项 Swift 测试（含 4 项统计 GRDB 仓库用例）、7 项原生 UI 测试、模拟器 Build、设备 Archive 与 IPA 下载复核通过。 [CI run 44903195417](https://github.com/loliruru/cost-ios/actions/runs/44903195417)

2026-11-21 用户确认 Phase 6 通过并批准 Phase 7。

## Phase 7 — 多币种与 Provider

Keychain 设置、Twelve Data Forex v2 `/exchange_rate` dp=11/timezone=UTC、原始 token 精确解析、provider time+5 分钟 freshness、并发去重、typed failure/有界重试、当天 latest/过去 historical/确认 fallback、保存冻结快照。

Crypto 显式启用、独立 `/quote`/price 类型与缓存、实际扣款/单价/市场优先级、历史日期与 stale 确认；本位币/模板/循环仍限 Fiat，无仓位。打通之前阶段的外币模板/周期分支。

验收：精度端到端、TTL 边界、原始数字/429/5xx/取消/无 key/离线、重复请求、历史不可变、Keychain/日志/导出隔离；固定测试优先，真实契约只在安全配置且显式选择时运行；Build+Test 后提交停止。

实现与真机验收步骤见 [Phase 7 记录](PHASE7_CURRENCIES.md)。

实际验证（2026-11-21）完成模拟器构建、113 项 Swift 测试（含 8 项 Phase 7 用例）、8 项原生 UI 测试、未签名设备 Archive 和 IPA 校验。Windows 下载复核为 0.7.0 / build 10，arm64 iOS，SHA-256 与 CI 一致。真实 Twelve Data 联调与真机验收待完成。 [CI run 44917768260](https://github.com/loliruru/cost-ios/actions/runs/44917768260)

2026-11-22 用户确认 Phase 7 通过并批准 Phase 8。

## Phase 8 — 备份与跨平台兼容

Cost CSV 固定编码及 context_json、冲突原子合并；COSTBK01 ZIP/encryption、17 表/七项设置/图片/manifest、有界 staging、预检确认替换、trusted schema 重放、设置 outbox 和崩溃恢复。使用系统 Files 选择器；不实现任意银行 CSV 或另创不兼容 JSON 格式。

先完成 ZIP/WebP/Room-GRDB 元数据与密码 Unicode 的具体实验，依赖约束无法满足时凭证据请求决定，禁止悄改格式或丢图片。验收 Android→iOS 与 iOS→Android fixture 往返、旧版本迁移、密码/损坏/ZIP 穿越/限额/中断/原子性、资金/规则幂等/图片完整和大数据量；不得为了验收修改 Android 生产仓库或真实账本。

格式、实现与验证记录见 [Phase 8 记录](PHASE8_PORTABLE_DATA.md)。

2026-11-22 模拟器 Build、117 项 Swift 测试、9 项原生 UI 测试和未签名设备 Archive 通过。Windows 已复核 0.8.0 / build 11 的 arm64 iOS IPA 和 SHA-256。Java 生成的旧版加密备份通过 iOS 恢复。Android 应用与 iOS 实际互导及设备 Files 操作待验收。 [CI run 44981029939](https://github.com/loliruru/cost-ios/actions/runs/44981029939)

2026-11-22 用户将 Phase 8 标记为通过并批准 Phase 9。真机 Files 操作与 Android 应用双向互导未测试。

2026-11-29 收到点击导出 CSV 和完整备份时闪退的报告。两项导出改用 SwiftUI 系统保存面板，由文件传输声明提供带扩展名的文件名。iOS 26.2 回归用例在系统面板分别保存 CSV 和完整备份，并核对 Cost 的成功提示。

Xcode 26.3 / Swift 6.2.4 通过模拟器构建、Swift 测试、导出 UI 回归和未签名设备 Archive。构建源码为 `4bc65894fbaee07fe0e4a4b73ee80350d8a1a38d`。Windows 下载复核为 1.0.2 / build 17 的未签名 arm64 IPA，最低 iOS 18.0，SHA-256 为 `19f03949a775b736fcccceb84b73ceeb4ddfb390d739c50fbf078022a3f813c2`。真机保存待验收。 [通过的 CI](https://github.com/loliruru/cost-ios/actions/runs/46275908446) [未签名 IPA](https://github.com/loliruru/cost-ios/actions/runs/46275908446/artifacts/15318370771)

2026-11-30 收到真机从 LocalSend 点选 CSV 后文件选择器仍停在原处的报告。CSV 和完整备份改用系统复制模式接收文件，选择器关闭后执行预检。原生 UI 回归从系统「文件」选择合成账单 CSV，检查选择器关闭、预览出现并确认导入新账本。Windows 静态检查通过，Xcode 回归和真机从 LocalSend 导入待验证。

## Phase 9 — Glass 与 UI 精修

支持 iOS 26 SDK 的工具链、原生 glassEffect 与 iOS 18 fallback、Light/Dark、Dynamic Type、SF Symbols、App 图标、触觉、动效、VoiceOver 全路径。材质只用于控制层，先有界假数据样例再接业务。

验收：自动化可访问性/布局/降低透明度与动画测试；用户真机材质/美感/动效 PASS；Build+Test 后提交停止。

2026-11-22 用户批准开始。实现和验收步骤见 [Phase 9 记录](PHASE9_NATIVE_APPEARANCE.md)。

2026-11-22 通过模拟器构建、119 项 Swift 测试、iOS 26.2 的 10 项 UI 测试、iOS 18.6 的 2 项回退用例和未签名设备 Archive。Windows 下载复核了 0.9.0 / build 12 的 arm64 IPA、包内 App 图标和 SHA-256。 [CI run 44995838406](https://github.com/loliruru/cost-ios/actions/runs/44995838406) [未签名 IPA](https://github.com/loliruru/cost-ios/actions/runs/44995838406/artifacts/14744183398)

0.9.1 / build 13 修复本位币切换后恢复到另一币种草稿的问题。121 项 Swift 测试、10 项原生 UI 测试、2 项 iOS 18 回退用例及 Build、Archive 和未签名 IPA 下载校验通过。 [CI run 45003933408](https://github.com/loliruru/cost-ios/actions/runs/45003933408) [修复版 IPA](https://github.com/loliruru/cost-ios/actions/runs/45003933408/artifacts/14748216911)

2026-11-22 用户确认 Phase 9 通过并批准 Phase 10，要求执行的验证任务最多运行 5 分钟。

## Phase 10 — 完整验证与稳定性

### 回归用例

- 补充 18 位小数乘除的 HALF_EVEN、舍入至零和溢出用例。所有 Provider 估值方式分别验证缺失数据时间和缺失抓取时间。
- 在磁盘构造已写入账单和标签、记录了 `v1_schema` 的 iOS v1 数据库。经正式打开和迁移路径补齐 `v1_seed`，两次打开时核对 WAL、完整性、外键、用户自定义账户名称和冻结估值。iOS 当前数据库版本为 v1，Android 交换格式另有 v1–v10 的版本边界。
- 在磁盘账本中以 1,200 条同时间账单验证六页游标、顺序及精确统计。以同一份 1,203 笔合成账本验证导出、删除、恢复，逐行逐列对照 17 张可移植表，逐字节对照图片与七项设置，并覆盖事务失败回滚、设置重放和周期防重。分页与统计、导出、预检、恢复各设 15 秒回归阈值，整条 Swift 用例的时限为 1 分钟。
- 扩展原生 UI 账单增改删和撤销路径，验证已删除筛选的可见性及撤销后的列表更新。修复上一轮日志报告的两处 Swift 未使用返回值警告。

### 验证状态

2026-11-22，Windows 通过 Foundation、数据层检查、6 项 IPA 校验器测试和 Git diff 空白检查。Android 只读审计的 53 份文件摘要、HEAD 和 tracked diff 与基线一致。额外的 Windows SQLite 检查使用正式 schema 和 1,200 条合成行，核对六页排序及 1,480,800 最小单位的汇总，并核对交换 schema 的 17 张表和 v1–v10 列注册表。

Phase 9 基线 CI 耗时约 35 分钟，首轮 Phase 10 工作按 5 分钟上限完成 Windows 检查。用户随后批准执行完整 CI，只跳过 24 小时真机稳定性观察。Phase 10 验证包使用 1.0.0 / build 14。 [Phase 9 基线 CI](https://github.com/loliruru/cost-ios/actions/runs/45003933408)

完整 CI 的首轮在迁移测试中发现一处缺失的 `await`，同时报告了一处多余的 `try`。修复后，源码 `75af65ecaebabd890a5069508695b755564e3889` 使用 Xcode 26.3 / Swift 6.2.4 通过模拟器构建、123 项 Swift 测试、iOS 26.2 的 10 项原生 UI 测试、iOS 18.6 的 2 项回退测试，以及设备 Archive 和 IPA 生成。复跑日志未出现 Swift 或 Clang 编译警告，保留 Xcode 关于 AppIntents 元数据和模拟器目标选择的提示。 [首轮日志](https://github.com/loliruru/cost-ios/actions/runs/45020919080) [通过的 CI](https://github.com/loliruru/cost-ios/actions/runs/45022031308) [构建与测试证据](https://github.com/loliruru/cost-ios/actions/runs/45022031308/artifacts/14755098308)

磁盘 v1 迁移用例耗时 0.068 秒。1,203 笔账单的备份用例耗时 1.893 秒，17 张表的可移植字段、WebP 字节和七项设置全部一致，回滚和周期防重检查通过。Windows 下载并核对了外层 ZIP 与 IPA 的摘要。IPA 为未签名 arm64 iOS 设备包，最低 iOS 18.0，含 AppIcon，共 5,321,977 字节。SHA-256 为 `b0f16d8743fd624d8e714073051beb2dc694988ad5c7d469e40a2c0c0ed6dcae`。 [未签名 IPA](https://github.com/loliruru/cost-ios/actions/runs/45022031308/artifacts/14755367697)

### 1.0.1 本机清空

「设置 → 清空所有数据」经确认后删除全部账单和关联资料，包括默认分类和账户。内置币种恢复初始值。Cost 清除本机图片、临时导出文件、草稿、偏好、行情密钥和定时提醒。保存到「文件」里的备份可用于重新导入。清空后先新增分类和账户即可记账。

账本清空和清理标记在同一个 SQLite 事务提交。清理中断可在应用里继续，重开应用也会重试。回归用例覆盖确认前取消、删除事务回滚、重开后继续清理、分类和账户仍为空，以及用自建分类和账户重新记账。

2026-11-22，构建 15 的源码 `7ba6f42d9614d9b732655198364a1740e5276e96` 通过模拟器构建、124 项 Swift 测试、11 项原生 UI 测试、2 项 iOS 18 回退测试和未签名设备 Archive。iOS 26 首轮 UI 测试遇到两个同名确认节点，按稳定标识选择后复跑通过。Windows 复核了 1.0.1 / build 15 的未签名 arm64 IPA 及其 SHA-256 `acd4fbba9d7ea127406fbc2a0f2b05c5e5054f620b7961ec8bdba352f5c1295e`。 [通过的 CI](https://github.com/loliruru/cost-ios/actions/runs/45030648808) [未签名 IPA](https://github.com/loliruru/cost-ios/actions/runs/45030648808/artifacts/14757909852)

### 账单首页显示标签

2026-11-24，账单列表在备注下方显示带系统标签图标的胶囊。有多个标签时根据可用宽度并排或逐个换行。VoiceOver 在同一个账单项里分别读出备注和标签。

Windows 已通过 Foundation、数据层和 Git 差异检查。备注和标签同时出现的 UI 回归用例已在 iOS 26.2 通过，见下方 1.0.2 验证记录。

### 内置分类图标

2026-11-24，加入 35 枚采用统一线宽的分类矢量图标，含「薯片」。分类、账户和模板共用图标库，可按支出、收入和通用图标浏览。旧图标键继续显示原有 SF Symbols。

Windows 已核对 35 项注册、向量模板资源及浅色和深色效果，并通过基础检查、数据层检查和 Swift 语法解析。35 个图标的应用包加载测试已通过，见下方 1.0.2 验证记录。

### 内置两级分类

2026-11-24，内置 8 个支出一级分类、4 个收入一级分类和 23 个二级分类。新账本在首次初始化时预置，原有「其他支出」兜底项继续可用。已有账本可在分类设置中追加缺项，保留已有分类和历史引用。「零食饮品」使用薯片图标。

空账本、旧账本复用、并发重复添加、失败回滚以及清空后的重新添加用例已通过。Windows 通过 Foundation、数据层、Swift 语法解析，以及使用正式 schema 和合成数据的 SQLite 层级、外键、清空和回滚检查。

### 1.0.2 构建 16

2026-11-24，Xcode 26.3 / Swift 6.2.4 完成模拟器构建、128 项 Swift 测试、iOS 26.2 的 12 项原生 UI 测试和 iOS 18.6 的两项回退测试。两次 CI 使用同一份应用和测试源码 `34f5a7b9020081cfa085c700f3af04fc133beb66`，构建分支只调整工作流和基础检查配置。 [iOS 26 测试](https://github.com/loliruru/cost-ios/actions/runs/45239118827) [iOS 18 测试与打包](https://github.com/loliruru/cost-ios/actions/runs/45251267953)

GitHub 的 arm64 macOS runner 未能分配，改由 Intel macOS 15 runner 执行。首轮 Intel 任务达到 UI 测试时限。延长时限后，iOS 26 全部通过，但 iOS 18 测试进程未等到系统无障碍服务。在干净的 runner 上先启动 iOS 18，两项回退用例通过，再完成设备 Archive 和未签名 IPA。真机视觉验收待完成。

Windows 已复核 IPA 为未签名 arm64 iOS 设备包，版本 1.0.2 / build 16，最低 iOS 18.0，大小 5,420,133 字节。SHA-256 为 `e4c2071f7d63934e4b8f83e3a71902a894b89861b58f72f6d3893b6a079d8c7d`，与 CI 的 JSON 和摘要文件一致。 [未签名 IPA](https://github.com/loliruru/cost-ios/actions/runs/45251267953/artifacts/14857294058)
