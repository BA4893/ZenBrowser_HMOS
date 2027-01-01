# Zen Browser for HarmonyOS PC

**社区移植预览 · Gecko 142 内核 · ArkTS 原生界面**

> 非官方项目。与 Zen Browser 团队、Mozilla Foundation 均无隶属、赞助或背书关系。

这个工程把 Zen Browser 的核心浏览体验带到 HarmonyOS PC：左侧垂直标签、工作空间（Workspaces）与紧凑模式，网页由运行在 HSP 中的 **Gecko 142** 引擎渲染，而不是系统 ArkWeb / Chromium 的 `Web` 组件。

本次移植采用 **“复用已有 OHOS Gecko 内核移植 + 在 ArkTS 中重建 Zen 交互层”** 的路线。Zen Desktop 的浏览器外壳（Firefox 桌面 XUL chrome）没有直接编译进来；当前 Zen 上游版本基于 Firefox 162，而可直接复用的 OHOS Gecko 移植是 Gecko 142。直接编译 Zen 前端需要先把整套 OHOS 移植层迁移到 Zen 对应的 Firefox 基线，并补齐桌面 chrome 的 OHOS 窗口适配，这不是本预览能完成的范围。详见 [docs/UPSTREAM.zh-CN.md](docs/UPSTREAM.zh-CN.md)（[English](docs/UPSTREAM.md)）。

- 本次已完成：Gecko 引擎接入、Zen 风格原生外壳、工作空间、垂直标签、紧凑边栏、F11 全屏切换、触屏与触控板原生捏合缩放、触控板平滑滚动、Gecko 表面的多点触控手势路由、原生界面的 HarmonyOS Symbol 图标系统、可实时透出并模糊桌面的透明玻璃界面、Zen 起始页、品牌与工程化文档。
- 未包含：签名后的安装包。0.1.0 已在 HarmonyOS PC 上安装并做过界面确认；0.1.50（英文界面 + F11 全屏 + 原生捏合缩放 + 触控板手势 + 触屏捏合路由 + HarmonyOS Symbol 图标 + 实时透明 `backdropBlur` 磨砂玻璃界面 + 透明沉浸式系统栏 + HarmonyOS Sans 默认无衬线网页字体 + 前后台续航优化 + 无边框窗口（只保留原生标题栏三键）+ 紧凑模式网页左右等宽留白 + 窗口边框处壁纸磨砂 + 移除环境渐变回退 + 有效的焦点态透明容器色 + 原生 window.open/opener 登录弹窗 + 允许弹窗设置 + 独立浮动 OS 登录子窗口 + 控制面板打开时保留 chrome 磨砂 + ArkWeb 登录弹窗对话框）只完成了编译验证，仍需在设备上重新签名安装复验。
- 构建验证：`BUILD SUCCESSFUL`，已产出 HAP 与 HSP，详见 [docs/VERIFICATION.zh-CN.md](docs/VERIFICATION.zh-CN.md)（[English](docs/VERIFICATION.md)）。

## 功能现状

除非特别说明，下面“代码就绪”的能力来自 Fenwing 上游外壳在真机上的记录以及本次改写；本次交付**只完成了编译验证**，改写后的 Zen 界面尚无真机运行记录。

