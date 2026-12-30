# 上游分析与移植路线

本文说明为什么这个工程选择“Gecko OHOS 内核 + ArkTS Zen 外壳”的路线，以及它与 Zen Browser 上游代码的关系。

## 1. 目标与上游

- 目标：在 HarmonyOS PC（`2in1`、API 26、arm64）上提供 Zen Browser 的核心浏览体验。
- Zen Browser：<https://github.com/zen-browser/desktop>、<https://zen-browser.app/>。
  - 它是 Firefox 的桌面分支。撰写时 GitHub 最新发布为 `1.28b`（2026-12-22 构建，2026-12-23 发布），release notes 写明基于 Firefox 162.0.2。
  - Zen 自己的代码主要在 `src/zen/`，并通过补丁修改 Firefox 的 `browser.xhtml` 与浏览器 chrome；构建沿用 Firefox / mozilla-central 的桌面构建系统。
  - 官方文档的代码结构说明：<https://docs.zen-browser.app/contribute/desktop/code-structure-and-prefs>。
- HarmonyOS Gecko 内核可复用成果：Fenwing，<https://github.com/qiorz/fenwing>。
  - v1.4.0-dev.24（2026-12-15）提供 `fenwing-engine-1.4.0-dev.24.zip`：Gecko 142.0a1 交叉编译到 `aarch64-linux-ohos`，包含 `libxul.so`、`libgeckoview.so`、`omni.ja` 等。
  - 其架构是单个 OHOS `nsWindow` / EGL surface + 多个 `<browser>` 的 GeckoView 风格嵌入层，通过 NAPI 暴露给 ArkTS，ArkTS 外壳自己实现标签栏、地址栏、下载和设置等。
  - 引擎层面的 OHOS 适配沿用了社区项目 `ohos_gecko-opensource`（MPL-2.0）。

## 2. 直接编译 Zen Desktop 的障碍

1. **基线版本落差**：Zen 当前发布基于 Firefox 162；可复用的 OHOS 移植补丁针对 Gecko 142.0a1（提交 `5836a062726f715fda621338a17b51aff30d0a8c`）。把一千多个文件的 OHOS 补丁 rebase 到 162 是一项独立的、周期很长的内核移植工作。
2. **桌面 chrome 宿主差异**：Zen 界面是 Firefox 桌面窗口中的 XUL chrome，依赖桌面浏览器的窗口、标签管理和首选项基础设施。Fenwing 的 OHOS 嵌入层加载的是 `chrome/geckoview/content/geckoview.xhtml`，用自定义 `TabManager` 驱动网页 `<browser>`，不是 Zen 那种 Firefox 桌面 chrome。
3. **构建与验证成本**：完整 Gecko 交叉编译在 Fenwing 的文档中需要 4–6 小时量级的构建时间和专用工具链，且其成果本身仍是单进程开发预览；在无真机、无签名的当前环境中无法验证这种重编译结果。
4. **安全基线**：Gecko 142 不是 Zen 当前所需的安全基线。直接以 142 为长期浏览器内核不可取；本预览明确以“可运行的移植原型”为目标。

所以本工程没有把 Zen 桌面源文件直接编译进来。相反，它在真实 Gecko 引擎和 Fenwing 已验证的外壳基础上，把 Zen 最有辨识度的交互用 ArkTS 重建，并保留清晰的升级路径。

## 3. 本移植的实现映射

| Zen 能力 | Zen 上游实现 | 本移植 |
|---|---|---|
| 垂直标签栏 | Firefox chrome + `src/zen/tabs` | `ZenSidebar.ets`，ArkTS 原生标签列表 |
| 工作空间 | Zen workspace/session 逻辑 | `WorkspaceModel` + `WorkspaceStore` + `TabModel.workspaceId`，切换工作空间时切换 Gecko browser 会话 |
| 紧凑模式 | 隐藏桌面 chrome，悬停显示 | 隐藏边栏与工具栏，左边缘热区 / Zen 标记唤回边栏；简版实现 |
| 新建标签页 | Firefox newtab / Zen 起始页 | 本地 `file://.../zen-newtab.html`，启动时由 EntryAbility 写入沙箱 |
| 地址栏/工具栏 | Firefox urlbar 与浏览器工具栏 | `ZenToolbar.ets`，复用 Gecko 导航、下载、查找等桥接 |
| 书签/历史/下载/设置 | Firefox / Zen 面板 | 沿用 Fenwing 的 `BrowserDatabase`、`SettingsRepository` 与 views |
| Split View / Glance / Zen Mods / Sync | Zen 前端 + Firefox 基础设施 | 未实现，见 README |

在 ARK 层，`about:newtab` 仍是会话模型里的 URL；只有真正发给 Gecko 时才映射成沙箱内的 `zen-newtab.html`，引擎回报本地 URL 时再映射回 `about:newtab`。因此会话保存和地址栏显示不会暴露易变的沙箱路径。

## 4. 与上游同步的可能路径

短期（保持现有内核）：

1. 在带签名的真机上验证工作空间、会话恢复、紧凑模式、输入法、下载和媒体播放。
2. 补齐 Zen 的核心交互：固定标签/essential tabs、标签分组、Split View、Glance 缩略图、工作空间重命名/删除、浅色主题与主题色。
3. 把 `ZenToolbar` 与上游 token 进一步对齐；为紧凑模式增加悬浮工具栏。
4. 把 Gecko chrome 中可复用的会话状态接入外壳，减少纯 ArkTS 的会话跟踪。

中长期（内核与上游对齐）：

1. 将 `ohos_gecko-opensource` / Fenwing 的 OHOS 补丁迁到 Zen 当前 Firefox 基线；这需要解决 `browser.xhtml` / 桌面 chrome 的 OHOS 窗口适配。
2. 评估两条路线：在内核里加载 Zen 前端，或者继续采用 ArkTS 外壳并补齐 Zen 功能。后者更利于 HarmonyOS 原生输入、窗口和系统集成，但会与 Zen 的 JS/CSS mod 生态分叉。
3. 建立安全更新与 Gecko 升级节奏、多进程隔离、崩溃报告和签名发布链路。

## 5. 参考

- Zen Browser 仓库：<https://github.com/zen-browser/desktop>
- Zen 1.28b 发布页：<https://github.com/zen-browser/desktop/releases/tag/1.28b>
- Zen 文档“Code Structure”：<https://docs.zen-browser.app/contribute/desktop/code-structure-and-prefs>
- Fenwing 仓库与发布：<https://github.com/qiorz/fenwing>、<https://github.com/qiorz/fenwing/releases/tag/v1.4.0-dev.24>
- ohos_gecko-opensource：<https://gitcode.com/OpenHarmonyPCDeveloper/ohos_gecko-opensource>
- Mozilla 品牌/商标政策：<https://www.mozilla.org/foundation/trademarks/policy/>

English version: [UPSTREAM.md](UPSTREAM.md).