| 能力 | 状态 | 说明 |
|---|---|---|
| Gecko 142 内核渲染 | 已接入 | 来自 Fenwing v1.4.0-dev.24 的 `libxul.so`、`libgeckoview.so`、`omni.ja`，经 XComponent Surface 合成 |
| 网页无衬线字体 | 代码就绪 | 启动前写入的 profile `user.js` 把 Gecko 的通用 sans-serif 单字体和字体列表 pref 设为系统 HarmonyOS Sans：x-western、x-unicode、x-cyrillic 主字体为 `HarmonyOS Sans`，并回退到 `HarmonyOS Sans SC`；zh-CN 使用 `HarmonyOS Sans SC`，zh-TW/zh-HK 使用 `HarmonyOS Sans TC`。衬线、等宽及其他语言专用字体不变 |
| 垂直标签栏 | 代码就绪 | ArkTS 原生实现，标签归属当前工作空间 |
| 工作空间 | 代码就绪 | 创建、切换、独立配色；标签成员持久化到 `session.json`，工作空间目录持久化到 `zen-workspaces.json` |
| 紧凑模式 | 代码就绪（简版） | 隐藏边栏与顶部工具栏；指针移到左边缘或轻触 Zen 标记显示边栏；紧凑模式下网页左右均为 10vp 留白（原为左 0 / 右 10）。不提供 Zen 桌面版那种悬浮地址栏 |
| Zen 起始页 | 代码就绪 | 本地 `zen-newtab.html`，离线可用，提供搜索框和常用入口 |
| Zen 风格工具栏 | 代码就绪 | 后退、前进、刷新/停止、地址栏、前往、收藏、紧凑模式、隐私模式 |
| 界面图标 | 代码就绪 | ArkUI `SymbolGlyph` 使用 HarmonyOS 系统 Symbol 资源（`sys.symbol.*`），覆盖工具栏、侧栏、标签、菜单标记、缩放条和可访问性标签。用可按字重调节的矢量字形替代 Unicode 字符（后退、前进、刷新/停止、搜索、隐私、书签、侧栏、新建、关闭、历史、下载、设置、箭头、勾选） |
| 实时透明玻璃界面与动效 | 代码就绪 | 窗口内容通过 `SET_WINDOW_TRANSPARENT` 透明化，原生窗口装饰与原生标题按钮都已隐藏以实现无边框 chrome；`setWindowLayoutFullScreen(true)` 让页面延伸到透明状态栏/导航栏下方，根 `Stack` 用 `expandSafeArea(SYSTEM, TOP/BOTTOM)` 让背景延伸到边缘，交互子组件仍按安全区布局。`backgroundBlurStyle` 和 `backgroundEffect` 仍为 0。磨砂玻璃现改用 ArkUI `.backdropBlur(radius)` 叠加半透明 RGBA 染色，作用于 8 个可见玻璃表面：侧栏 30、工具栏 24、紧凑把手 20、搜索建议 26、右键菜单 32、查找栏 20、状态胶囊 18、缩放条 22；保留细边框、圆角和阴影。另在空白处加一层整窗透明 30 半径模糊，让网页四周的壁纸留白和 chrome 后方也呈现磨砂；它只在非 F11 全屏时存在，仅在窗口隐藏/最小化/销毁时降为 0；控制面板或其它窗口夺焦时仍保留磨砂。0.1.13 的 ArkGraphics3D Blend 景深层已移除，因为 `Blend` 只对 3D 材质做 alpha 混合，没有上下文菜单的磨砂效果。ArkUI `backdropBlur` 在当前窗口内采样组件后方的视觉内容；透明窗口能否通过合成器采样桌面取决于渲染器，尚未真机验证。内嵌圆角网页、工作区强调色标签、聚焦光圈、淡入滑入浮层和滑入紧凑侧栏构成 HDS 风格动效。0.1.22 已移除烘焙环境渐变回退，避免它盖住实时桌面透明/模糊。0.1.23 用合法的焦点态 `#00000000` / 非焦点态不透明 `#FF1A1A1A` 设置主窗口容器（系统固定非焦点 alpha 为 FF）；焦点窗口才可能透出桌面。组件级 `backdropBlur` 是否采样窗口外桌面仍不能保证；窗口级模糊 API 仅系统应用可用 |
| 无边框窗口（只保留原生标题按钮） | 代码就绪 | `loadContent` 成功后 `setWindowDecorVisible(false)` 只移除原生标题栏/边框，`setWindowTitleButtonVisible(true, true, true)` 保留右侧原生最大化/最小化/关闭按钮。不绘制应用内标题栏、标题文字、拖动条或自绘窗口按钮。`getTitleButtonRect()` 把系统标题按钮矩形发布到 `zenTitleButtonTop`/`zenTitleButtonHeight`，主内容顶部留白据此避开（侧栏仍占满高度，不与工具栏重叠）。F11 时隐藏原生按钮；F11 退出/recover/maximize 辅助函数会恢复。 |
| 续航与生命周期效率 | 代码就绪，未实测 | `onForeground`/`onBackground` 与 `windowEvent` 驱动 `zenAppForeground`、`zenWindowActive` 和新增的 `zenWindowVisible`：9 处模糊仅在窗口隐藏/最小化/销毁（`WINDOW_HIDDEN`/`WINDOW_DESTROYED`）时降为 0，控制面板或其它窗口夺焦时不会剥掉 chrome 磨砂。F11 全屏时不渲染留白模糊层。后台网页动画暂停仍由 `zenAppForeground` 驱动。存储守护从 30s 延长至 120s，后台停止；不再每拍递归统计整个 files 目录（app cache 扫描改为每 8 拍一次）。进入后台时排队当前网页的 `requestAnimationFrame` 回调并暂停运行中的 CSS/Web Animations，回前台恢复；音频、视频和定时器保持运行。`user.js` 把 `gfx.display.max-frame-rate` 限制为 60，并把 `browser.sessionstore.interval` 设为 60s。没有可用的公开完整引擎挂起 API，实际省电幅度仍需真机测量 |
| 启动时恢复标签页 | 代码就绪，未复验 | 本移植默认打开；Fenwing 原发布版因已知重启问题默认关闭，支持 `noresume` 启动参数回退 |
| 书签、历史、下载、设置 | 沿用上游 | 来自 Fenwing 外壳；可在边栏底部或面板中打开 |
| 页内查找、缩放、系统输入法、下载导出、文件选择 | 沿用上游 | 来自 Fenwing 外壳；工具栏精简后查找/输入/缩放保留在窗口底部 |
| 全屏（F11） | 代码就绪 | F11 切换浏览器全屏；网页请求的全屏共用同一状态。全屏时隐藏界面外壳，窗口进入沉浸式全屏，退出时恢复之前的窗口状态 |
| 多点触控手势路由 | 代码就绪 | XComponent 上方的命中测试透明 ArkUI 浮层接收触控板/滚轮轴事件，也观察触摸屏双指捏合；两者都经精简的 `libgecko_napi` 桥进入 Gecko 原生 APZ 路径（带 `libraryname` 的 XComponent 的 JS 事件只响应 C-API）。XComponent 的原生 C-API 多点触控路径也仍保留 |
| 触控板滚动 | 代码就绪 | 由透明轴事件层接收的双指滑动轴值从 vp 换算为 Gecko 滚轮行单位，并做逐帧合并后进入 Gecko 原生 APZ 平滑滚动路径 |
| 捏合缩放（触屏 + 触控板） | 代码就绪 | 触屏捏合从浮层的双指触摸流识别；触控板由 `AxisEvent.axisPinch` 提供同样的比例。两者都以合成双触点批次送入 Gecko APZ 捏合桥，围绕手势中心缩放，不再用 `setFullZoom` 重排整页。`browser.ui.zoom.force-user-scalable` 使禁缩放的网页也可捏合缩放。底部缩放条仍是显式的 50–300% 全页缩放控件 |
| 右键菜单、网页新标签打开 | 沿用上游 | 通过 Gecko chrome 回调与 ArkTS 菜单浮层实现 |
| 网页登录弹窗（`window.open`） | 代码就绪（ArkWeb 对话框） | `geckoview.js` 拦截 `window.open`，返回页面可见的 WindowProxy stub，并发送 `__arkpopup__ {id,url}`。BrowserPage 打开一个独立带装饰的 OS 子窗口，其中 `WebLoginPopupPage` 用 ArkWeb `Web` 组件显示登录页。页面在 document start 注入 `window.opener`/`window.close` 替身并注册 `zenPopupBridge` JS 代理；回调页的 `opener.postMessage(data)` 经 `OHOSChromeBridge.deliverArkPopupMessage` 用 `window.postMessage` 投递回 Gecko opener 标签，弹窗关闭时用 `markArkPopupClosed` 设置 `stub.closed`。设置 → Content → Allow pop-up windows（默认开启）控制 `dom.disable_open_during_load`；`browser.link.open_newwindow=3`/`setIntPref` 及 0.1.24 的 Gecko 弹窗路径保留但被 ArkWeb 覆写绕过 |
| Zen Split View / Glance / Zen Mods / Sync / extension store | 前端 MVP | 0.1.41 侧栏星标打开 Zen features：ArkWeb 右侧 Split View/Glance 预览（左侧 Gecko 仍可交互）、持久化自定义 CSS Zen Mods（当前页面 evalContent 注入并重载重应用）、本地 Sync 快照导出/导入、扩展商店入口（打开 addons.mozilla.org）。WebExtension 安装与 Firefox 账号云同步仍需 Gecko 嵌合能力 |
| Zen Desktop 原始 XUL 界面 | 未使用 | 当前 OHOS 引擎不是 Firefox 桌面 chrome 的窗口宿主 |
| 浅色主题、自定义主题色、Z 字品牌主题 | 未实现 | 当前为深色主题 |
| 界面语言 | 英文 | 浏览器外壳、起始页、面板与诊断页均为英文；应用偏好语言设为英文，使系统资源和系统选择器跟随应用语言 |
| 快捷键（Ctrl+T / Ctrl+L 等） | 未实现 | 目前只实现了 F11 这一个外壳快捷键 |
| 多进程隔离、崩溃上报、DRM | 未实现 | 继承上游嵌入器的限制 |

引擎自身的已知限制（来自 Fenwing 发布说明）：单进程、单 EGL surface；默认关闭 WebGL2 以避开设备 `EGL_BAD_PARAMETER`；默认无崩溃报告；HSP 约 284 MB；JIT 需要带 ACL 的签名 profile，否则自动降级为解释器。Gecko 142 早于 Zen 当前所需的 Firefox 162，安全基线落后，**不建议在完成基线升级和设备验证前把它当作主力浏览器**。

## 架构

```
┌─────────────────────────────────────────────────────────────┐
│ entry HAP（ArkTS / ArkUI，Stage 模型，API 26，arm64-v8a）      │
│                                                             │
│ EntryAbility ── 预置 omni.ja 与 zen-newtab.html             │
│      │                                                      │
│ BrowserPage ── 标签草稿、会话、工作空间、面板、菜单            │
│   ├─ ZenSidebar  垂直标签 / 工作空间切换 / 紧凑模式            │
│   ├─ ZenToolbar  地址栏与导航按钮                             │
│   ├─ GeckoSurface ─ XComponent(SURFACE) + 输入/IME 桥接       │
│   └─ WorkspaceStore（zen-workspaces.json）                   │
│                                                             │
│ entry 还保留上游的 BrowserDatabase、SettingsRepository、       │
│ SessionStore、书签/历史/下载/设置视图                          │
└──────────────────────────┬──────────────────────────────────┘
                           │ NAPI（libgeckoview.so）
┌──────────────────────────▼──────────────────────────────────┐
│ gecko HSP（Gecko 142 / OHOS 移植）                           │
│   libxul.so  libgeckoview.so  libgeckoxcomp.so  NSS/NSPR ... │
│   omni.ja                                                     │
│   单 window + 多 <browser> 的 OHOS GeckoView 嵌入层            │
└─────────────────────────────────────────────────────────────┘
```

关键文件：

- `entry/src/main/ets/pages/BrowserPage.ets`：外壳主页面、工作空间与标签协调、引擎会话映射。
- `entry/src/main/ets/components/ZenSidebar.ets`：垂直标签、工作空间切换、紧凑边栏。
- `entry/src/main/ets/components/ZenToolbar.ets`：Zen 风格地址栏和导航。
- `entry/src/main/ets/model/WorkspaceModels.ets`、`service/WorkspaceStore.ets`：工作空间模型与持久化。
- `entry/src/main/resources/rawfile/zen-newtab.html`：本地开始页。
- `gecko/`：Gecko HSP 的 NAPI 门面、预编译运行库、`omni.ja` 与最小 `libgecko_napi.so` 桥。
- `engine/`：Fenwing 使用的 Gecko OHOS 移植补丁与构建说明（MPL-2.0）。

## 构建

要求：

- HarmonyOS SDK / DevEco Studio，API 26（工程目标/兼容均为 26.0.0）；
- 目标设备类型：`2in1`（HarmonyOS PC）、`tablet`；
- ABI：`arm64-v8a`；
- 一个可写的 `HOME`，供 hvigor / ohpm 写入缓存。

### 命令行

在具备 HarmonyOS 命令行工具的环境中：

```bash
export DEVECO_HOME=/path/to/command-line-tools   # 含 node、hvigor、ohpm、sdk
./scripts/build.sh
```

脚本会先执行 `ohpm install --all`，再执行 `hvigor assembleHsp assembleHap --no-daemon`。如果当前 `HOME` 不能创建点文件（例如 DSHM 工作区所在的用户目录），脚本会自动退到 `DSHM_SANDBOX_HOME` 或工程下的 `.build-home`。在 DSHM PC 上 `DEVECO_HOME` 默认是 `/data/service/hnp/hmos-clt.org/hmos-clt_1.0.0`。

如果 Gecko 运行时尚未铺好（例如从源码压缩包解压后首次构建），脚本会先调用
`scripts/stage-engine.sh`：下载 Fenwing 固定版本的
`fenwing-engine-1.4.0-dev.24.zip`，校验 SHA-256
`42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6`，再把运行库、
本机链接库、头文件与 `omni.ja` 放到 `gecko/`。已有下载时可以用
`ZEN_ENGINE_ZIP=/path/to/fenwing-engine-1.4.0-dev.24.zip`。当前交付的工作区与
unsigned 产物包已经包含铺好的引擎。

如果工作区里有本机 DevEco 的 `signingConfigs` 配置，hvigor 会尝试用它签名，此时
命令行构建需要能读到这些证书材料。分发的源码包不包含签名材料，用于 unsigned 构建；
要生成可安装的签名 HAP/HSP，请使用 DevEco Studio（或具备本机签名配置的环境）。

### DevEco Studio

1. 在 DevEco Studio 中打开工程根目录并同步。
2. 在 **File > Project Structure > Signing Configs** 配置本机签名（本工程不包含任何签名材料）。
3. 构建 `entry` HAP 与 `gecko` HSP。两者需要一起安装。

### 签名与 ACL

分发的源码包和产物包不包含签名材料；没有本地 `signingConfigs` profile 时，命令行只会生成 `*-unsigned.hap` / `*-unsigned.hsp`，不能直接安装。工作区里可能有本机 DevEco 自动签名配置，请勿公开。为了启用 JIT，`module.json5` 声明了：

- `ohos.permission.kernel.ALLOW_WRITABLE_CODE_MEMORY`
- `ohos.permission.kernel.DISABLE_CODE_MEMORY_PROTECTION`

这两条属于 ACL 权限，需要在 AGC 的签名 profile 中获准才会生效；普通自动调试签名仍可安装运行，但 Gecko 会降级到解释器。详见上游 Fenwing 发布说明。

安装参考（使用你自己的签名包）：

```bash
hdc file send entry-default-signed.hap /data/local/tmp/
hdc file send gecko-default-signed.hsp /data/local/tmp/
hdc shell bm install -p /data/local/tmp/entry-default-signed.hap /data/local/tmp/gecko-default-signed.hsp
```

如果遇到会话恢复相关异常，可以用启动参数 `noresume=1` 跳过恢复（调试启动中对应 `--ps noresume 1`）。

## 使用

- 左上角工作空间名称：打开工作空间切换器，切换或新建工作空间。每个工作空间有自己的标签、颜色和起始页入口。
- “＋ 新建标签页”：在当前工作空间创建标签。
- 标签右侧 `✕`：关闭标签；关闭工作空间最后一个标签时会自动补一个新标签。
- 边栏底部：Bookmarks、History、Downloads、Settings、Compact mode、Private。
- 紧凑模式：边栏和顶部工具栏隐藏；将指针移到窗口左边缘，或轻触左上角 Zen 圆形标记，边栏以浮层出现；选择标签后收起，或点击“Exit compact”恢复完整界面。
- 全屏：按 **F11** 切换浏览器全屏。边栏、工具栏、查找栏和面板会隐藏，窗口进入沉浸式全屏；再次按 **F11** 或点击 **Exit fullscreen** 恢复之前的窗口状态。网页自身请求全屏（例如视频）时，F11 也会退出该状态。
- 触控板：双指滑动可上下/左右滚动，增量会归一化后交给 Gecko 的平滑滚动动画；双指张合进行围绕指针的原生捏合缩放。**触摸屏**：双指捏合；浮层观察触摸流并驱动同一条原生 APZ 捏合桥。即使网页声明 `user-scalable=no` 或限制 `touch-action`，仍允许捏合缩放。捏合手势需要指针位于网页区域内。由于带 `libraryname` 的 XComponent 的 JS 指针事件只走 C-API，轴事件来自命中测试透明层；XComponent 的原生 C-API 多点触控路径也仍然存在。底部缩放条仍是显式的 50–300% 全页缩放控件。
- 地址栏：输入网址/关键词回车或点“Go”；`about:newtab` 会显示本地 Zen 起始页，并在地址栏显示为空。

## 上游、来源与许可

- **Zen Browser**：<https://github.com/zen-browser/desktop> / <https://zen-browser.app/>。本移植参考其工作空间、垂直标签、紧凑模式的产品设计和公开主题 token；未直接复制其桌面 XUL 前端。撰写时上游最新发布为 `1.28b`（基于 Firefox 162.0.2，2026-12-23）。
- **Fenwing**：<https://github.com/qiorz/fenwing>。Gecko 142 的 OHOS 移植与浏览器外壳基础，MPL-2.0。本工程使用其 v1.4.0-dev.24 引擎二进制（发布附件 SHA-256 `42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6`）和部分 ArkTS 外壳代码。
- **Gecko / SpiderMonkey / NSS / NSPR**：Mozilla Foundation，MPL-2.0，基线 `5836a062726f715fda621338a17b51aff30d0a8c`（Gecko 142.0a1）。本工程附带 OHOS 移植补丁：`engine/patches/firefox-ohos-gecko-5836a06272.patch`。
- **ohos_gecko-opensource**：<https://gitcode.com/OpenHarmonyPCDeveloper/ohos_gecko-opensource>，Fenwing 的 OHOS 平台适配蓝本，MPL-2.0。
- 应用图标是依据 Zen 公开的三环标记重新栅格化的；Zen 名称与标记归其权利人所有，仅用于标识被移植的项目，不表示官方合作。

本工程新增/修改的源码按 **Mozilla Public License 2.0** 发布，见 [LICENSE](LICENSE)。引擎二进制的对应源码获取方式、第三方组件和商标说明见：

- [NOTICE](NOTICE)
- [docs/SOURCE-OFFER.md](docs/SOURCE-OFFER.md)
- [docs/THIRD-PARTY-NOTICES.md](docs/THIRD-PARTY-NOTICES.md)
- [engine/PROVENANCE.md](engine/PROVENANCE.md)

## 验证与未决项

- 编译验证、产物大小、HAP/HSP 内容检查见 [docs/VERIFICATION.zh-CN.md](docs/VERIFICATION.zh-CN.md)（[English](docs/VERIFICATION.md)）。
- 0.1.46 验证构建使用了去掉签名材料的副本（本机 DevEco 签名材料在构建沙箱内不可读），因此产物是 unsigned；本环境没有可用的 `hdc shell`，电脑控制权限也被拒绝，无法做设备验证。
- **0.1.50 YouTube 稳定性与全屏光标淡出**：录屏中 YouTube 设置打开后约 7.65 秒出现 “Something went wrong”。OHOSDecoderModule 只硬解 H.264/HEVC，YouTube 否则选择软解 VP9/AV1。启动 profile 与运行时 prefs 关闭 media.av1.enabled、media.webm.enabled，协商 H.264/AAC MP4（副作用：其他站的 WebM/VP9/AV1 也失效）。全屏鼠标静止 2.6 秒后 Exit 提示和指针通过透明 PixelMap 与 CursorController.setCustomCursor 一起隐藏；鼠标移动会恢复。 **0.1.49 原生播放器多媒体集成（应用层）**：WidevinePlayerPage 注册 AVSession（zen-widevine-player，video），上报元数据并响应 PLAY/PAUSE/STOP/SEEK；同步 PLAY/PAUSE/BUFFERING/COMPLETED/ERROR、位置、时长和视频尺寸。启用 AudioKit 媒体会话（CONCURRENCY_PAUSE_OTHERS 音频焦点），报告输出设备并在退出时释放。能力面板显示 HDR 格式（含 HDR Vivid）、Gecko/AVCodec 解码探测与 AudioKit 输出。仅作用于外部原生 Widevine 播放器；Gecko 页面媒体与浏览器级下游补丁仍需 Gecko 源码/构建环境。 全屏 Exit 提示 2600ms 后自动隐藏，全屏时移动鼠标重新显示并重置计时（380ms OPACITY 过渡）；退出全屏或页面销毁时清理计时器。 **0.1.47 标签加载指示**：TabChip 新增 loading 字段，SyncTabs 用 `loadingState === LoadingState.LOADING` 填充；ZenSidebar 在加载中的标签标题旁显示 LoadingProgress 旋转指示，并把 loading 纳入 ForEach key，使导航开始/结束时行正确刷新。主页搜索框/地址栏回车及普通标签导航均覆盖。 在内置 `engine/widevine-hmos` 中引入 MIT 许可的 llnode/widevine-hmos 源码，并用 OHOS SDK 的 CMake/Ninja 编译 `libwvs.so`（glibc shim）与 `libwidevine_player.so`（C++17 CENC/fMP4 + Widevine CDM v10 播放内核），预编译库打包进 HAP 的 `entry/libs/arm64-v8a`，并注册 ArkTS 类型依赖。新增 `pages/WidevinePlayerPage`：独立 XComponent 播放页，接受 JSON CENC/fMP4 描述（licenseUrl、psshB64、videoUrl、可选 audioUrl/sidx、尺寸、UA/自定义头），并以原始 challenge/response 字节 POST 到 license URL。Zen features 增加“Open native Widevine player”按钮；加载 DRM 域名时显示提示。该功能**不是 Gecko EME**，不会自动读取 Netflix/Spotify 的 manifest；仍需用户自行提供已修补的 `libwidevinecdm.so`（linux_arm64 4.10.3112.0），本包不包含。 BrowserPage 与 ZenSidebar 的所有 `backdropBlur` 改为
`glassActive() = windowVisible && appForeground && windowActive`，不再只看 windowVisible；深色/浅色主题同样生效。读取 AppStorage 的 zenAppForeground 与 zenWindowActive，窗口隐藏/最小化、应用进入后台或窗口失焦时 blur 降为 0。0.1.42 的 Dark/Light 与 accent 设置保留。 EntryAbility 不再强制英文，改为在启动时用 `i18n.System.getSystemLanguage()` 初始化 `common/I18n.ets`；`zh*` 使用简体中文，其他系统语言回退英文。侧栏/工作区标签、工具栏标签和占位符、设置页标题/控件及 Zen features 面板按钮/标题通过 `uiText(en, zh)` 本地化；新增 `zh_CN` 字符串资源本地化应用名/描述。较长说明和诊断仍为英文；切换系统语言需重启应用。 新增窗口级 `.keyboardShortcut` 绑定 Ctrl+T/Ctrl+L/Ctrl+W/Ctrl+R/Ctrl+Shift+R/Ctrl+F/Ctrl+D/Ctrl+H/Ctrl+J 与 F5，保留 F11；`handleGlobalKeyEvent` 用 `getModifierKeyState` 识别同一组 Ctrl 命令以及 Ctrl+Tab/Ctrl+Shift+Tab fallback。Ctrl+L 需要时打开 compact 侧栏并递增 `addressFocusNonce`，ZenToolbar 随后对新增 id 为 `zen-address-input` 的 TextInput 请求焦点。 Settings → Appearance 增加 Dark/Light 切换与自定义 accent 十六进制颜色（预设+输入，持久化 `browser.appearance.theme` / `browser.appearance.accent`）。Light 模式通过反转侧栏/工具栏包装层与五个数据面板并加浅色底实现，主内容背景变浅；accent 用于当前标签图标、地址栏聚焦边框、主内容边框和选中的 Light 按钮。覆盖浏览器 chrome 与面板；瞬时菜单/弹窗仍沿用旧深色调色板。 侧栏星标打开 Zen features 面板。**Split View / Glance** 在主 Gecko 旁打开右侧 ArkWeb 预览窗格（`ZenPreviewPane.ets`），BrowserPage 跟踪 pane 模式/URL；"Open in tab" 把 URL 提升到 Gecko 标签。**Zen Mods** 是持久化自定义 CSS 编辑器（`SettingsRepository` 键 `browser.zen.modsCss`），通过现有 `evalContent` 桥注入 `zen-user-mods` style，并在当前页重载后再次应用。**Sync** 复用已有导出/导入快照流程（本地备份，不是 Firefox 账号云同步）并显示内联状态。**Extension store** 在当前标签打开 AMO；WebExtension 安装与云同步仍需缺失的 Gecko 嵌合能力。 设置页新增 `Run DRM capability probe` 按钮。它调用 HarmonyOS `drm.getMediaKeySystems()` / `drm.isMediaKeySystemSupported()` 查询 Widevine、WisePlay，并在页面内显示插件名称/UUID 与支持标志；同时在当前 Gecko 页面执行 `navigator.requestMediaKeySystemAccess('com.widevine.alpha', [{initDataTypes:['cenc']}])` 并回报 promise 结果。本版仅诊断（尚未接入 DRM bridge），用于决定设备上 Gecko DRM Kit bridge 是否可行。 **0.1.39 触点路径稳健性**：overlay 多指状态机现在只要任意 TouchEvent 报告当前有 2 个以上触点就会激活，不再要求 event.type === Down。这样可覆盖某些 ArkUI/设备把第二根手指到达报告为 Move 的情况（否则多指路径永不启动）。激活后 Down 发 action 0、Move 发 action 2 批次到同一 Gecko dispatchMultiTouch bridge；0.1.38 的 pointer/touch pref 保留。 **0.1.38 双指缩放 Pointer Events 预置**：在 0.1.37 的真实多指流之外，启动 profile 与运行时显式启用 `dom.w3c_pointer_events.enabled` 与 `dom.w3c_pointer_events.implicit_capture`。目标为 MDN Pinch zoom gestures 页面（`touch-action:none` 下用两枚指针沿边移动，背景切换粉/浅蓝）；同时确保该 OHOS Gecko 构建的 Pointer Events 与触摸隐式捕获可用。0.1.38 不改变引擎源码或 0.1.37 的触点转发。 **0.1.37 触屏多指输入**：透明 ArkUI overlay 现在观察所有触点；两指落下后，把完整多指集合（id、坐标、每指 pressed 状态）通过现有 `GeckoEngine.dispatchMultiTouch` bridge 送入 Gecko；单指输入仍走 XComponent 原生路径。原来 overlay 的合成 pinch 改为这条真实多指路径，网页因此能收到独立的 pointerdown/pointermove/pointerup/pointercancel（Pointer Events，MDN multi-touch interaction）。bridge 维护自己的触点集；若原生路径已经接入该手势则不会重复 start；部分手指抬起后会把剩余触点重新宣告为新的 TouchStart（当前原生多指状态机会为所有 tracked 触点发 TouchEnd）。并在启动期/运行期显式设置 `dom.w3c_touch_events.enabled=1`，因为 OHOS `nsLookAndFeel` 无法自动检测触屏。源文件：`GeckoSurface.ets`、`EntryAbility.ets`。 **0.1.36 macOS-Zen 桌面结构**：桌面布局按 macOS Zen 截图重构：导航行+圆角地址栏与标签列表移入整高侧栏，不再有主区域顶部工具栏；侧栏宽度 280，顶部改为单行；标签列表直接开始，激活标签使用象牙白底，`+ New Tab` 位于列表末尾；底部是仅图标的 HarmonyOS Symbol 停靠栏（书签、历史、下载、设置、查找、键盘/输入、缩放 −/100%/+），当前面板高亮。主内容直接从原生标题栏下方开始，没有顶部工具栏或底部工具条。Compact 和 Private 变成侧栏工具栏图标。保留右侧 HarmonyOS 原生窗口按钮（不伪造 macOS 红绿灯）；参考图中的置顶标签/文件夹功能本移植版尚无。 **0.1.35 Bing English UK**：默认 Bing 搜索现在使用 `https://www.bing.com/search?q=…&mkt=en-GB&setlang=en-GB&cc=gb` 而不是 `cn.bing.com`，结果页因此是英文（UK）并返回英国市场结果，不再显示中文 国内版/国际版 菜单。新标签页搜索表单也向 `www.bing.com/search` 提交同样的 `mkt`/`setlang`/`cc` 隐藏字段。已保存的默认 `Bing` 设置无需迁移即生效。 **0.1.29 根因修复**：`EntryAbility.onTitle` 中继以前只在 `title.length > 0` 或 session 为 `__opentab__` / `__scroll__` 时转发。`__arkpopup__`（以及早先的 `__popup__`/`__popupclose__`）的 title 为空，因此 ArkTS 从未收到弹窗事件，也从未打开 ArkWeb 对话框。过滤条件现已加入 `__arkpopup__`、`__popup__`、`__popupclose__`。**0.1.34 浏览数据清理**：设置 → Privacy 新增 **Browsing data** 区，带 **History**、**Cache**、**Cookies** 三个 Clear 按钮。History 清 ArkTS `BrowserDatabase` 历史记录并用 `Sanitizer.sanitize({history:true},{ignoreTimespan:true})` 清 Gecko 历史，同时刷新历史/建议。Cache 通过新的 chrome bridge `clearData` 清 Gecko 缓存，并用 `WebviewController.removeAllCache(true)` 清 ArkWeb 缓存。Cookies 通过 bridge 清 Gecko cookies，并用 `WebCookieManager.clearAllCookiesSync()` 清 ArkWeb cookies，500ms 后重载当前页。设置区显示 Clearing/已清理状态。bridge 加在 geckoview.js `OHOSChromeBridge.call`（`method === "clearData"`）；补丁 `engine/patches/zen-ohos-clear-data-0.1.34.patch`。 **0.1.33 SoundCloud 回调/钩子修复**：SoundCloud 的 `web-auth-callback-google` 页面先检查 `window.opener.location.origin`，再调用 `window.opener.webOAuthCallback(payload)`，最后 `window.close()`。我们的假 opener 缺少 `location` 和 `webOAuthCallback`，回调没有送达，对话框立即关闭（白屏）。现在假 opener 暴露 `location.origin` 和 `webOAuthCallback`，新增 `webOAuthCallback` bridge 方法。Gecko 的 `deliverArkPopupMessage` 会检测 opener iframe 的 `window.webOAuthCallback` 函数，clone payload 后直接调用（SoundCloud 在此注册了 `handleProviderOAuthCallback`）；使用 `opener.postMessage` 的站点则收到带真实 origin、且 `source` 为 popup stub 的 MessageEvent（回退到 postMessage）。 **0.1.32 Google 兼容 + 更快加载**：0.1.31 后 Facebook、Apple 可用，但 Google 仍是白色 ArkWeb 对话框。ArkWeb 此前只用 `Web.userAgent` 改 UA 字符串，User-Agent Client Hints（`Sec-CH-UA`、platform/mobile/model）仍是默认 ArkWeb 浏览器信息；现在登录 Web 使用 `WebviewController.setCustomUserAgent` 并开启 `setUserAgentClientHintsEnabled(true)`、`setUserAgentMetadata` 填入匹配的 Android Chrome 132 移动元数据（Google Chrome/Chromium/Not_A Brand、Pixel 8、Android 14.0.0、mobile、arm64）。Google 页面不再注入假 opener/window.open shim，让 Google 看到普通网页。为加快加载，不再创建或加载初始 about:blank 窗口：BrowserPage 等 `__arkpopupnav__` 后直接用真实 provider URL 创建对话框（2.5s 回退），消除白屏闪现和二次导航。用户关闭对话框后才到达的 location.assign 也会被忽略。 **0.1.31 导航修复**：SoundCloud 先调用 `window.open("about:blank", "_blank", "width=450px,height=600px")`，再异步生成 provider URL，然后调用 `popup.location.assign(providerUrl)`。ArkWeb WindowProxy stub 没有 `location`，该 assign 抛错，Web 对话框停在 about:blank（白屏）。现在 stub 提供 `location.assign/replace`，把它作为 `__arkpopupnav__`（也加入 EntryAbility 零 title 白名单）发给 BrowserPage；页面用 `@Watch` 调 `WebviewController.loadUrl` 加载 provider URL。Google/Facebook/Apple 都适用。**0.1.30 iframe 钩子修复**：0.1.29 的 Sign in 窗口能出现了，但 SoundCloud 的登录模态框在跨域 iframe `secure.soundcloud.com/web-auth` 里。0.1.28 的 `window.open` 替身只装在顶层 window，iframe 内点击 Google 绕过 ArkWeb stub，走旧的 Gecko 弹窗路径（显示白色 Sign in 窗口）。现在通过 `document-element-inserted` 观察器 + 400ms 的 frame 轮询给每个 frame 安装替身；iframe 的 window.open 会返回 stub，`ohosArkPopups` 也记录 iframe 为 opener，让 `deliverArkPopupMessage` 回传给 iframe。ArkWeb 对话框还设置移动 Android Chrome UA（不含 WebView token）、在启动时预初始化 ArkWeb 引擎，并记录页面加载错误。0.1.30 ArkWeb 登录弹窗对话框只完成了编译/产物检查。window.open 现打开独立带装饰的 OS 子窗口（createSubWindowWithOptions "zen-ark-login"），里面是 WebLoginPopupPage 的 ArkWeb `Web`；页面拿到 Cu.cloneInto 的 WindowProxy stub；javaScriptOnDocumentStart 注入的 opener 替身经 zenPopupBridge 把 postMessage/close 转回 Gecko opener 标签。仍需真机确认 ArkWeb 能在子窗口加载、提供方登录完成、opener.postMessage 被接受（origin/source 语义）、window.close 只关闭该对话框且不会弄坏其它 window.open 网站。0.1.27 Control Panel 模糊修复与 0.1.26 浮动 Gecko 弹窗仍未真机验证。0.1.25 弹窗 prefs 与 0.1.23 窗口容器检查（焦点透明、留白 backdropBlur 采样、非焦点不透明）仍未完成。0.1.20 的紧凑模式左右 10vp 留白复验仍未完成。0.1.19 的原生标题按钮检查（右侧只显示系统按钮、`getTitleButtonRect()` 区域避让、F11 隐藏/恢复）以及窗口边缘缩放和系统任务栏操作仍待验证。0.1.16 的续航测量（同负载 Power & battery 用量、空闲/后台长测：前台/窗口活跃模糊开关、后台 rAF/动画暂停与恢复、存储守护停启、60fps 上限手感）仍未完成。此外仍待验证 HarmonyOS Sans 字体解析、`backdropBlur` 跨窗口玻璃、窗口透明、边到边安全区、透明系统栏、圆角 XComponent 裁剪、动效/减少动效、触屏/触控板浮层输入。
- 工作空间、紧凑模式、Zen 起始页、会话恢复的端到端路径需要在真机上验证，尤其是多标签恢复和设备上的触摸/悬停行为。
- 若要形成可分发的正式版本，应先处理：签名与 ACL、英文界面真机验收、把 Gecko OHOS 移植迁移到更新的安全基线、多进程隔离与崩溃处理、Zen 功能补齐以及真机兼容矩阵。

## 致谢

感谢 Zen Browser 团队和社区带来的产品设计，感谢 Fenwing / ohos_gecko-opensource 在 HarmonyOS 上把 Gecko 跑起来的工作。这个预览站在它们的成果上。

English version: [README.md](README.md).