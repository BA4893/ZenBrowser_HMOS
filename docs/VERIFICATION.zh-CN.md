# 验证记录

日期：2026-12-26（UTC，Europe/London 会话时区）
目标：Zen Browser for HarmonyOS，版本 `0.1.54`，bundle `com.appfactory.zenbrowser`。

## 结论

- **已验证**：0.1.53（英文界面、F11 全屏、触屏和触控板捏合缩放、触控板滚动、
  多点触控手势路由、HarmonyOS Symbol 界面图标、实时透明玻璃/动效界面以及透明沉浸式系统栏）从未签名副本干净构建成功；
  ArkTS 与 native 桥编译无错误；产物内容
  和版本元数据已检查；编译产物中包含 F11、轴事件层、捏合桥与缩放权限 pref 代码。
  CodeLinter 0 个错误。
- **已有真机记录（上一版本）**：用户提供了 0.1.0 在 HarmonyOS PC 上运行的截图
  （起始页、边栏、工具栏和标签列表可见）。该版本界面为中文。尚未收到 0.1.1 至 0.1.54
  的真机运行记录。
- **0.1.4 的改动**：触控板/滚轮轴事件的处理位置从 XComponent 本身移到透明、
  命中测试透明的 ArkUI 浮层。华为文档说明，带 `libraryname` 的 XComponent 的 JS 通用
  事件回调由 C API 部分负责。该浮层是普通 ArkUI 节点，直接接收 `onAxisEvent`；下方
  XComponent 的 C 层触摸/鼠标路径保持不变。
- **0.1.5 的改动**：触控板捏合不再调用 `setFullZoom`（用户所说的“放大镜视角”的整页
  重排缩放）。`libgecko_napi` 新增出口把合成的双触点批次送入 Gecko 现有的
  `GeckoBridge_DispatchMultiTouchEvent`/APZ 捏合桥；中心跟随指针，批次处理
  BEGIN/UPDATE/END/CANCEL，遇到滚动或失焦取消，并在 500 ms 无事件时收尾。启动 profile
  和运行时 pref 通道显式设置 `apz.allow_zooming=true` 和
  `browser.ui.zoom.force-user-scalable=true`；后者让声明 `user-scalable=no` 或限制
  touch-action 的页面也可捏合缩放。
- **0.1.6 的改动**：用户反馈 0.1.5 触屏捏合仍无法缩放。同一个命中测试透明浮层现在也
  处理裸 `onTouch`：两指按下且跨距变化超过 2% 时，启动与触控板相同的合成双触点 APZ
  捏合序列；移动时更新，抬手/取消/不足两指时收尾，500 ms 空闲计时器兜底。触控板轴
  路径与既有 C-API 多点触控路径保持不变。这样触屏捏合不再依赖 XComponent 的 C 多点
  触控批次转发。
- **0.1.7 的改动**：原生界面里临时的 Unicode 图标全部换成 ArkUI `SymbolGlyph`，使用
  HarmonyOS 系统 Symbol 资源（`sys.symbol.*`）。范围覆盖工具栏导航（左右 chevron、
  刷新/停止）、地址栏搜索/隐私指示、书签、紧凑/隐私按钮、边栏工作空间箭头、新标签
  加号、标签关闭、工作空间勾选、底部面板图标、菜单箭头/勾选、缩放减/加和新工作空间
  按钮。图标统一 Medium 字重和一致的尺寸层级；纯图标按钮有可访问性标签。没有修改
  位图资源、引擎代码、权限或手势逻辑。
- **0.1.8 的改动**：按照 macOS Zen 界面的方向，将扁平的纯灰工具栏改为温暖的环境玻璃
  界面：环境底图位于半透明、背景模糊并带色偏的侧栏/工具栏/菜单表面之后；网页变为
  带细边框的圆角内嵌画布；标签使用工作区强调色和焦点光晕；为界面外壳、紧凑侧栏、
  搜索建议和右键菜单增加短促淡入/滑入过渡。
- **0.1.9 的改动**：0.1.8 的烘焙底图不是实时的。现在声明
  `ohos.permission.SET_WINDOW_TRANSPARENT`，用
  `setWindowBackgroundColor('#00000000')` 让主窗口内容透明、用
  `setWindowContainerColor` 让标题栏半透明；成功时不再绘制烘焙底图。
  侧栏/工具栏/浮层的模糊从 Thin 提升到 Regular，色偏透明度降到约 60%；底图只在
  透明不可用时经 `zenWindowTransparent` 状态作为回退显示。
- **0.1.10 的改动**：按用户要求，ArkTS 源码中所有 `backgroundBlurStyle` 调用都已删除。
  玻璃表面改用显式 ArkUI `backgroundEffect({ radius, saturation, brightness, color })`，
  每个表面单独定义模糊半径、饱和度、亮度和半透明 RGBA 色偏；这些表面上原先叠在
  下面的 `backgroundColor` 色层也已移除。侧栏半径 30、饱和度 1.35、`#73181B24`；
  工具栏半径 24、饱和度 1.35、`#80181B24`；紧凑把手 20、建议 26、右键菜单 32、
  查找栏 20、缩放条 22、状态胶囊 18。0.1.9 的窗口透明化保留。
- **0.1.11 的改动**：主窗口启用边到边沉浸式布局。新增
  `EntryAbility.applyImmersiveWindowLayout`，在内容加载成功后调用
  `setWindowLayoutFullScreen(true)` 和 `setWindowSystemBarProperties`，把状态栏/
  导航栏颜色设为透明，栏内容设为白色。根 `Stack` 和回退底图 `Image` 调用
  `expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`，
  仅让装饰背景延伸到系统栏，交互子组件保持安全区布局。F11 退出时重新应用全屏布局
  和透明系统栏，而不再关闭全屏布局。
- **0.1.12 的改动**：按用户澄清，也移除 `backgroundEffect`。ArkTS 源码与编译 HAP 中
  `backgroundBlurStyle`、`backgroundEffect`、`backdropBlur` 均为 0。8 个玻璃表面只保留
  半透明 RGBA `backgroundColor` 填充（侧栏 `#73181B24`、工具栏 `#80181B24`、把手
  `#80181B24`、建议/查找栏 `#CC1A1D26`、右键菜单 `#E61B1D27`、状态/缩放条
  `#99181B24`）；在没有模糊 API 的情况下，用边框、圆角和阴影在实时透明窗口上表达深度。
  0.1.9 的窗口透明化和 0.1.11 的沉浸系统栏/安全区设置保留。
- **0.1.13 的改动**：按用户给出的 `Blend` / `SceneResources` 文档，新增 `ZenGlassDepth`
  ArkGraphics3D 层，只在窗口透明且不是浏览器全屏时绘制在主界面后方。3 个半透明玻璃片
  （1 个 `UNLIT`、2 个 `METALLIC_ROUGHNESS`）都设置
  `Material.blend = { enabled: true }`，放在透明 `Component3D` 表面上；详见下文专节。
  模糊 API 仍为 0 次出现。
- **0.1.14 的改动**：用户用截图明确，“玻璃 UI”指的是左侧深色右键菜单那种背景被模糊的
  质感。0.1.13 的 ArkGraphics3D Blend 层已移除（Blend 只对 3D 材质做 alpha 混合，
  不会模糊背景）。磨砂玻璃改用 ArkUI `.backdropBlur(radius)` 叠加原有半透明染色，并
  增加整窗模糊层覆盖外留白；`backgroundBlurStyle`、`backgroundEffect` 仍为 0 次出现。
  详见下文专节。
- **0.1.15 的改动**：Gecko 通用 sans-serif 字体改用系统 HarmonyOS Sans。`EntryAbility`
  在启动前写入 profile `user.js` 的 12 条 `user_pref` 同时设置
  `font.name.sans-serif.*` 与 `font.name-list.sans-serif.*`（x-western、x-unicode、
  x-cyrillic、zh-CN、zh-TW、zh-HK）：西文/Unicode/西里尔主字体为 `HarmonyOS Sans`，
  回退 HarmonyOS Sans SC/TC；zh-CN 用 `HarmonyOS Sans SC`，zh-TW/zh-HK 用
  `HarmonyOS Sans TC`。衬线、等宽、ja/ko/th 及其他文字默认不变，无需重编 native
  引擎或新增字体资源。
- **0.1.16 的改动**：前后台续航优化。`zenAppForeground`/`zenWindowActive` 现在
  控制 backdrop blur 开关；移除整窗模糊层（保留 8 个表面模糊，后台/失焦时半径 0）；
  存储守护间隔 30s→120s、后台停止，且不再每拍递归统计整个 filesDir；后台排队当前
  网页的 `requestAnimationFrame` 并暂停运行中的 CSS/Web Animations，回前台恢复
  （音频/视频/定时器不变）；Gecko 启动 pref 新增
  `gfx.display.max-frame-rate=60` 和 `browser.sessionstore.interval=60000`。
  详见下文专节。
- **0.1.17 的改动**：移除原生窗口装饰和容器着色，让应用玻璃背景覆盖整个窗口。新增
  38vp 应用内 `windowBar`，带拖动区域和真正的最小化 / 最大化-还原 / 关闭按钮；窗口栏受
  前台/窗口活跃模糊门控控制，F11 时隐藏。详见下文专节。
- **0.1.18 的改动**：修复 0.1.17 截图中的重复窗口按钮，并移除用户未要求的应用内
  窗口栏/窗口导航、按钮、拖动区和最大化状态。保留无边框：隐藏原生装饰后，用
  `setWindowTitleButtonVisible(false, false, false)` 隐藏原本会下沉到页面的原生三键。
  F11 也保持两者隐藏。详见下文专节。
- **0.1.19 的改动**：按用户澄清，恢复右侧原生三窗口按钮（只要这些；不恢复任何自绘
  窗口导航）。保持无边框且隐藏原生装饰。`getTitleButtonRect()` 把原生按钮边界发布
  给主内容顶部留白避让；F11 隐藏/恢复原生按钮。详见下文专节。
- **0.1.20 的改动**：修复紧凑模式网页留白左 0 / 右 10 的不对称。
  `BrowserPage` 主列左 padding 改为
  `fullscreenUi ? 0 : (compactMode ? 10 : ZEN_SIDEBAR_WIDTH + 8)`，与右侧 10 一致；
  全屏和普通模式（侧栏偏移）不变。详见下文专节。
- **0.1.21 的改动**：按用户要求，在内容后方加整窗透明留白模糊（`.backdropBlur` 半径 30），
  让窗口边框/留白处可见的桌面壁纸也呈现侧栏/菜单同款磨砂。仅非 F11 全屏时存在，
  并受前后台/窗口活跃门控。详见下文专节。
- **0.1.22 的改动**：移除盖住实时透明/磨砂的 `zen_ambient.jpg` 环境渐变回退——
  0.1.20 截图边框颜色与该烘焙图一致。删除 `zenWindowTransparent` 状态、
  `@StorageProp` 与回退 Image；根容器始终透明。可选 `setWindowContainerColor`
  调用不再决定透明状态。详见下文专节。
- **0.1.23 的改动**：诊断实心灰 chrome：`setWindowContainerColor` 的非焦点颜色传了
  全透明，而官方契约固定非焦点 alpha 为 FF。现在使用焦点态 `#00000000` / 非焦点态
  `#FF1A1A1A`（官方示例 active `#00000000`、inactive `#FF000000`），并记录真实
  错误 code/message。详见调查专节；环境渐变回退已移除。
- **0.1.24 的改动**：为网页 `window.open` 登录弹窗实现真实 WindowProxy/opener。
  移除 `geckoview.js` 中返回 null 的 OHOS `window.open` 覆写（SoundCloud 的弹窗被拦
  提示）；`GeckoViewNavigation.createContentWindow` 用带 `openWindowInfo` 的同窗口新
  `<browser>` 标签返回 browsing context，ArkTS 接纳新 engine session 为标签。
  另见专节及 65,454,896 字节的 omni.ja/补丁记录。
- **0.1.25 的改动**：修复 0.1.24 仍卡在 Gecko：GeckoView 默认
  `browser.link.open_newwindow=1`（OPEN_CURRENTWINDOW），window.open 根本走不到新标签
  弹窗分支；现设为 3（OPEN_NEWTAB），写入 profile user.js 并通过新暴露的
  `setIntPref` 在运行时设置。设置页新增“允许弹窗窗口”开关（默认开启），控制
  `dom.disable_open_during_load`。详见专节。
- **0.1.26 的改动**：按用户要求，网页登录弹窗改为真实带装饰的浮动 OS 子窗口。
  BrowserPage 用 `createSubWindowWithOptions` + 新 GeckoPopupPage；后者承载第二个
  GeckoSurface XComponent，Gecko 的进程级原生窗口指针把同一渲染器重绑到该窗口。
  关闭后重挂主 GeckoSurface，让渲染器重新绑回。详见专节。
- **0.1.27 的改动**：修复 HarmonyOS PC 上使用 Control Panel / 窗口失焦时 chrome
  磨砂变成纯透明、界面混乱。模糊门控新增 `zenWindowVisible`（WINDOW_SHOWN/ACTIVE
  及 onForeground 为 true，只在 WINDOW_HIDDEN/DESTROYED/窗口销毁时为 false），
  不再使用 windowActive/appForeground；9 处模糊在窗口失焦但仍可见时保留。
  Control Panel 夺焦保持磨砂，最小化/隐藏才关闭模糊。详见专节。
- **0.1.28 的改动**：网页账号登录的 `window.open` 改为在带装饰 OS 子窗口中用
  ArkWeb `Web` 组件显示（WebLoginPopupPage），不再尝试第二个 Gecko surface。
  Gecko chrome JS 返回 WindowProxy stub，向 ArkWeb 注入 opener.postMessage /
  window.close 桥，并把 OAuth 回调转回 Gecko opener 标签。详见专节。
- **0.1.29 的改动**：查明登录弹窗仍不出现的根因：`EntryAbility.onTitle` 过滤
  掉了 title 为空的 `__arkpopup__` 事件，事件从未到 BrowserPage。过滤器已加入
  `__arkpopup__`、`__popup__`、`__popupclose__`。详见专节。
- **0.1.30 的改动**：SoundCloud 登录模态在跨域 iframe 内，0.1.28 的 window.open
  替身只装在顶层 window；现在通过 document-element-inserted 观察器 + 400ms frame
  轮询装入所有 frame。ArkWeb 对话框改为移动 Chrome UA、启动时预初始化 ArkWeb 并
  记录加载日志。详见专节。
- **0.1.31 的改动**：SoundCloud 先 window.open("about:blank") 再异步调用
  popup.location.assign(providerUrl)。ArkWeb stub 缺 location，导致 assign 抛错并停在
  about:blank 白屏。现已补 location.assign/replace、转发 __arkpopupnav__，并由
  WebLoginPopupPage 加载 provider URL。详见专节。
- **0.1.32 的改动**：Facebook/Apple 登录正常、Google 仍白色 ArkWeb 对话框。
  为移动 UA 补齐 User-Agent Client Hints 元数据、Google 页面跳过假 opener shim、
  等真实 provider URL 再创建对话框（更快加载），并忽略关闭后的迟到导航。详见专节。
- **0.1.33 的改动**：Google 已能登录，但 SoundCloud 回调没有接上：假 opener
  补上 `location.origin` 与 `webOAuthCallback`，Gecko 直接调用 opener iframe 的
  `window.webOAuthCallback(payload)`（并为 postMessage 站点提供正确 source 的 MessageEvent）。
  详见专节。
- **0.1.34 的改动**：设置 → Privacy 新增 Browsing data，提供 Clear History、
  Clear Cache、Clear Cookies（Gecko Sanitizer + ArkTS 数据库 + ArkWeb 登录存储）。
  详见专节。
- **0.1.35 的改动**：默认 Bing 搜索改为 `www.bing.com` + `mkt=en-GB`、
  `setlang=en-GB`、`cc=gb`；新标签页搜索表单也提交这些字段，去掉 Bing 中文菜单。
  详见专节。
- **0.1.36 的改动**：桌面 chrome 按 macOS-Zen 侧栏结构重构：侧栏承载工作区
  头部、导航/地址工具栏、标签列表、末尾的 + New Tab 和图标停靠栏；主内容区
  不再有工具栏。详见专节。
- **0.1.37 的改动**：通过 ArkUI 触摸 overlay 把多指集合送入 Gecko 的
  dispatchMultiTouch bridge；原来的双指合成 pinch 被真实多指路径取代，并强制开启
  `dom.w3c_touch_events.enabled`。详见专节。
- **0.1.38 的改动**：在 0.1.37 多指转发之上显式启用
  `dom.w3c_pointer_events.enabled` 与 `dom.w3c_pointer_events.implicit_capture`，
  针对 MDN Pinch zoom gestures。详见专节。
- **0.1.39 的改动**：多指 handler 只要任意 TouchEvent 报告 2 个以上触点就激活，
  不再要求 event.type === Down（第二指可能被报告为 Move）。详见专节。
- **0.1.40 的改动**：设置页增加 HarmonyOS DRM Kit 能力探测
  （`getMediaKeySystems`、Widevine/WisePlay 支持）及 Gecko EME 查询。详见专节。
- **0.1.41 的改动**：Zen 功能 MVP — 右侧 ArkWeb Split View/Glance、持久化 CSS
  Zen Mods、本地 Sync 快照按钮和 AMO 入口。详见专节。
- **0.1.42 的改动**：Settings → Appearance 的 Dark/Light 切换与自定义 accent；侧栏/
  工具栏、数据面板及主表面的浅色渲染。详见专节。
- **0.1.43 的改动**：新增窗口级 Ctrl 快捷键与 Ctrl+Tab/全屏 fallback。
- **0.1.44 的改动**：跟随 HarmonyOS PC 系统语言的 UI 本地化基线。详见专节。
- **0.1.45 的改动**：毛玻璃 blur 使用窗口可见+前台+聚焦三重门控。
- **0.1.46 的改动**：原生外部 Widevine 播放器页面，HAP 内置 libwidevine_player/libwvs。
- **0.1.47 的改动**：标签加载中的旋转指示，由 TabModel loadingState 驱动。
- **0.1.48 的改动**：全屏 Exit 提示 2.6 秒后自动淡出，鼠标移动重新显示。
- **0.1.49 的改动**：Widevine 播放器页的应用层 AVSession、AudioKit 焦点/设备与 HDR/AVCodec 能力面板。
- **0.1.50 的改动**：YouTube 的 H.264/AAC 兼容 prefs 与全屏指针空闲隐藏。
- **0.1.51 的改动**：FaultLog 的 glean.dispatche 崩溃线程 → 禁用 Glean/FOG；撤回 0.1.50 的 WebM/AV1 限制。
- **0.1.52 的改动**：entry/ohosTest/gecko 的 deviceTypes 仅保留 2in1，移除 tablet。
- **0.1.55 的改动**：DonatePage 刷新按钮从最右侧移到 AppFactory 标题/URL 旁，远离窗口控制按钮。
- **0.1.54 的改动**：侧栏新增 AppFactory 捐赠心形图标，打开 ArkWeb DonatePage（buymeacoffee.com/appfactorystudio）。
- **0.1.53 的改动**：gecko 转为 HAR 合并进 entry HAP，单 HAP 安装不再缺 HSP。
- **0.1.53 尚未验证**：带签名的构建、安装以及真机运行。构建沙箱内无法读取本机 DevEco
  签名材料，因此本次验证产物是未签名包。浮层能否收到裸双指触摸、触屏和触控板的合成
  APZ 捏合是否正常、C 路径也生效时是否重复缩放、浮层指针穿透、F11 窗口行为以及已有
  数据迁移尤其需要真机确认；另外，`sys.symbol.*` 在真机上能否正确解析和呈现预期
  尺寸、字重与对比度、背景模糊/玻璃层的可读性、底图解码、圆角 XComponent 裁剪、
  动画节奏、对比度与减少动效设置，也尚未目视确认；真实窗口透明是否生效、
  无模糊的半透明染色在亮/暗壁纸上是否可读、标题栏文字和 45–60% 半透明
  底色在不同壁纸上的可读性、`.backdropBlur` 是否能在透明窗口上采样桌面并呈现参考
  截图那样的背景模糊，同样需要真机目视确认。
- **未运行**：ohosTest / Hypium、设备 UI 自动化测试、性能测试、稳定性测试。

## 环境

| 项 | 值 |
|---|---|
| 宿主 | HarmonyOS PC，DSHM 运行环境（设备形态 desktop，机型报告 HAD-W32） |
| SDK | HarmonyOS 26.0.1.130（API 26，Release） |
| hvigor | 7.26.15 |
| ohpm | 6.0.1 |
| Node.js | v24.18.1（DevEco 命令行工具自带） |
| 工程 target / compatible SDK | 26.0.0（`build-profile.json5`） |
| ABI / 设备类型 | `arm64-v8a` / `tablet`、`2in1` |
| 引擎 | Fenwing Gecko 142 引擎包 v1.4.0-dev.24 |
| 设备访问 | `hdc list targets` 返回 `127.0.0.1:45595 device`，但 `hdc shell` 返回 `ECONNREFUSED`；电脑控制权限（辅助操作、截屏）被拒绝 |

## 签名配置与验证副本

当前工作区包含用户通过 DevEco 生成的自动签名配置（证书材料在工作区之外，DSHM 构建沙箱
无法读取）。该配置**未被修改，也未进入本次生成的任何源码包或二进制包**。

为了构建和检查 0.1.53 改动，验证使用了清空 `signingConfigs` 的工程副本，并按以下
hvigor 步骤干净构建。由此得到的 HAP/HSP 是 unsigned 的。`dist/` 中的完整源码包来自
同一份源码，`signingConfigs` 同样为空。

## 实际执行的命令

```bash
# 在清空签名、清理构建产物和缓存的验证副本中运行（源码与 0.1.53 工作树一致）；
# ohpm 依赖此前已在该副本安装：

# 仅本机环境说明：本次会话中的 CLI Node、cmake、ninja 需要 SDK libc++_shared.so，
# 而 restool、es2abc 和打包工具需要 DSHM/系统 libc++ 运行时。两者 SONAME 相同。
# 临时的 Node preload shim 按工具分别设置 LD_LIBRARY_PATH；它不是工程的一部分，
# 也未包含在任何一个压缩包中。
node $DEVECO_HOME/hvigor/bin/hvigorw.js assembleHsp assembleHap --no-daemon

# 静态检查：
codelinter -c code-linter.json5 -f default entry/src/main/ets
```

结果：`BUILD SUCCESSFUL in 27 s 812 ms`；共 71 个任务，71 个执行，0 个 up-to-date，
0 个失败。构建日志包含常规的 ArkTS 警告（API 可用性、弃用等）以及
`WARN: No signingConfig found for product default`。

## 产物

| 产物 | 字节数 | SHA-256 |
|---|---|---|
| `entry-default-unsigned.hap` | 5,245,301 | `9b38e55d71055eddcb5f22aaeb022c15ea559921b35c15f733e9a962db93c523` |
| `gecko-default-unsigned.hsp` | 295,641,529 | `12871c050ab26b8686bb4ed3efffa3045faf45a9c0ef6e99b4b5a77b7f4e0ca6` |

- HAP 应用元数据：`versionName` 为 `0.1.53`，`versionCode` 为 `153`，bundle 为
  `com.appfactory.zenbrowser`。
- HAP 约 4.7 MiB；HSP 约 282 MiB。
- 因为验证副本中没有签名材料，两个产物都带 `-unsigned` 后缀，安装前必须签名。

## HarmonyOS Symbol 图标系统（0.1.7）

- **范围**：原生界面原先用 Unicode 字符充当的图标，现在全部改为 ArkUI
  `SymbolGlyph`，引用 HarmonyOS 系统 Symbol 资源（`$r('sys.symbol.*')`）。这遵循
  用户提供的 HarmonyOS Symbol 设计指南：
  <https://developer.huawei.com/consumer/en/doc/design-guides/system-icons-0000001929854962>
  以及 ArkUI 组件文档：
  <https://developer.huawei.com/consumer/en/doc/harmonyos-references/ts-basic-components-symbolglyph>。
  这些图标是可按字重调节的矢量字形，不依赖位图资源。
- **工具栏映射**：后退/前进 `chevron_left` / `chevron_right`；刷新/停止
  `arrow_clockwise` / `xmark`；地址栏指示在普通模式为 `magnifyingglass`，隐私模式为
  `private_browsing_mode`；书签 `star`；紧凑模式 `close_sidebar`；隐私模式
  `private_browsing_mode`。
- **边栏映射**：工作空间切换 `chevron_up` / `chevron_down`；新标签和新工作空间
  `plus`（新工作空间组件现在把 SymbolGlyph 加号与文字标签组合在一起）；关闭标签
  `xmark`；当前工作空间勾选 `checkmark`；底部面板入口
  `bookmark`、`clock`、`download`、`gearshape`。
- **菜单与缩放映射**：右键菜单层级用 `chevron_right` / `chevron_down`；勾选菜单项用
  `checkmark`；底部缩放条用 `minus` / `plus`。
- **字形处理**：图标统一使用 `FontWeight.Medium`；尺寸层级为：导航 20、工具栏按钮
  与新标签加号 19、边栏底部图标 18、搜索指示/工作空间箭头 16、缩放/勾选 14、关闭标签
  13、菜单标记 12。导航和缩放的颜色及激活态沿用现有深色主题，只替换字形来源。
- **可访问性与点击区域**：纯图标工具栏按钮添加 `.accessibilityText` 标签（Back、
  Forward、Reload/Stop loading、Bookmark this page、Enter compact mode、
  Enter/Exit private mode、Zoom in/Zoom out）。标签关闭的 SymbolGlyph 有 Close tab
  标签，仍处于原有 24×24 点击区域；边栏底部图标保留文字标签。没有增加任何权限或
  `Image` 资源。
- **产物检查**：HAP 的 `ets/modules.abc` 中引用了这些 `sys.symbol.*` 名称对应的
  HarmonyOS Symbol 数值资源 ID（例如 `chevron_left` 为 125832663、`xmark` 为
  125831487、`magnifyingglass` 为 125831500、`private_browsing_mode` 为 125833255、
  `gearshape` 为 125831493）。源码扫描确认 `entry/src/main/ets` 里不再有临时的
  Unicode 图标字面量；0.1.7 的 HAP 元数据为 0.1.7 / 107，当时未新增媒体资源。
  **尚未目视验证**真机渲染。

## 环境玻璃界面与动效（0.1.8 基线）

- **设计参考**：用户提供的 macOS Zen Browser 参考视频，以及华为的材质指引：
  <https://developer.huawei.com/consumer/en/doc/harmonyos-references/ui-design-hdsmaterial>
  和 <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkgraphics3d-resource-material>。
  前者对应 HDS `hdsMaterial`；ArkUI 自己的沉浸材质文档位于
  <https://developer.huawei.com/consumer/en/doc/HarmonyOS-Guides/arkts-immersive-light-sense-overview>。
- **API 选择（重要）**：HDS `hdsMaterial` 只作用于 HdsNavigation 标题栏和 HdsTabs
  悬浮栏；ArkUI `systemMaterial` 对普通组件也只会在 Navigation/NavDestination
  标题栏或横向 Tabs 的底部栏内生效。本浏览器使用自建的全窗口 `Stack`/`Column`
  外壳和 Gecko XComponent，不是这些容器。改造成 HDS Navigation/Tabs 会改变浏览器
  的交互结构，因此 0.1.8 保留自定义外壳，用广泛支持的 ArkUI 背景模糊实现同方向的
  视觉：`backgroundBlurStyle(BlurStyle.Thin/Thick, { colorMode: DARK, adaptiveColor: AVERAGE })`
  叠加半透明色偏、细边框和柔和阴影。代码**没有**调用
  `hdsMaterial`/`uiMaterial.systemMaterial`，也不假定有系统材质专属折射。没有新增
  ArkGraphics3D 场景或 PBR 材质：浏览器外壳是二维表面，3D 会额外消耗场景/GPU
  预算且不改善可读性；参考视频的景深用分层二维玻璃来还原。
- **环境底图**：新增 1600×1000 的烘焙 JPEG `resources/base/media/zen_ambient.jpg`
  （26,178 字节），铺满根 Stack 的底层。它是原创生成的极光/铜蓝渐变加颗粒，
  用 `ImageFit.Cover` 和 `HitTestMode.None` 放置。主内容 Column 改为透明，侧栏和
  工具栏才能真正模糊这层底图；只有网页画布和控制表面绘制在它上方。
- **布局与景深**：主 Column 在普通模式下有上/右/下 10vp 留白（全屏 0），侧栏后
  再留 8vp 间隙。网页 Stack 成为内嵌的圆角 18vp 画布，底色 `#101319`，有 1vp
  浅边框和 `.clip(true)`。紧凑模式与全屏仍会收起 chrome；全屏保持直角、无留白。
  紧凑模式只剩网页画布和四周 10vp 的环境留白，全屏时底图与外壳都藏在画布后面。
- **侧栏**：`backgroundBlurStyle(BlurStyle.Thin, scale 0.9)` 叠加半透明
  `#B8181B24` 色偏、1vp 右边框、右上/右下 20vp 圆角、裁剪和向外阴影。标签行是
  11vp 圆角胶囊；激活时用工作区颜色染色并加边框，悬停时半透明高亮，并使用
  `.animation(180 ms, EaseOut)` 过渡。工作空间行同样使用工作区颜色激活态；底部按钮、
  新标签行和新工作空间按钮从实心灰改为半透明填充。关闭图标、标题颜色和底部图标
  保持对比度。
- **工具栏与地址栏**：扁平 `#1B1B1B` 行改为 20vp 圆角的 `BlurStyle.Thin` 玻璃栏，
  色偏 `#B8181B24`，带细边框和阴影。地址栏新增 `@State addressFocused`，背景/边框/
  阴影带动画；搜索/隐私图标和占位文字提亮。Go 按钮是带琥珀色阴影的柔和胶囊。
  输入框和图标仍保持原有 32vp 点击区域。
- **浮层与底部控件**：搜索建议是 18vp 圆角、裁剪的 `BlurStyle.Thin` 卡片，含搜索
  图标行、边框和阴影；右键菜单是 18vp 圆角的 `BlurStyle.Thick` 卡片，并带变暗
  遮罩。查找栏、状态提示、缩放条和紧凑模式把手沿用同一套色偏/模糊 token；
  功能面板改为圆角、带边框的更深色表面。没有移动或移除任何浏览器功能。
- **动效**：`animateTo` 包裹紧凑模式切换（280 ms）、紧凑侧栏打开（220 ms）、
  自动/手动关闭（200 ms）和工作空间切换器打开/关闭（220 ms/200 ms）。工具栏淡入
  并上下移动，紧凑侧栏从左侧滑入/淡入并显示遮罩，搜索建议 180 ms 淡入上移，
  右键菜单 160 ms，标签/工作空间胶囊的颜色和边框 180 ms。全部是有限的事件驱动过渡，
  未向 UI 动画循环新增定时器。点击变暗遮罩现在可以关闭紧凑侧栏。
- **可访问性/动效注意**：本轮没有加入减少动效判断或逐设备动效调优。模糊强度、
  对比度以及 GPU 算力较低设备上的降级外观需要真机目视检查。`backgroundBlurStyle`
  是二维模糊，不是 HDS 的折射/高光材质；UI 文档不声称使用了系统材质。
- **产物检查**：HAP 0.1.8 / 108 包含 `resources/base/media/zen_ambient.jpg`
  （26,178 字节）；`ets/modules.abc` 包含 `backgroundBlurStyle`、`animateTo` 和
  新增聚焦/失焦状态代码。CodeLinter 退出码 0，0 个错误、13 个现有警告。实际视觉
  效果**尚未真机验证**。

### 实时窗口透明（0.1.9）

- **原因**：0.1.8 的复验视频显示侧栏/工具栏后面仍然是应用自带的烘焙底图，而不是
  实际 HarmonyOS 桌面壁纸和窗口。窗口当时不透明，因此应用内做多少背景模糊都透不出
  桌面。上面的 0.1.8 层说明是基线；本节列出透明化修正。
- **权限与窗口调用**：`entry/src/main/module.json5` 新增开放的系统授权权限
  `ohos.permission.SET_WINDOW_TRANSPARENT`（PC/2in1 与 Tablet，API 20+；预计无需
  运行时弹窗）。`EntryAbility.onWindowStageCreate` 在 `loadContent` 成功后调用
  `applyWindowTransparency`，拿到主窗口并调用
  `setWindowBackgroundColor('#00000000')` 让内容区透明，再调用
  `setWindowContainerColor('#660B0E14', '#590B0E14')` 让活动/非活动标题栏保持
  半透明暗色。任一调用抛错都会记录警告并保持透明关闭，不会崩溃。
- **回退选择**：加载内容前先 `AppStorage.setOrCreate('zenWindowTransparent', false)`，
  两个窗口颜色调用都成功后才设为 `true`。`BrowserPage` 通过
  `@StorageProp('zenWindowTransparent')` 读取。实时模式不渲染烘焙的
  `zen_ambient.jpg`，根 Stack 透明；透明不可用时仍用该图作不透明回退，避免 chrome
  落在白色背景上。因此 JPEG 仍留在 HAP 中，但实时玻璃成功路径不会绘制它。
- **色偏/模糊重新校准**：侧栏和工具栏从 `Thin` + `#B8181B24`（约 72% alpha）改为
  `BlurStyle.Regular` + `#99181B24`（60%）。紧凑把手、状态提示和缩放条使用
  `Regular` + `#99181B24`；建议/查找卡片使用 `Regular` + `#CC1A1D26`（80%）；
  右键菜单保持 `Thick` + `#E61B1D27`。网页画布仍是不透明 `#101319` 圆角面板，
  功能面板保持深色以保障正文可读。桌面内容应从 10vp 外留白、8vp 侧栏间隙以及
  半透明 chrome 透出。原生标题栏是半透明暗色，不是应用自绘的模糊表面。
- **模糊机制与边界**：玻璃表面依赖 ArkUI `backgroundBlurStyle` 通过透明窗口采样
  合成器背景（OpenHarmony 统一渲染路径支持跨窗口模糊；更旧的非统一渲染不支持）。
  本机 SDK 26.0.1.130 没有公开的窗口背景模糊或 `window.BlurStyle` 方法，所以本次
  没有调用未验证的隐藏 API，也不声称系统材质折射。没有调用 HDS
  `hdsMaterial`/ArkUI `systemMaterial`（作用域限制同前）。若平台合成跨窗口模糊，
  应用后方的真实壁纸和其他窗口会被实时模糊并染色；若不支持，壁纸仍会通过半透明
  染色可见但不会被模糊。这个差异仍待真机确认。
- **验证**：干净构建 `BUILD SUCCESSFUL in 40 s 20 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 的
  `module.json` 列出 `ohos.permission.SET_WINDOW_TRANSPARENT`；编译后的
  `ets/modules.abc` 包含 `setWindowBackgroundColor`、`setWindowContainerColor`
  和 `zenWindowTransparent`。**尚未真机验证。**

### 显式磨砂玻璃，移除 backgroundBlurStyle（0.1.10）

- **用户要求**：从玻璃/纵深方向移除 `backgroundBlurStyle`，改用透明磨砂玻璃。
  ArkTS 源码中原有的 7 处 `backgroundBlurStyle` 调用全部删除，源码扫描结果为 **0**。
  编译后的 HAP `ets/modules.abc` 中 `backgroundBlurStyle` 字符串也是 0；UI 源码不再
  使用 `BlurStyle`/`ThemeColorMode`/`AdaptiveColor`。
- **替代实现**：每个玻璃表面直接调用 ArkUI
  `backgroundEffect({ radius, saturation, brightness, color })`，用 `color` 传入
  半透明 RGBA 色偏；原先叠在这些表面的独立 `backgroundColor` 色层被移除，避免双重
  蒙版。侧栏：半径 30、饱和度 1.35、亮度 1.02、色 `#73181B24`（约 45%）。
  工具栏：半径 24、饱和度 1.35、亮度 1.03、色 `#80181B24`（约 50%）。
  紧凑把手：半径 20、饱和度 1.25、亮度 1.04、色 `#80181B24`。
  搜索建议/查找栏：半径 26/20、饱和度 1.2、色 `#CC1A1D26`（80%）。
  右键菜单：半径 32、饱和度 1.2、色 `#E61B1D27`（90%）。缩放条：半径 22、
  饱和度 1.25、亮度 1.02、色 `#99181B24`（60%）。状态胶囊：半径 18、饱和度 1.2、
  色 `#99181B24`。边框、圆角和阴影保持。
- **保留透明化**：0.1.9 的 `SET_WINDOW_TRANSPARENT` 权限和窗口透明调用保留；
  烘焙环境底图仍只在窗口透明不可用时作回退。0.1.10 没有新增权限、native 代码或资源。
- **验证**：干净构建 `BUILD SUCCESSFUL in 45 s 518 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.10 / 110。透明的磨砂结果（包括 `backgroundEffect` 在目标渲染器上能否跨透明
  窗口采样桌面）仍需真机确认。它仍走同一 ArkUI 背景/采样路径，只是改为显式半径、
  饱和度、亮度和染色参数，不声称 HDS/系统材质折射。

### 沉浸式主窗口与透明系统栏（0.1.11）

- **改动来源**：用户提供了 HarmonyOS 让主窗口内容延伸到透明状态栏/导航栏下方的
  做法并要求应用。这里遵循官方安全区模型：
  <https://developer.huawei.com/consumer/en/doc/doccenter-references/api/ts-universal-attributes-expand-safe-area>。
- **窗口设置**：新增的 `EntryAbility.applyImmersiveWindowLayout(windowStage)` 在
  `windowStage.loadContent` 成功回调中运行（与 `applyWindowTransparency` 并列）。
  它获取主窗口并调用 `setWindowLayoutFullScreen(true)` 以及
  `setWindowSystemBarProperties({ statusBarColor: '#00000000',
  navigationBarColor: '#00000000', statusBarContentColor: '#FFFFFF',
  navigationBarContentColor: '#FFFFFF' })`。两个 Promise 都用 `.catch` 记录警告；
  即使系统栏设置失败，也不影响独立的窗口透明回退状态。不需要新增权限。
- **安全区绘制**：根 `Stack` 与回退环境 `Image` 现在都有
  `.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`。
  按安全区约定，`expandSafeArea` 只扩展绘制区域而不改变子组件布局；因此透明/环境
  背景可延伸到系统栏，交互 chrome 保持在安全布局内。实时透明模式下根背景透明；
  回退模式下环境图填满扩展区域。
- **F11 交互**：F11 退出路径原为 `setWindowLayoutFullScreen(false)`，现在恢复为
  `setWindowLayoutFullScreen(true)`，重新启用系统栏后再次应用透明系统栏颜色，
  这样退出浏览器全屏不会丢失边到边沉浸布局。F11 进入时仍通过
  `setWindowDecorVisible(false)` / `setWindowSystemBarEnable([])` 隐藏装饰和系统栏；
  全屏仍是隐藏 chrome 的直角页面。
- **验证**：干净构建 `BUILD SUCCESSFUL in 25 s 397 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.11 / 111。编译后的 `ets/modules.abc` 含 `setWindowLayoutFullScreen`（3 次）、
  `setWindowSystemBarProperties`（2 次）、`expandSafeArea`（1 次）、
  `backgroundEffect`（1 次），`backgroundBlurStyle` 为 0 次。**尚未真机验证**：
  在窗口化 PC 上系统栏可能不显示或这些 API 是空操作；Tablet/2in1 的安全区嵌入、
  系统栏对比度、内容是否重叠、F11 退出后还原情况仍待目视检查。

### 无模糊 API 的透明玻璃（0.1.12）

- **澄清后的要求**：在被询问保留还是移除 `backgroundEffect` 时，用户选择
  **Remove backgroundEffect too（连 backgroundEffect 也移除）**。8 处
  `backgroundEffect` 调用已全部改为普通半透明 `.backgroundColor(...)` 填充，
  之前的 `backgroundBlurStyle=0` 状态保留。源码和编译 HAP 计数现在为：
  `backgroundBlurStyle` 0、`backgroundEffect` 0、`backdropBlur` 0。
- **玻璃表面**：侧栏 `#73181B24`（约 45% alpha），工具栏和紧凑把手 `#80181B24`
  （约 50%），建议/查找栏 `#CC1A1D26`（80%），右键菜单 `#E61B1D27`（90%），
  状态胶囊/缩放条 `#99181B24`（60%）。保留边框、圆角、裁剪和阴影表达深度。
  应用内没有任何模糊采样；由于窗口透明，真实桌面/壁纸直接透过这些半透明染色可见。
- **保持不变**：0.1.9 的窗口透明、0.1.11 的沉浸式全屏布局/透明系统栏/安全区扩展，
  所有动效及浏览器功能。没有新增权限、native 代码或资源。
- **验证**：干净构建 `BUILD SUCCESSFUL in 22 s 103 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.12 / 112。编译后的 `ets/modules.abc` 中 `backgroundBlurStyle` 0 次、
  `backgroundEffect` 0 次、`backdropBlur` 0 次，并保留 `setWindowLayoutFullScreen`、
  `setWindowSystemBarProperties`、`expandSafeArea`。**尚未真机验证**：当前外观是
  无模糊的透明染色；其在亮/暗壁纸上的可读性与交互元素的安全区位置仍需真机目视检查。

### 启用 ArkGraphics3D Blend 的玻璃景深层（0.1.13）

- **用户提供的 API**：`Blend.enabled`（API 20+，`SystemCapability.ArkUi.Graphics3D`）
  控制 ArkGraphics3D `SceneResources.Material` 的材质透明；参考：
  <https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inner-scene-resources#materialtype>。
  它是 3D 材质属性，不是 ArkUI 背景滤镜，也不是模糊 API。
- **新增图层**：`entry/src/main/ets/components/ZenGlassDepth.ets` 获取默认渲染上下文，
  通过 `RenderResourceFactory.createScene()` 创建空场景，添加一台相机（FOV 60°、z 2.6、
  `clearColor = { r: 0, g: 0, b: 0, a: 0 }`）和一个
  `EnvironmentBackgroundType.BACKGROUND_NONE` 环境。两盏方向光（暖主光 2.0、冷轮廓光 1.1）
  照亮 3 块通过 `createMesh` / `createGeometry` 创建的 `PlaneGeometry` 玻璃片：
  - 10×7 的 `UNLIT` 薄幕，alpha 0.035；
  - 1.9×4.4 的 `METALLIC_ROUGHNESS` 暖色玻璃片，alpha 0.075，roughness 0.30；
  - 4.0×0.95 的 `METALLIC_ROUGHNESS` 冷色玻璃片，alpha 0.055，roughness 0.22。
  每个材质都设置 `blend = { enabled: true }`、`cullMode = CullMode.NONE`；PBR 的
  material.factor 设置 roughness/metallic/reflectance。PBR 玻璃片放在 `try/catch`
  中，即使 PBR 失败，UNLIT 薄幕仍可用。
- **放置**：`BrowserPage` 仅在 `windowTransparent && !fullscreenUi` 时，把
  `ZenGlassDepth()` 放在回退底图之后、主 chrome 之前。`Component3D` 铺满该层，设置
  `.backgroundColor(Color.Transparent)` 和 `HitTestMode.None`；组件根也不接收命中。
  全屏时跳过，销毁时销毁场景。渲染上下文为 null 或场景创建/配置失败时，组件记录日志
  并不渲染，保留 0.1.12 的透明染色界面。
- **仍无模糊**：`backgroundBlurStyle`、`backgroundEffect`、`backdropBlur` 在源码和 HAP
  中仍为 0 次。`Blend` 只让 3D 玻璃片与后方进行 alpha 混合，不采样或模糊桌面。
  0.1.9 的窗口透明与 0.1.11 的沉浸系统栏/安全区保留。无新增权限、native 代码或 raw 资源。
- **兼容性**：`Blend` 和 `METALLIC_ROUGHNESS` 需要 API 20+ 与
  `SystemCapability.ArkUi.Graphics3D`；`MaterialType.UNLIT` 需要 API 23。工程的
  `compatibleSdkVersion` 和 `targetSdkVersion` 均为 26.0.0，均在声明 SDK 范围内。
  设备若缺少该 SysCap 则省略 3D 层。
- **验证**：干净构建 `BUILD SUCCESSFUL in 32 s 363 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.13 / 113。编译后的 `ets/modules.abc` 含 `ZenGlassDepth` 和三块玻璃片/材质相关
  代码（以及 `createScene`、`METALLIC_ROUGHNESS`、`UNLIT`），模糊 API 名称为 0。
  **尚未真机验证**：透明 `Component3D` 与透明窗口的合成、玻璃片在壁纸和 UI 染色上
  是否实际可见及 alpha/亮度、目标屏幕上的光照、浏览时 3D GPU 开销、F11 卸载/重建，
  以及 ArkGraphics3D 初始化失败时的回退（目前只有逻辑保证）。

### 通过 `backdropBlur` 恢复磨砂玻璃（0.1.14）

- **用户澄清**：用户提供的截图说明目标玻璃 UI 是左侧深色右键菜单那种背景被模糊的
  观感；主截图中扁平半透明的 chrome 不够。红色圈线标出顶部标题/工具区、侧栏、
  网页画布外圈和底部控件。
- **移除 0.1.13 的 3D 层**：删除 `ZenGlassDepth.ets`、其 import/调用以及 3 个 Blend
  玻璃片。`Material.blend` 只做 3D 材质的 alpha 混合，不会模糊背景，所以没有实现
  要求的右键菜单磨砂观感。0.1.14 HAP 中不再有 `ZenGlassDepth`、`createScene`、
  `METALLIC_ROUGHNESS` 或 `UNLIT` 代码。
- **新增模糊**：ArkUI `.backdropBlur(radius)` 与原有半透明 RGBA 染色配合：
  - 整窗透明 `Row` 位于回退底图之后、chrome 之前，半径 30，`HitTestMode.None`，
    同时 `expandSafeArea(SYSTEM, TOP/BOTTOM)`；
  - 侧栏 30、工具栏 24、紧凑把手 20、搜索建议 26、右键菜单 32、查找栏 20、
    状态胶囊 18、缩放条 22；
  - 保留细边框、圆角和阴影；染色 alpha 不变（侧栏 45%，工具栏/把手 50%，
    建议/查找 80%，菜单 90%，状态/缩放 60%）。
- **API 限制（重要）**：按用户要求，`backgroundBlurStyle` 和 `backgroundEffect` 仍为
  **0** 次源码出现；模糊来自 `.backdropBlur`（数值半径的 CommonMethod，而不是
  `BlurStyle`）。它的公开语义是采样当前窗口内组件后方的视觉内容。本机 SDK 没有
  公开的窗口背景模糊方法（窗口 API 中只有阴影模糊参数）；华为论坛也说明组件
  `backdropBlur` 并非通用的跨窗口模糊替代。因此回退底图模式下模糊会作用于窗口内的
  ambient 图，但在实时透明模式下，目标合成器是否真的把桌面/窗口背景放入
  `backdropBlur` 的采样范围仍待验证。若合成器不支持，玻璃表面仍带原有半透明染色，
  但没有可见的桌面模糊；要有确定可复现的磨砂效果需加窗口内 ambient 层。
- **原生标题栏**：系统绘制的窗口标题栏仍由 `setWindowContainerColor` 着色；
  ArkUI `backdropBlur` 无法作用于该系统表面。下方的工具栏、侧栏、外留白和浮层会
  得到新的模糊。自定义标题栏需要单独的窗口装饰/拖动改造，本次未引入。
- **验证**：干净构建 `BUILD SUCCESSFUL in 23 s 514 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.14 / 114。源码有 9 处 `.backdropBlur(...)` 调用（另有 1 条注释）以及
  0 个 `backgroundBlurStyle`、0 个 `backgroundEffect`；不含 ArkGraphics3D 组件。
  编译 HAP 含 `backdropBlur`，不含 `backgroundBlurStyle`、`backgroundEffect` 或
  `ZenGlassDepth`。**尚未真机验证**：实际壁纸上的磨砂观感、是否发生跨窗口采样、
  模糊半径/染色对比度、整窗模糊 GPU 开销，以及原生标题栏覆盖情况。

### Gecko 无衬线网页字体的 HarmonyOS Sans 默认值（0.1.15）

- **用户要求**：把 Gecko 的 sans-serif 网页字体改成 HarmonyOS Sans。
- **系统可用字体族**：编译环境的 `/system/fonts` 中有 `HarmonyOS_Sans.ttf`（族名
  `HarmonyOS Sans`）、`HarmonyOS_Sans_SC.ttf`（`HarmonyOS Sans SC`，别名
  `鸿蒙黑体`）和 `HarmonyOS_Sans_TC.ttf`（`HarmonyOS Sans TC`）。这些名称读取自
  TTF 的 `name` 表。OHOS Gecko 补丁中的 `gfxFT2FontList::FindFonts()` 已枚举该
  目录，因此不需要重编 native 引擎，也不必内置字体资源。
- **启动 pref**：`EntryAbility.ets` 新增 `GECKO_HARMONYOS_SANS_PREFS`，在
  `GeckoViewBoot.init()` 之前写入 profile `user.js` 的最前面（与 WebGL/APZ 的
  启动 pref 同一路径）。12 条 `user_pref` 同时设置 `font.name.sans-serif.*` 和
  `font.name-list.sans-serif.*`：
  - x-western：name `HarmonyOS Sans`；list `HarmonyOS Sans, HarmonyOS Sans SC`；
  - x-unicode、x-cyrillic：name `HarmonyOS Sans`；list
    `HarmonyOS Sans, HarmonyOS Sans SC, HarmonyOS Sans TC`；
  - zh-CN：name `HarmonyOS Sans SC`；list `HarmonyOS Sans SC, HarmonyOS Sans`；
  - zh-TW、zh-HK：name `HarmonyOS Sans TC`；list
    `HarmonyOS Sans TC, HarmonyOS Sans`。
- **范围**：仅修改通用 `sans-serif` 字体族。衬线、等宽、数学字体及 ja/ko/th/ar
  等其他语言/文字组保留原默认；网页显式声明 webfont 或 font-family 时不受通用
  pref 影响。不需要运行时 `setCharPref`，因为 `user.js` 在首个页面加载前生效。
- **验证**：干净构建 `BUILD SUCCESSFUL in 39 s 646 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.15 / 115。源码有 6 条 `font.name.sans-serif.*` 和 6 条
  `font.name-list.sans-serif.*` 的 user_pref。编译后的 `ets/modules.abc` 含
  `GECKO_HARMONYOS_SANS_PREFS`、`font.name.sans-serif.x-western`、
  `font.name-list.sans-serif.x-western`、`font.name.sans-serif.zh-CN` 和
  `HarmonyOS Sans SC`。**尚未真机验证**：实际网页中引擎能否把上述族名解析到已安装
  字体、拉丁/CJK 混排、合成粗体/斜体和语言标记页面；网页若显式设置 `font-family`
  （例如站点自带 webfont）会有意保留该字体，本次只改通用 `sans-serif` 默认字体。

### 前后台续航效率优化（0.1.16）

- **用户要求与证据**：用户提供系统 Power & battery 截图，Zen Browser 占 15%，
  要求优化前后台管理与效率。本版没有实测省电百分比，以下只是减少可控工作的代码改动。
- **生命周期状态**：`EntryAbility.onCreate` 初始化 `zenAppForeground=true`、
  `zenWindowActive=true`。`onForeground` 把两者置 true、重启存储守护并恢复网页动画；
  `onBackground` 设 `zenAppForeground=false`、停止存储守护并暂停网页动画。主窗口
  `windowEvent` 在 `WINDOW_ACTIVE`/`WINDOW_INACTIVE` 时更新 `zenWindowActive`；
  `onWindowStageDestroy` 置 false 并停守护。`onDestroy` 走同一个停止路径。
- **模糊门控与移除整窗模糊**：`BrowserPage`、`ZenSidebar`、`ZenToolbar` 持有
  `@StorageProp('zenAppForeground')` 与 `@StorageProp('zenWindowActive')`。剩余 8 处
  `.backdropBlur(radius)` 全部改为
  `this.appForeground && this.windowActive ? radius : 0`：侧栏 30、工具栏 24、
  把手 20、建议 26、菜单 32、查找 20、状态 18、缩放 22。0.1.14 的整窗透明模糊
  `Row` 已完全删除（它覆盖不透明网页画布和全部外留白）；网页画布和外留白不再有
  模糊层。这是以外留白玻璃感换取更小模糊面积，窗口被遮挡或失焦时尤其省电。
- **存储守护减负**：`startStorageGuard` 间隔 30s→120s；后台停止，回前台启动；
  `stopStorageGuard` 统一清理计时器。`storageGuardTick` 不再每拍递归统计整个
  `filesDir` 和 `profile` 的字节数（此前只用于诊断日志）。每次仍测量/裁剪
  `profile/cache2`；app cacheDir 的整目录检查改为每 8 拍一次（新节奏下约 16 分钟）。
  用 `storageGuardTicks` 计数。
- **后台暂停当前网页动画**：新增 `WEB_BACKGROUND_PAUSE_JS` /
  `WEB_BACKGROUND_RESUME_JS`，由 `setWebContentBackgroundPaused` 通过已有的
  `GeckoViewBoot.chromeJSCall('evalContent', ...)` 桥执行。后台时排队
  `window.requestAnimationFrame` 回调并暂停 `document.getAnimations()` 中正在运行的
  CSS/Web Animations；前台恢复 rAF、重放排队回调和动画。音频/视频、网络和定时器
  有意不暂停（音乐、下载等保持浏览器正常行为）。`nojs` 时不执行；整体 try/catch
  并记录一行 Power 日志。若后台期间页面导航，旧文档的暂停状态会消失，新文档要到
  下一次后台周期才暂停。
- **Gecko 启动 pref**：`user.js` 新增
  `user_pref("gfx.display.max-frame-rate", 60)`（高刷新率屏幕上限 60fps 的
  WebRender 输出）和 `user_pref("browser.sessionstore.interval", 60000)`（随包
  GeckoView 默认值 15000，降低周期性 session-store 磁盘写入）。ArkTS 会话存储
  行为不变。
- **限制**：当前 SDK 没有公开的 `docShellIsActive=false`/整引擎挂起 API 可供 ArkTS
  调用；`onBackground` 因此不能停掉所有 Gecko 定时器/合成，不能声称已实现。后台
  标签页本来由现有 `TabManager` 设 `docShellIsActive=false`；新暂停只针对当前页。
  实际省电、唤醒次数和帧率仍需真机测量。
- **验证**：干净构建 `BUILD SUCCESSFUL in 40 s 402 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.16 / 116。源码有 8 处动态 `.backdropBlur`，无整窗模糊 Row；编译后的
  `ets/modules.abc` 含 `zenAppForeground`、`zenWindowActive`、`windowEvent`、
  `gfx.display.max-frame-rate`、`browser.sessionstore.interval`、
  `WEB_BACKGROUND_PAUSE_JS`、`__zenBgPaused`，且 `backgroundBlurStyle`/
  `backgroundEffect` 为 0。**尚未真机验证**：真实前后台/窗口失焦事件的顺序、
  回焦后模糊恢复、后台 rAF/动画暂停与恢复、存储守护停启、60fps 上限的手感以及
  Power & battery 实际下降，均需真机运行。

### 应用自绘无边框窗口 chrome（0.1.17）

- **用户要求与参考**：用户给出当前 Zen Browser 的原生标题栏裁剪图（圆角框架栏 +
  "Zen Browser" 文字）和 Weather 应用整窗背景截图，要求移除 Windows 框架边框，
  让应用背景覆盖整个窗口。
- **移除原生装饰**：`loadContent` 成功后，`EntryAbility.applyImmersiveWindowLayout`
  现在调用 `mainWin.setWindowDecorVisible(false)`。
  `applyWindowTransparency` 的 `setWindowContainerColor` 从深色改为
  `'#00000000'`（两参数），窗口背景仍为 `#00000000`，以去掉标题栏/容器残留着色。
  F11 进入/退出都保持装饰隐藏，并在 `recover()` / `maximize(EXIT_IMMERSIVE)` 之后
  再次调用 `setWindowDecorVisible(false)`，防止原生标题栏在退出全屏后回来。
  F11 全屏仍隐藏应用 chrome（`fullscreenUi`）；普通 / 最大化 / 紧凑模式使用应用内
  标题栏。
- **应用内标题栏**：页面结构改为
  `Column { windowBar(); Stack { 原有 Column + 浮层/侧栏 } }`，让标题栏位于
  侧栏/内容分区之外并横跨整个窗口。高 38vp，半透明填色 `#40181B24`，并使用与其它
  chrome 相同的动态模糊门控
  `.backdropBlur(this.appForeground && this.windowActive ? 24 : 0)`（第 9 个模糊
  表面），不加边框。左侧为应用图标和 "Zen Browser"；标题条和中间权重 `Blank()`
  区域在 `TouchType.Down` 时调用 `window.startMoving()`；最大化/最小化/关闭是独立
  按钮，不会在按下时触发拖动。
- **窗口按钮**：最大化/还原图标为 ArkUI 矩形自绘（最大化是单方框，最大化状态为
  两个交叠方框）；最小化和关闭使用 `sys.symbol.minus` / `sys.symbol.xmark`，都带
  可访问性标签。页面在 bootstrap 中通过
  `p1window.getLastWindow(context)` 缓存主窗口引用（按钮按下时还有懒加载回退）：
  最小化调用 `win.minimize()`；最大化/还原用 `win.getWindowStatus()` 判断后调用
  `win.maximize()` / `win.recover()`，并再次隐藏装饰；关闭调用
  `UIAbilityContext.terminateSelf()`。`EntryAbility` 监听 `windowStatusChange`
  并用 `getWindowStatus()` 初始化 `AppStorage['zenWindowMaximized']`，窗口栏通过
  `@StorageProp` 读取。`sys.symbol.ohos_ic_public_restore` / `square_on_square`
  被 ArkTS 资源编译器判为未知，所以最大化/还原改用 ArkUI 矩形自绘。
- **验证**：干净构建 `BUILD SUCCESSFUL in 34 s 286 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.17 / 117。源码在 EntryAbility 和 F11 路径中都有 `setWindowDecorVisible(false)`，
  并包含 `windowBar`、`windowMaximizeButton`、`windowControlButton`、`startMoving`、
  `terminateSelf`、`windowStatusChange`、`zenWindowMaximized`；编译后的
  `ets/modules.abc` 含有这些标记。源码现有 9 处动态 `.backdropBlur`（窗口栏 24 +
  之前 8 处）。无新增权限或 native 代码。
- **尚未真机验证**：原生框架/标题栏是否完全消失，应用背景是否真正覆盖到圆角窗口
  边缘；标签条与空白区的 `startMoving()` 鼠标/触摸拖动是否有效、`onTouch` 路由是否
  正常；自绘最大化/还原图标与窗口状态是否同步（含 F11 退出及最大化）；最小化/
  `terminateSelf()` 关闭是否生效且会话状态已落盘；隐藏装饰后窗口边缘缩放的命中区
  是否仍可用；自定义 chrome 周围是否出现阴影/标题栏缝隙。

### 移除新增窗口导航；修复原生控件重复（0.1.18）

- **用户反馈**：用户给出 0.1.17 截图，显示六个控制图标（一个转角图标加自绘方块、
  两条横线、两个叉），要求修复并移除其未要求的窗口框架导航。
- **原因**：华为窗口文档/FAQ 说明：`setWindowDecorVisible(false)` 只隐藏标题栏的
  图标/名称/背景，原生最大化/最小化/关闭按钮会下沉到页面区域，需用
  `setWindowTitleButtonVisible(...)` 单独控制。0.1.17 又绘制了自己的三按钮，
  于是原生三键与自绘按钮同时显示，形成两套控件。
- **修复**：删除 0.1.17 新增的全部自绘窗口 chrome：`windowBar`、
  `windowControlButton`、`windowMaximizeButton`、`beginWindowDrag`、
  `minimizeWindow`、`toggleMaximizedWindow`、`applyToggleMaximize`、`closeWindow`、
  bootstrap 缓存的 `mainWindowRef`、`zenWindowMaximized` 状态和
  `windowStatusChange` 监听；同时移除仅为放置窗口栏而添加的外层 Column + 内层
  Stack，恢复 0.1.16 的根布局。应用内不再有标题栏、应用标题、拖动条或新增按钮。
- **原生控件也隐藏**：保留无边框：`setWindowDecorVisible(false)`、透明窗口容器/
  背景保持。`EntryAbility.applyImmersiveWindowLayout` 在 `loadContent` 后另调用
  `setWindowTitleButtonVisible(false, false, false)`（独立 try/catch）；
  `BrowserPage.hideNativeWindowChrome(win)` 辅助函数在 F11 进入/退出以及
  recover/maximize 后重复这两次调用。最小化、最大化、关闭现在交由系统任务栏/
  窗口管理器或键盘快捷键，应用不添加自绘控件。
- **模糊数量**：0.1.17 窗口栏的模糊调用已删除，源码回到 8 处动态
  `.backdropBlur`（侧栏 30、工具栏 24、把手 20、建议 26、菜单 32、查找 20、
  状态 18、缩放 22）。
- **验证**：干净构建 `BUILD SUCCESSFUL in 27 s 548 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.18 / 118。源码/HAP 中不再含 `windowBar`、`windowMaximizeButton`、
  `windowControlButton`、`zenWindowMaximized`、`windowStatusChange` 或
  `startMoving`；`setWindowTitleButtonVisible` 出现在 EntryAbility 与
  BrowserPage 的 F11 辅助函数中，`backdropBlur` 仍存在。无新增权限或 native 代码。
- **尚未真机验证**：目标设备上原生三键叠层是否完全隐藏、是否还有重复图标残留；
  应用背景是否填满整个窗口且无原生边框；在没有应用内拖动条/窗口按钮的情况下，
  F11、边缘缩放和系统任务栏窗口操作是否仍可用。

### 右侧只保留原生标题按钮（0.1.19）

- **用户澄清**：用户给出三个原生窗口按钮截图，要求“Strictly include the native
  windows buttons on the right hand side, that's it.” 0.1.18 把原生标题栏和原生三键
  一起隐藏了。本版只恢复这些原生按钮，不恢复任何自绘窗口栏/导航。
- **原生设置**：`EntryAbility.applyImmersiveWindowLayout` 保持
  `setWindowDecorVisible(false)` 与透明窗口容器/背景，并把 `loadContent` 后的标题按钮
  调用改成 `setWindowTitleButtonVisible(true, true, true)`。无边框内容背景仍覆盖
  整个窗口。F11 进入/退出路径改用
  `BrowserPage.applyBorderlessWindowChrome(win, showTitleButtons)`（由 0.1.18 辅助
  函数改名）：`false` 在沉浸 F11 时隐藏三键；`true` 在退出和 `recover()` /
  `maximize(EXIT_IMMERSIVE)` 后恢复。
- **避免重叠**：隐藏装饰后，原生标题按钮会下沉到页面区域。
  `EntryAbility.persistTitleButtonRect()` 调用 `mainWin.getTitleButtonRect()` 并把
  其 `top`、`height` 发布到 `AppStorage('zenTitleButtonTop')` 与
  `AppStorage('zenTitleButtonHeight')`：显示按钮后立即调用一次，250ms 后再调用一次，
  并在 `windowSizeChange`、`windowStatusChange` 监听中刷新。`BrowserPage` 用
  `@StorageProp` 读取，把非全屏主内容 Column 的 `top` padding 设为
  `Math.max(10, titleButtonTop + titleButtonHeight + 8)`；侧栏保持全高，三键只占右侧
  空间。F11 全屏时顶部 padding 回到 0。没有新增 `windowBar`、应用标题、拖动处理、
  自绘按钮或模糊层；模糊数量仍为 8。
- **验证**：干净构建 `BUILD SUCCESSFUL in 32 s 937 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.19 / 119。源码/HAP 含 `setWindowTitleButtonVisible(true)`（EntryAbility 与
  F11 辅助函数）、`getTitleButtonRect`、`zenTitleButtonTop`、
  `zenTitleButtonHeight`、`setWindowDecorVisible(false)`；不含 `windowBar`、
  `windowControlButton`、`windowMaximizeButton`、`startMoving`、
  `zenWindowMaximized`。无新增权限。
- **尚未真机验证**：原生三键是否准确显示在右侧且是唯一可见的窗口控件；在最大化、
  缩放、F11 前后 `getTitleButtonRect()` 的返回值是否有效；为按钮预留的顶部留白
  是否视觉正确（工具栏不被遮挡/裁切，也没有多余空带）；玻璃背景上的按钮对比度；
  以及隐藏装饰后窗口边缘缩放/系统任务栏操作是否仍可用。

### 紧凑模式网页左右留白对称（0.1.20）

- **用户截图与诊断**：用户给出的紧凑模式截图（无侧栏/工具栏，左上角有紧凑把手）
  中，2508px 宽源图的网页白色区域从 x≈1 到 x≈2490，即左侧无留白、右侧约 18px
  （10vp）。`BrowserPage` 主列 `.padding` 的 left 原为
  `(!compactMode && !fullscreenUi) ? ZEN_SIDEBAR_WIDTH + 8 : 0`，而 right 为
  `fullscreenUi ? 0 : 10`，所以紧凑模式是左 0 / 右 10。普通模式本就为 252vp 侧栏
  + 8vp 间隙偏移，F11 全出血。
- **修复**：left 改为
  `fullscreenUi ? 0 : (compactMode ? 10 : ZEN_SIDEBAR_WIDTH + 8)`。紧凑模式（包括
  侧栏浮层暂时打开时）左右均为 10vp；普通和 F11 行为不变。未改其他布局代码。
- **验证**：干净构建 `BUILD SUCCESSFUL in 50 s 834 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.20 / 120。**尚未真机验证**：安装 0.1.20 后的紧凑模式截图、侧栏浮层开合的
  布局，以及目标 DPI 下圆角/留白的对称观感。

### 窗口边框留白的磨砂玻璃（0.1.21）

- **用户要求与参考**：用户给出两张截图：紧凑侧栏/菜单已呈磨砂模糊，以及紧凑主界面
  中 10vp 留白和顶部原生按钮区域显示未模糊的桌面壁纸/渐变，要求也把菜单那种磨砂
  用到这些留白边框。
- **实现**：`BrowserPage.build` 中，在回退底图之后、主内容 Column 之前，当
  `!fullscreenUi` 时渲染一个整窗透明 `Row`：
  `.width('100%').height('100%').backgroundColor(Color.Transparent)
  .backdropBlur(this.appForeground && this.windowActive ? 30 : 0)
  .hitTestBehavior(HitTestMode.None)
  .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`。
  它位于不透明网页和其他玻璃表面之下，因此只影响透明窗口边框/留白（以及 chrome
  后方的背景）；不添加色调，让用户要求的壁纸渐变仍可透出。F11 全屏时不渲染，
  后台或窗口失焦时半径降为 0。
- **取舍**：这重新引入了 0.1.16 为续航移除的整窗模糊层。它和现有 8 个表面模糊
  一样受前台/窗口活跃门控并跳过全屏；源码现有 9 处 `.backdropBlur`（留白整窗 30 +
  侧栏 30、工具栏 24、把手 20、建议 26、菜单 32、查找 20、状态 18、缩放 22）。
  GPU 成本需真机确认。
- **跨窗口限制**：ArkUI `backdropBlur` 只采样当前窗口内组件后方的视觉内容。侧栏/
  菜单截图模糊的是窗口内网页内容；新的根层能否透过透明主窗口采样 OS 桌面壁纸，
  取决于渲染器/合成器，尚未验证。若目标合成器不把桌面暴露给 ArkUI 背景采样，
  边框仍只是原有壁纸渐变；当前安装的 SDK 没有公开的窗口级模糊 API。
- **验证**：干净构建 `BUILD SUCCESSFUL in 38 s 541 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.21 / 121。源码有新增的门控整窗 backdropBlur Row（共 9 处）；编译 HAP 含
  `backdropBlur`，`backgroundBlurStyle`/`backgroundEffect` 为 0，并保留无边框原生
  标题按钮标记。**尚未真机验证**：留白处壁纸是否实际被模糊、F11 隐藏与失焦时
  半径归零、无额外色调的可读性以及额外的 GPU 开销。

### 移除盖住透明留白的环境渐变回退（0.1.22）

- **用户反馈**：0.1.21 之后用户说渐变盖住了透明磨砂留白，要求去掉渐变。
- **原因**：边框看到的渐变并非桌面壁纸，而是烘焙的 1600×1000
  `zen_ambient.jpg` 回退图。对上一张截图边框像素取样与底图匹配（如左上
  `(109,64,47)` 对底图 `(113,66,48)`，顶部中央 `(51,57,82)` 对
  `(52,58,84)`）。当 `@StorageProp zenWindowTransparent` 为 false 时该图就会显示：
  `onWindowStageCreate` 先置 false，`applyWindowTransparency` 只有在
  `setWindowBackgroundColor('#00000000')` 与
  `setWindowContainerColor('#00000000', '#00000000')` 都成功后才置 true；若可选的
  容器着色调用抛异常，共用 catch 会把状态设回 false，不透明环境图就盖住实时透明
  窗口及其模糊。具体是哪个可选调用抛错需设备日志确认；图与状态关系由源码和截图
  可证。
- **修复**：删除 `BrowserPage` 的
  `if (!this.windowTransparent) Image(zen_ambient.jpg)...` 回退及
  `@StorageProp('zenWindowTransparent')` 字段，根 Column 背景始终
  `Color.Transparent`；删除
  `entry/src/main/resources/base/media/zen_ambient.jpg`。EntryAbility 中
  `zenWindowTransparent` 的初始化/赋值全部移除。`applyWindowTransparency` 现在先
  清透明窗口背景，再把 `setWindowContainerColor` 放进独立的嵌套 try/catch；可选
  容器调用失败只记日志，不再关闭实时透明或触发渐变覆盖。若背景清透明调用本身
  失败，按用户要求已无回退图，窗口保持平台默认背景，仍需真机确认。
- **验证**：干净构建 `BUILD SUCCESSFUL in 30 s 857 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.22 / 122。HAP 无 `zen_ambient` 条目；编译 `ets/modules.abc` 无
  `zen_ambient`/`windowTransparent`/`zenWindowTransparent` 字符串，仍含
  `setWindowContainerColor`（2）、`setWindowTitleButtonVisible`（2）和
  `backdropBlur`。源码仍为 9 处 `.backdropBlur`，无环境图/透明状态引用。无新增
  权限或 native 代码。**尚未真机验证**：留白现在是否显示真实桌面壁纸而非平台纯色
  背景、留白模糊是否实际可见，以及失败的调用是否确实是可选的容器着色。

### 为什么 chrome 仍为实心：窗口容器颜色仍不透明（0.1.23）

- **用户报告**：0.1.22 之后 chrome 仍是深灰实心，未出现桌面磨砂；用户要求排查为何
  没有磨砂效果。
- **截图证据**：2125×1462 截图的边框像素基本是均匀灰色——(300,45)=(50,50,50)、
  (1000,45)=(51,51,51)、(30,700)=(51,51,51)、(2100,450)=(50,50,50)。这既不是已
  删除的 `zen_ambient` 渐变，也不是被模糊的桌面，而是透明 ArkUI 内容后方的平台
  窗口容器。环境图移除已生效（HAP 无 ambient 条目/标记），剩余实色层在 ArkUI 根
  Stack 之外。
- **代码中的根因**：`EntryAbility.applyWindowTransparency` 调用了
  `setWindowContainerColor('#00000000', '#00000000')`。官方 API 契约说明
  `activeColor` 是焦点态容器色、`inactiveColor` 是非焦点态容器色，且
  **“The opacity is fixed at 'FF'”**（非焦点透明度固定 FF）。官方示例为 active
  `'#00000000'`、inactive `'#FF000000'`。给非焦点态传透明色不是受支持的透明窗口
  设置，容器保持实色。此前该可选调用的异常用 `JSON.stringify(error)` 记录，也会
  丢失 `BusinessError.code`/`message`（这些属性不可枚举）。
- **修复**：在 `loadContent` 之后调用
  `mainWin.setWindowContainerColor('#00000000', '#FF1A1A1A')`（焦点态透明、非焦点态
  不透明深色；满足 alpha 必须 FF 的要求）。两个 catch 均改为 cast 到
  `BusinessError`，用 `%{public}d/%{public}s` 记录 `code` 与 `message`，若仍失败可
  诊断。`setWindowBackgroundColor('#00000000')` 仍在前执行。预期 OS 行为：焦点
  窗口容器透明；切到其他窗口后变为不透明深色，因为平台不允许非焦点主窗口容器
  透明。此时截图看到实色深灰是正常的。
- **次要发现——真正的桌面模糊**：普通应用此处唯一可用的模糊 API 是组件级
  `.backdropBlur()`。官方《控制窗口外观》指南说明窗口级内容/背景模糊
  （`setBlur`/`setBackdropBlur`）仅限系统窗口、全局悬浮窗和对话框。当前安装的
  API-26 `@ohos.window` 声明也没有面向普通应用的公开 `setBackdropBlur`、
  `setBackdropBlurStyle` 或 `setWindowBackgroundBlur`（全 SDK 搜索无匹配）。
  ArkUI `backdropBlur` 文档定义为采样组件后方视觉内容；它能否透过完全透明的顶层
  窗口采样桌面并无保证，且无法在无设备时确认。等焦点容器真正透明后，才可验证保留
  的根 `backdropBlur(30)` 层是否模糊壁纸或只采样窗口内内容。若只能采样窗口内内容，
  公开 API 无法实现真正的桌面磨砂边框；半透明染色只是仿毛玻璃、不是模糊，故未
  添加。
- **验证**：干净构建 `BUILD SUCCESSFUL in 36 s 663 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.23 / 123；编译 HAP 含 `FF1A1A1A`、两个 `00000000` 相关字符串和
  `setWindowContainerColor`（2）。无新增权限/native 代码。**尚未真机验证**：焦点
  容器现在是否透明并露出桌面、根 backdropBlur 是否采样桌面、截图是否在非焦点时
  截取，以及日志中是否还有 BusinessError code。

### 带真实 opener 的网页 `window.open` 登录弹窗（0.1.24）

- **用户反馈/截图**：用户要求为网页账户登录增加弹窗；SoundCloud 的 “Create an
  account or sign in” 对话框显示红色 “Please enable popup windows and try again.”
- **移植中的原因**：geckoview.js 的 `ohosInstallNewTabHooks()` 把每个页面的
  `window.open` 替换成 chrome 导出的函数：它调用 `ohosOpenNewTab(url)` 并
  **返回 `null`**。SoundCloud 的弹窗检测正确地把它当成被拦截。仅打开普通新标签
  还会丢失 OAuth 回调依赖的 WindowProxy/opener 关系，回调页无法通过
  `window.opener.postMessage()` 回传，也无法 `window.close()`。
- **改走原生路径**：未改写的页面 `window.open` 会到达 `nsWindowWatcher` →
  `nsContentTreeOwner::ProvideWindow` →
  `GeckoViewNavigation.createContentWindow(aUri, aOpenWindowInfo, aWhere, ...)`。
  GeckoView 原路径发 `GeckoView:OnNewSession`；移植的 C++ 拦截会开第二个 Gecko
  顶层窗口，而 OHOS 单 surface 移植中它没有 EGL surface，无法显示。
- **写入 omni.ja 的 chrome JS 补丁**：
  - 从 `ohosInstallNewTabHooks` 删除
    `const openImpl ... ww.open = Cu.exportFunction(...)` 覆写。target=_blank
    的锚点点击拦截及 `__opentab__` 普通新标签路径不变。
  - 扩展 `TabManager.createBrowserForSession(aSessionId, aInitialUrl, aOpenWindowInfo)`
    在 `ModuleManager.init` append `<browser>` 之前设置
    `browser.openWindowInfo = aOpenWindowInfo`（创建 browsing context 时必须已知
    opener）。
  - 新增 `TabManager.createPopupForContentWindow(aOpenWindowInfo, aUri)`：从
    1,000,000 起分配弹窗 engine id（避开 ArkTS `nextEngineIndex` 范围），创建带
    opener 信息的后台标签 browser，标记 `browser.__ohosPopupId`，并发送
    `airweb-tab-state` `{session:"__popup__", url:JSON({id,url})}`。
  - `GeckoViewNavigation.createContentWindow` 在存在 `aOpenWindowInfo`、新标签
    `where` 与 `this.window.TabManager` 时直接返回新 browser 的
    `browsingContext`。之后 `nsWindowWatcher` 执行正常的 opener 检查、设置名称并
    加载 URI，所以请求页面得到真正的 WindowProxy（带 `opener`），不再是 null。
  - `ohosInstallNewTabHooks` 为弹窗标签安装专用的 `window.close()` 替身，发送
    `{session:"__popupclose__", url:JSON({id})}`，避免未跟踪的标签上下文自行关闭。
- **ArkTS 集成（BrowserPage）**：新增 `WebPopupInfo`、`popupOpenerByEngine`，并在
  `onGeckoTitleChanged` 增加 `__popup__`/`__popupclose__` 分支。`adoptWebPopup`
  创建标签模型，绑定**已存在**的弹窗 engine id（不再次 `createSession`），切换过去
  并开始加载看门狗；`closeWebPopup` 若原 opener 标签仍在则切回它，再关闭弹窗标签
  及其 Gecko session。opener 取收到 `__popup__` 事件时的活动标签。
- **架构限制**：本移植只有一个 EGL surface，所以这里的弹窗是同一 Gecko/ArkUI 窗口
  内的新标签，不是独立浮动的 OS 窗口；它具备真正的 WindowProxy/opener，也参加
  标签栏和会话持久化。独立顶层 OS 弹窗窗口仍受单 surface 设计限制。
- **验证**：干净构建 `BUILD SUCCESSFUL in 24 s 337 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.24 / 124。两个被改 JS 文件通过 `node --check`。构建 HSP 中唯一
  `resources/rawfile/omni.ja` 为 65,454,896 字节，SHA-256
  `39807588610b8f68fa7bc5aa747686ed0b0a6e39a5c6a6eda9d53ad2645099ca`；从
  HAP/HSP 提取核对过它含 `createPopupForContentWindow`、GeckoViewNavigation 钩子、
  `__popup__`/`__popupclose__` 事件，且不含 `const openImpl` 覆写。
  `engine/patches/zen-ohos-web-popup-0.1.24.patch` 记录了此 omni.ja 改动。无新增
  权限，native 二进制未改。
- **尚未真机验证**：SoundCloud OAuth（Google/Facebook/Apple）能否打开并在弹窗标签
  渲染提供方页面；`nsWindowWatcher` 是否能接受同窗口标签的 BC/opener（不走第二窗口
  路径）；`opener.postMessage` 实际送达；`window.close()` 后是否切回 opener；多步
  重定向/COOP 交互；以及普通 target=_blank/新标签是否不受影响。

### 为什么 0.1.24 仍卡在 Gecko：弹窗位置与拦截 prefs（0.1.25）

- **用户反馈**：SoundCloud 登录对话框仍显示 “Please enable popup windows and try
  again.”，点击后卡在 Gecko。
- **主因**：打包的 GeckoView 默认将 `browser.link.open_newwindow` 设为 **1**
  （`defaults/pref/00-geckoview-prefs.js:40`，即
  `nsIBrowserDOMWindow.OPEN_CURRENTWINDOW`）。0.1.24 的
  `GeckoViewNavigation.createContentWindow` 分支受 `#isNewTab(aWhere)` 门控
  （OPEN_NEWTAB/BACKGROUND/FOREGROUND/NEWWINDOW），不处理 OPEN_CURRENTWINDOW。
  因此默认值 1 下 `window.open` 绕过新标签弹窗路径，落入旧的 GeckoView
  OnNewSession/第二窗口逻辑——在单 surface 移植上无法显示且可能卡住。
  `nsContentTreeOwner::ProvideWindow` 也只在 where 不是 OPEN_CURRENTWINDOW 时才把
  `windowIsNew` 设为 true，所以也不符合 0.1.24 预期的同窗口标签路径。
- **次级拦截**：GeckoView 还默认 `dom.disable_open_during_load = true`。原生
  `window.open` 受此弹窗拦截器约束；若合成的 XComponent 点击没有被识别为用户激活，
  `window.open` 会在进入新标签分支前返回 null。
- **修复**：Gecko 启动前在 profile user.js 写入
  `user_pref("browser.link.open_newwindow", 3);`（3 = OPEN_NEWTAB），并在延迟 prefs
  块中用相同的整型值运行。随包 `libgeckoview.so` 已导出 `setIntPref`，但仓库的
  `index.d.ts` 与 GeckoViewBoot 门面未暴露；现已补上 `setIntPref(name, value)`。
- **设置开关**：SettingsRepository 新增 key `browser.content.popupWindows`
  （默认 **true**），含 `isPopupWindowsEnabled()`/`setPopupWindowsEnabled()`，并加入
  导出快照。SettingsView 在 Content 区新增 “Allow pop-up windows” 开关
  （`popupWindowsEnabled`、回调 `onTogglePopupWindows`）。BrowserPage 在 bootstrap
  读取它，在引擎启动后和切换时调用 `applyPopupPrefs()`：
  `dom.disable_open_during_load = !popupWindowsEnabled`，并用 setIntPref 设
  `browser.link.open_newwindow = 3`。EntryAbility 在写 user.js 前读取同一
  SettingsRepository，按持久化值写入 `dom.disable_open_during_load` 的 true/false。
  默认开启应允许 OAuth 弹窗通过拦截；关闭则恢复拦截。
- **UI 语义**：弹窗仍是同一 Gecko surface 内的新标签（0.1.24 的 GeckoViewNavigation +
  ArkTS `__popup__` 流程）。设置行将其描述为 "windowed tab"，因为单 surface 架构
  不支持独立浮动 OS 窗口。
- **验证**：干净构建 `BUILD SUCCESSFUL in 20 s 921 ms`；上一次 hvigor 互斥锁崩溃后
  重试，71/71 个任务。CodeLinter 退出码 0，`Defects: 13; Errors: 0; Warns: 13;
  Suggestions: 0`。HAP 元数据为 0.1.25 / 125。HAP 字符串含 `POPUP_WINDOWS`、
  `popupWindowsEnabled`、`applyPopupPrefs`、`link.open_newwindow`、
  `disable_open_during_load`、`setIntPref`。HSP 的 omni.ja 哈希与 0.1.24 相同
  （`39807588610b8f68fa7bc5aa747686ed0b0a6e39a5c6a6eda9d53ad2645099ca`），仍含
  弹窗标签钩子、无返回 null 的 window.open 覆写。前一次 C++ 编译重编了
  libgeckoview；HSP 大小变为 295,634,138。本版本未改 JS 文件。
- **尚未真机验证**：默认 prefs 是否在首次 window.open 前被读取；设备上 setIntPref
  是否生效；开关持久化及无需重启生效；OAuth 是否完成；拦截开启时用户激活是否本来
  就足以放行；以及是否还有其它 GeckoView pref 会阻断 OPEN_NEWTAB 路径。

### 真正的浮动 OS 登录子窗口（0.1.26）

- **用户要求**：在说明单 surface 架构限制后，用户明确要求实现独立浮动的 OS 窗口。
- **不新增第二个 Gecko 引擎的机制**：移植只有一个 EGL 渲染器，但 OHOS 原生窗口
  指针是进程级的（`OHOS_GetNativeWindow()` / `GeckoBridge_SetNativeWindow()`），且
  移植 v243 会在指针变化时让缓存的 EGLSurface 失效，使
  `RenderCompositorEGL::BeginFrame` 销毁并在新窗口上懒建 surface。真实 OS 子窗口
  里第二个使用 `libraryname: 'geckoxcomp'` 的 XComponent 会走同一个
  `OnSurfaceCreated` 路径，因此可在不创建第二个 Gecko 引擎的情况下把渲染器重绑到
  弹窗窗口。
- **新页面/路由**：新增 `entry/src/main/ets/pages/GeckoPopupPage.ets`（`@Entry`），
  并在 `main_pages.json` 注册 `pages/GeckoPopupPage`。页面渲染
  `GeckoSurface`，参数 `surfaceElementId: 'gecko-popup-surface'`、
  `showPlaceholder: false`。`GeckoSurface` 新增 `@Prop surfaceElementId`
  （默认 `'gecko-surface'`）并传给 XComponent id。
- **打开真实 OS 窗口（BrowserPage）**：
  - `adoptWebPopup` 现在用 `activate=false` 创建隐藏标签，加入 `popupTabIds`，记录
    opener 标签/engine，绑定 Gecko 弹窗 session，并调用
    `openFloatingPopupWindow(engineIndex)`。它**不会**把主 surface 切去弹窗，也不
    把弹窗设为活动标签。
  - `openFloatingPopupWindow` 用 `getLastWindow(context)` 取主 Window，读
    `getWindowProperties().windowRect`，在 rect 内将尺寸限制在 360–640 × 440–820 px
    并居中，调用 `mainWin.createSubWindowWithOptions('zen-web-popup', options)`：
    `title: 'Sign in'`、`decorEnabled: true`、`isModal: false` 及计算出的
    `windowRect`。订阅 `windowEvent == WindowEventType.WINDOW_DESTROYED`，随后
    `setUIContent('pages/GeckoPopupPage')`、`showWindow()`。
  - 延迟 250ms（让弹窗 XComponent 跑 OnSurfaceCreated 并取得进程级原生窗口指针）
    后调用 `GeckoViewBoot.switchToSession(popupEngine)` 与 `forceRepaint()`。
    失败时销毁子窗口并 finalize。
  - 设置说明文字改为“Open account sign-in pop-ups in a separate floating window”。
- **关闭/恢复**：弹窗 `window.close()` 仍走 0.1.24 的替身并发送 `__popupclose__`；
  `closeWebPopup` 现在调用子窗口 `destroyWindow()`，80ms 后 finalize。系统关闭按钮
  触发 `WINDOW_DESTROYED`，同样调用 `finalizeWebPopupWindow()`（由
  `popupFinalizeInProgress` 防重入）。Finalize 会把 Gecko 切回记录的 opener engine，
  关闭弹窗 Gecko session 与隐藏标签、清理映射，并递增 `popupSurfaceGeneration`。
  构建根据该奇偶值在两个 GeckoSurface 分支（`gecko-main-surface-a` / `-b`）间切换，
  使旧 XComponent 销毁、新的主 XComponent OnSurfaceCreated 重新把全局原生窗口
  指针指向主窗口；180ms 后强制重绘。隐藏弹窗标签在 `syncTabs` 中跳过，
  `popupWindowOpen` 期间暂停会话持久化。
- **仍是一个 Gecko 引擎**：弹窗是真正独立、带原生装饰的 OS 窗口和独立 Gecko
  session，但共享进程级 EGL 渲染器/原生窗口指针（在两个 XComponent 间重绑），
  不是第二个独立 Gecko 实例。
- **验证**：干净构建 `BUILD SUCCESSFUL in 30 s 167 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.26 / 126；HAP 含 `GeckoPopupPage` 标记、`createSubWindowWithOptions`、
  `popupSurfaceGeneration`、`finalizeWebPopupWindow` 及 profile 页面路由。HSP 与
  0.1.25 相同（相同 omni.ja 弹窗 JS，295,634,138 字节）。无新增 native 代码/
  权限/二进制。
- **尚未真机验证（关键）**：第二个 XComponent 的 OnSurfaceCreated 是否真能把运行中
  的渲染器重绑到浮动窗口，EGLSurface 重建后是否能在其中绘制且不黑屏/崩溃；主窗口
  在 surface 被替换期间是否存活、重挂后能否正确重绑；WindowEvent 与 XComponent
  OnSurfaceDestroyed 的先后顺序；弹窗 XComponent 的输入/IME/滚轮路由；子窗口的显示
  位置和装饰行为；跨隐藏标签的 OAuth postMessage/window.close；以及关闭子窗口后
  主窗口是否会空白。

### Control Panel 夺焦时 chrome 磨砂变成透明（0.1.27）

- **用户反馈/录屏**：在 HarmonyOS PC 上应用失焦并使用系统 Control Panel 时，
  chrome 磨砂玻璃变成普通透明，界面显得混乱。这是焦点/可见性门控的 bug。
- **原因**：9 处 `.backdropBlur(...)` 全部用
  `this.appForeground && this.windowActive ? radius : 0` 门控。打开 Control Panel
  或聚焦到另一个窗口会发送 `windowEvent = WINDOW_INACTIVE`，使
  `zenWindowActive=false`；若 ability 同时进入后台，`zenAppForeground` 也为 false。
  任一情况都会把所有半径设为 0，而半透明 RGBA 染色仍在，于是侧栏、工具栏、紧凑
  把手、搜索建议、右键菜单、查找栏、状态胶囊、缩放条和整窗留白呈现为透明而不是
  磨砂。
- **修复**：EntryAbility 新增维护 `AppStorage('zenWindowVisible')`：`onCreate`
  初始化为 true；`WINDOW_SHOWN` / `WINDOW_ACTIVE` 和 `onForeground` 设为 true；
  `WINDOW_HIDDEN` / `WINDOW_DESTROYED` 和 `onWindowStageDestroy` 设为 false。
  `WINDOW_INACTIVE` 与 `onBackground` 不清除它。`zenWindowActive` 和
  `zenAppForeground` 保留作其它状态，但不再门控模糊。
- **UI 改动**：`BrowserPage`、`ZenToolbar`、`ZenSidebar` 均声明
  `@StorageProp('zenWindowVisible') private windowVisible`，所有模糊门控改为
  `this.windowVisible ? radius : 0`（侧栏 30、工具栏 24、把手 20、建议 26、
  菜单 32、查找 20、状态 18、缩放 22、整窗留白 30）。打开 Control Panel 或点击
  其它窗口时 9 处模糊保持开启；窗口最小化/隐藏/销毁时关闭；通过
  `WINDOW_SHOWN` / `onForeground` 返回时恢复。
- **仍存在的视觉注意点**：失焦主窗口容器仍因系统固定非焦点 alpha 为 FF 而显示
  不透明 `#FF1A1A1A`（0.1.23）；chrome 磨砂现在会保留在它上方，保持可读。后台网页
  动画暂停/存储守护停止仍跟随 `zenAppForeground`；可见窗口失焦时模糊继续运行是
  有意接受的小幅续航取舍。
- **验证**：干净构建 `BUILD SUCCESSFUL in 24 s 982 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.27 / 127。HAP 含 `zenWindowVisible`、`windowVisible`；源码无残留
  `this.appForeground && this.windowActive ?` 模糊门控，9 处均为
  `this.windowVisible ?`。HSP 与 0.1.26 相同（相同 omni.ja/引擎；295,634,138 字节）。
- **尚未真机验证**：HarmonyOS PC 的 Control Panel 是否确实只发 `WINDOW_INACTIVE`
  （而非 `WINDOW_HIDDEN`），新增状态能否在打开期间保持所有 chrome 磨砂；Control
  Panel 是否在 `onBackground` 同时触发但不改可见性；返回/最小化时切换是否正确；
  以及可见但失焦时继续模糊的续航影响。

### ArkWeb 登录弹窗与 OAuth 回调桥（0.1.28）

- **用户需求**：选择 Google 等账号提供方后，需要一个 Chromium/ArkWeb 风格的登录弹窗
  WebView；Gecko 版 Zen Browser 缺少它。本版取代 0.1.26 的“第二个 Gecko surface”
  尝试：弹窗改由 ArkWeb 的 `Web` 组件显示。
- **Gecko 内容侧替身（omni.ja 中的 geckoview.js）**：页面加载时
  `ohosInstallNewTabHooks` 安装页面可见的 `window.open` 覆写
  （`__ohosArkOpenHooked`）。它生成 `ark_<time>_<seq>` id，发布
  `airweb-tab-state` 的 `__arkpopup__` session（`{id,url}`），返回用
  `Cu.cloneInto({...}, wwo, {cloneFunctions:true})` 创建到页面 compartment 的
  WindowProxy 风格 stub（`closed:false`、`focus`、`blur`、`close`、`postMessage`）。
  模块级 `ohosArkPopups` Map 按 id 保存 opener window 与 stub。
- **Chrome bridge 新增**：`OHOSChromeBridge.call` 支持
  `deliverArkPopupMessage`（把 JSON 解析后的 data 通过
  `entry.win.postMessage(data, '*')` 发回 opener）和 `markArkPopupClosed`
  （设置 `entry.stub.closed = true` 并删除 Map 条目）。
- **ArkTS 处理（BrowserPage）**：新增 `__arkpopup__` 分支调用 `openArkPopup`：
  解析 `ArkPopupInfo {id:string,url:string}`，把 `zenPopupId` / `zenPopupUrl` 写入
  AppStorage，再调用 `openArkLoginWindow`。它用
  `createSubWindowWithOptions('zen-ark-login', options)` 创建标题 “Sign in”、
  `decorEnabled:true`、`isModal:false`、居中的 420–760 × 500–900 px（按主窗口
  裁剪）子窗口，`setUIContent('pages/WebLoginPopupPage')` 后 `showWindow()`。
  主 Gecko 的标签/session/surface 不切换也不重挂。WINDOW_DESTROYED 调用
  `finalizeArkLoginWindow`（清状态并 `markArkPopupClosed`）。此路径没有隐藏弹窗
  标签，也不增加 Gecko surface generation。
- **新的 ArkWeb 页面（WebLoginPopupPage.ets）**：已在 `main_pages.json` 注册。它渲染
  `Web({src: popupUrl, controller})`，使用 `javaScriptAccess(true)`、
  `domStorageAccess(true)`、`.javaScriptProxy({object: bridge,
  name:'zenPopupBridge', methodList:['postMessage','close']})` 及
  `.javaScriptOnDocumentStart([{script: OPENER_SHIM, scriptRules:['*']}])`，并在
  `onPageBegin` 再次运行 shim。Shim 定义假 `window.opener`：其
  `postMessage(data,targetOrigin)` 调用
  `zenPopupBridge.postMessage(JSON.stringify(data), targetOrigin, origin)`；覆写
  `window.close` 调 `bridge.close()`；把 `window.open(url)` 改为同窗口导航。
  ArkWeb bridge `postMessage` 调
  `GeckoViewBoot.chromeJSCall('deliverArkPopupMessage', ...)`；bridge `close`
  通过 `window.findWindow('zen-ark-login')` 销毁子窗口，随后 WINDOW_DESTROYED
  触发 finalize。
- **旧路径**：0.1.24/0.1.26 的 `__popup__`/`adoptWebPopup` + GeckoPopupPage
  XComponent 重绑、0.1.25 的弹窗 prefs/设置仍保留；但正常内容页的 `window.open`
  现由 ArkWeb shim 先行拦截，不进入 GeckoViewNavigation。target=_blank 锚点拦截
  不变。
- **验证**：干净构建 `BUILD SUCCESSFUL in 34 s 988 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.28 / 128；HAP 字符串含 `WebLoginPopupPage`、`zenPopupBridge`、
  `deliverArkPopupMessage`、`markArkPopupClosed`、`__arkpopup__`；路由
  `pages/WebLoginPopupPage` 已注册。HSP 增大到 295,636,778 字节；其 rawfile
  omni.ja 为 65,457,536 字节，SHA-256
  `4847923735ff1ded5d6a049ee935d1d16f7d86bdf100e800d6c71e405dcd2f85`，包含
  `ohosArkPopupSeq`、`deliverArkPopupMessage` 与 wwo.open 覆写。补丁差异记录在
  `engine/patches/zen-ohos-arkpopup-0.1.28.patch`。
- **尚未真机验证（关键）**：ArkWeb 是否能在此设备/API 镜像的子窗口中加载；
  `Cu.cloneInto` 的 WindowProxy stub 能否被 SoundCloud 等 OAuth 页面接受；
  provider 验证码/会话输入在 ArkWeb 中是否正常；回调页的 `opener.postMessage`
  是否能被 Gecko opener 接受（现在通过 `window.postMessage`，origin 是 opener
  origin，`event.source` 不是 stub）；`window.close` 的 findWindow 是否只找到
  登录窗；ArkWeb 中设置的 cookies/session 是否需要同步回 Gecko；Google 是否拒绝
  Embedded WebView 登录；其它 `window.open`（about:blank、打印、分享）是否回归。
  无设备测试（hdc shell ECONNREFUSED、Computer Use 被拒）。

### 为什么 ArkWeb 登录弹窗仍不出现（0.1.29）

- **用户反馈**："Still not doing it here, why, investigate" 并附新录屏。录屏中点击
  “Continue with Google”后，SoundCloud 登录弹窗仍在，没有出现独立 Sign in 窗口或
  ArkWeb 内容。对这条新路径而言，先前解释的 single Gecko surface 不是阻塞点。
- **在源码中定位根因（不是 ArkWeb 加载失败）**：`EntryAbility.ets` 注册的
  `onTitle(title, url, session)` 只在
  `title.length > 0 || session === '__opentab__' || session === '__scroll__'` 时把
  事件中继到 `geckoTitleEvent`。新的 `window.open` shim 发送
  `airweb-tab-state`：
  `{session: "__arkpopup__", title: "", url: JSON.stringify({id,url})}`，其中 title
  为空，因此事件在 EntryAbility 就被丢掉。BrowserPage 的 `__arkpopup__` 分支
  （`openArkPopup` → 创建 `zen-ark-login` 子窗口 → `WebLoginPopupPage`）从未执行。
  同样的零 title 过滤也丢掉了 0.1.24 的 `__popup__` / `__popupclose__`，这就解释
  了那条路径为什么也从未生效；它们同样发送 `title: ""`。
- **修复**：onTitle 过滤现在也会转发
  `session === '__arkpopup__' || session === '__popup__' || session === '__popupclose__'`
  （并带说明注释）。未改 JavaScript 或 ArkWeb 页面。所有 title 为空的弹窗控制事件
  现在都会到达 BrowserPage 的 watcher；ArkWeb 对话框代码仍与 0.1.28 相同。
- **验证**：干净构建 `BUILD SUCCESSFUL in 33 s 15 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.29 / 129。HAP 5,074,119 字节，含 `__arkpopup__` 等控制 session 字符串；
  EntryAbility 源码与 sanitized 构建一致。HSP 295,636,778 字节，大小与 0.1.28 相同
  （同一 omni.ja 弹窗 JS，哈希
  `4847923735ff1ded5d6a049ee935d1d16f7d86bdf100e800d6c71e405dcd2f85`，重建后的
  压缩包哈希不同）。
- **修复中继后仍需真机验证**：子窗口现在能否打开、ArkWeb 能否加载提供方页面、
  OAuth 回调能否到达 Gecko opener 并完成登录；以及 0.1.28 的未知项
  （Cu.cloneInto stub、postMessage source/origin、cookies、嵌入式 WebView 政策）。
  onTitle 中继过滤是第一个已证实的 blocker；在真机确认前不声称 ArkWeb 登录已经完全
  可用。

### ArkWeb 登录窗始终空白：登录模态在 iframe 内（0.1.30）

- **新录屏**：0.1.29 之后点击 Continue with Google 已经能弹出一个带装饰的
  “Sign in” 窗口，但内容是纯白；用户要求 Google 按钮接到带移动账号界面的
  Sign in 对话框。
- **在录屏 + SoundCloud 页面中定位根因**：SoundCloud 的 “Create an account or
  sign in” 模态框实际渲染在跨域 iframe
  `https://secure.soundcloud.com/web-auth?...&embedded_in_iframe=true` 中。
  0.1.28 的 ArkWeb `window.open` 替身（最初内联在 `ohosInstallNewTabHooks`，
  后抽成 `ohosArkOpenHookForWindow`）只装在**顶层**
  `browser.contentWindow` 上。iframe 自己的 `window.open` 没有被替换，于是点击
  Google 走 GeckoViewNavigation 的原生路径并发出 `__popup__`。0.1.29 的转发
  过滤修复后，该路径打开了旧的 GeckoPopupPage 子窗口（Gecko surface），不是
  WebLoginPopupPage/ArkWeb；未填充的 surface 与白色空白窗口一致。
- **Gecko chrome JS 修复（omni.ja）**：
  - 抽出 `ohosArkOpenHookForWindow(aWindow)`；创建 Cu.cloneInto WindowProxy stub、
    把 `{win,stub}` 存入 `ohosArkPopups`（现在 `win` 可以是 iframe window）、
    发出同样的 `__arkpopup__ {id,url}`。
  - `ohosArkInstallFrameHooks(topWindow)` 枚举 `topWindow.frames` 并调用替身；
    `ohosInstallNewTabHooks` 在装顶层后调用它。
  - 启动时用 `Services.obs.addObserver(..., "document-element-inserted")` 给新建
    内容文档安装（包括之后才创建的登录 iframe）。chrome window 中还有一个
    400ms 的 `ohosArkStartFramePoll` 兜底：遍历 `TabManager._tabs` 各 browser 的
    frames。每个 window 的 `__ohosArkOpenHooked` 保证幂等。
  - `deliverArkPopupMessage`/`markArkPopupClosed` 不变；现在 Map 保存的是 iframe
    window，postMessage 会回传给调用 window.open 的 iframe。补丁：
    `engine/patches/zen-ohos-arkpopup-frames-0.1.30.patch`。
- **ArkWeb 对话框改动（WebLoginPopupPage.ets）**：
  - `.userAgent(LOGIN_MOBILE_CHROME_UA)`：
    `Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36`
    （没有 WebView 的 "wv" token），让 Google 提供移动账号选择/登录 UI。
  - `EntryAbility.onCreate` 调用一次
    `webview.WebviewController.initializeWebEngine()`（aboutToAppear 里也防御性
    再调一次），避免首次初始化 ArkWeb 引擎时一直白屏。
  - 增加 page-begin/page-end 的 host 日志与 `onErrorReceive` 的错误码/信息日志，
    tag 为 `ZenLogin`；不打印含 token 的 URL，只打印 host。
- **验证**：干净构建 `BUILD SUCCESSFUL in 34 s 361 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.30 / 130；含 `LOGIN_MOBILE_CHROME_UA`、`initializeWebEngine`、
  `onErrorReceive`。HSP 295,638,686 字节；其 rawfile omni.ja 65,459,444 字节，
  SHA-256
  `722bd45516ba0a041878f164b9447a15110ccbae0834b24237344080b6bd9c47`，包含
  `ohosArkOpenHookForWindow`、`document-element-inserted`、
  `ohosArkStartFramePoll`。
- **仍需真机确认**：观察器/轮询是否能在点击 Google 前进入
  secure.soundcloud.com iframe 并替换其 `window.open`；ArkWeb 对话框是否显示
  移动 Google 账号页；Google 是否仍因 embedded user-agent 报“浏览器或应用可能
  不安全”；OAuth 回调的 postMessage source/origin 与 cookie/session 转移仍未
  验证。若仍白屏，用 `ZenLogin` 日志（`login page url length`、`page begin host`、
  `page end host`、load error 的 code/info）判断 WebLoginPopupPage 是否执行以及
  哪个 URL 加载失败。

### iframe 钩子后仍白屏：缺少 popup.location.assign（0.1.31）

- **用户反馈**：装 0.1.30 后在 SoundCloud 点 Continue with Google，Sign in 对话框仍
  是白色。用户同时给出 `https://myaccount.google.com/`，并问点击 Google/Facebook/
  Apple 时的解决方案。
- **在 SoundCloud auth bundle 中确认根因**：在登录 iframe 打开时取到线上
  `https://secure.sndcdn.com/web_auth-155c8dd7226e933816d4.js`，其 provider 流程为：
  先 `o=window.open("about:blank","_blank","width=450px,height=600px")`，等待
  `Promise.all([providerAuth, getAuthSessionValues()])` 完成后执行
  `o && o.location.assign(d)`，其中 d 是生成的 Google/Facebook/Apple OAuth URL。
  0.1.30 的 WindowProxy stub 只有 `closed`、`focus`、`blur`、`close`、
  `postMessage`，没有 `location`；因此 `o.location` 为 undefined，assign 抛错，
  没发生任何导航，WebLoginPopupPage 停在 about:blank——也就是白屏。这解释了
  0.1.30 的 iframe 钩子已生效却仍没有内容。手动 Chrome 检查也确认 Google 按钮
  的 window.open 参数正是 `about:blank`、`_blank`、
  `width=450px,height=600px`，URL 只在异步 continuation 中赋值。
- **修复（0.1.31）**：
  - geckoview.js 的 `baseStub` 现在提供 `location.assign(url)`、
    `location.replace(url)` 和空操作 `reload()`。assign/replace 调
    `sendNavigation`：用 `new URL(target, wwo.location.href).href` 规范化相对
    URL，然后发出 `airweb-tab-state {session:"__arkpopupnav__", title:"",
    url:"{id,url}"}`。
  - EntryAbility 的零 title 中继白名单加入 `__arkpopupnav__`。
  - BrowserPage 在 `navigateArkPopup` 处理 `__arkpopupnav__`：校验 id，更新
    AppStorage `zenPopupUrl`；若初始 `__arkpopup__` 被合并/丢失，则用 provider
    URL 直接补开对话框。
  - WebLoginPopupPage 的 `@StorageProp('zenPopupUrl')` 添加
    `@Watch('onPopupUrlChanged')`；watcher 调 `WebviewController.loadUrl(next)`
    加载 provider URL（对 about:blank 与 last URL 有防抖）。
  - 补丁：`engine/patches/zen-ohos-arkpopup-nav-0.1.31.patch`（34 行）。
- **加载的 URL**：不是硬编码的 `myaccount.google.com`，而是 SoundCloud 异步生成的
  provider 授权 URL（Google 为带 SoundCloud client_id、redirect_uri、PKCE/state 的
  accounts.google.com OAuth 端点）。ArkWeb 用 0.1.30 的移动 Chrome UA 加载它，
  Google 应显示移动账号选择/登录 UI。
- **验证**：干净构建 `BUILD SUCCESSFUL in 39 s 980 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 元数据为
  0.1.31 / 131，5,081,798 字节，SHA-256
  `c8d27ded14b6d786d7dc0c0be388da8f337b803fcb7a0b8126031ea5d3138ee9`；含
  `__arkpopupnav__`、`navigateArkPopup`、`onPopupUrlChanged`。HSP 295,639,435
  字节，SHA-256
  `f820718a285572a1fedbda489f8cae50601284fee49498a5cb81bdd0552cb70a`；rawfile
  omni.ja 65,460,193 字节，SHA-256
  `5996289de1cb2f79a2dba1064ed01b101eab4146ebec3f2ab85b2621eadec101`，含
  `__arkpopupnav__`、`sendNavigation`、`location.assign`。
- **仍需真机确认**：ArkWeb 是否真正加载 provider URL 并显示移动 Google 账号页
  （loadUrl watcher 是新代码）；Google 是否仍拒绝嵌入式 ArkWeb user agent；OAuth
  回调 `window.opener.postMessage` 的 source/origin 与 cookie/session 完成仍
  未验证。若还看不到 provider 页，hilog tag `ZenLogin` 会给出
  `login page url length`、`login navigation url length`、host 与加载错误。

### Facebook/Apple 可登录但 Google 仍白屏（0.1.32）

- **用户反馈**：0.1.31 后 Facebook、Apple 账号登录可用，Google 仍是白色空白 Sign in
  对话框；询问是否需要类似 Gecko/Blink 的引擎方案，并要求加快登录加载。
- **排查**：Facebook、Apple 可用证明 0.1.31 的 location.assign 中继有效。从 SoundCloud
  auth bundle 实时取出 Google 授权 URL（`accounts.google.com/o/oauth2/v2/auth?...`
  `response_type=id_token`、`display=popup`），用我们的 Android Chrome 132 UA 请求
  返回正常 200 页面（`Sign in - Google Accounts`）。在 Chrome（包括全新无痕
  profile、移动 UA 和同样的假 opener/window.open shim）中，该 URL 正常显示 Google
  账号选择/登录表单。所以 URL、重定向、PKCE/state 与中继本身没有问题；差异在 ArkWeb
  的身份/Client Hints 环境，而不是缺少 Gecko 式引擎。
- **修复的 ArkWeb 侧可能原因**：此前对话框只设置了 Web 属性的
  `.userAgent(LOGIN_MOBILE_CHROME_UA)`。ArkWeb SDK 的
  `setUserAgentMetadata(userAgent, metaData)` 用于生成 User-Agent Client Hints，并说明
  UA 必须由 `setCustomUserAgent`、`setAppCustomUserAgent` 或
  `setUserAgentForHosts` 设置。此前 HTTP UA 写着 Android Chrome，但默认
  Sec-CH-UA/platform/mobile/model 元数据仍是 ArkWeb。0.1.32 在启动时调用
  `webview.WebviewController.setUserAgentClientHintsEnabled(true)`，并为登录
  controller 调用 `setCustomUserAgent` + `setUserAgentMetadata`，填入匹配的
  Android Chrome 132 移动端元数据：Google Chrome 132 / Chromium 132 /
  Not_A Brand 24 品牌列表、Pixel 8、Android 14.0.0、mobile=true、arm/64、
  full version 132.0.0.0、wow64=false。UA 字符串也从 Chrome 131 换为 132，与
  HarmonyOS 6 的 ArkWeb M132 对齐。`onControllerAttached` 会在加载前再次应用身份。
- **Google 专属兼容**：注入的假 `window.opener`/`window.open`/`window.close` shim 现在
  对 `google.com`、`*.google.com`、`youtube.com`、`*.youtube.com` 提前 return。Google
  登录页因此是普通 Web 文档，不带自定义 opener；SoundCloud 回调页不是 Google 域名，
  仍能拿到 opener bridge。
- **加快加载**：SoundCloud `initiateProviderAuthFlow` 的初始 `about:blank` 弹窗现在
  只会在 BrowserPage 里把 popup id 置为 pending，并等待 `__arkpopupnav__` 给出
  provider URL；拿到真实 URL 才创建窗口（2.5s 回退），所以第一屏直接是 provider
  页面，不再加载 about:blank 或做二次导航。`openArkPopup`/`navigateArkPopup` 处理
  pending id。JS `sendNavigation` 在 `ohosArkPopups` 已不含该 id（用户关闭对话框）
  时忽略导航，修掉了迟到 location.assign 把窗口重新打开的竞态。补丁：
  `engine/patches/zen-ohos-arkpopup-close-0.1.32.patch`。
- **验证**：干净构建 `BUILD SUCCESSFUL in 34 s 150 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 0.1.32 / 132；
  含 `setUserAgentMetadata`、`UserAgentClientHintsEnabled`、`isGoogleHost`、
  `arkLoginPendingTimer`。HAP 5,089,020 字节，SHA-256
  `fa5a7f3d6f34a39e2ec5d8428a25f3964747b6f662ee797c94ac1e3a8899282a`。HSP
  295,639,513 字节，SHA-256
  `aab39977723d4010d8151fe0e78833042de641a4244c56f5a34cd7012c23b973`；omni.ja
  65,460,271 字节，SHA-256
  `98377c0238734f9ac4d588082880a5122666b73dec10d70a2cc8be8933dc85c7`。
- **仍需真机确认**：匹配 Client Hints 后 ArkWeb 能否显示 Google 账号页（ArkWeb 仍可能
  被 Google 的嵌入式浏览器策略拒绝）；跳过 shim 是否足够。若这样仍失败，答案不是
  换新引擎：标准受支持方案是系统浏览器 OAuth + 应用自有回调（loopback/deep link）
  或原生 Google 登录 SDK；SoundCloud 固定的 `secure.soundcloud.com` redirect 让
  系统浏览器回跳并不简单。可查看 `ZenLogin` hilog（`page begin host`、`page end host`、
  load error）确认 ArkWeb 是否到达 Google 文档以及 HTTP/JS 错误。

### Google 登录完成但 SoundCloud 回调没有接上（0.1.33）

- **用户反馈**："Signed in with Google, the sign in dialogue doesn't hook to
  webview page of a specific page login target e.g. Soundcloud and other
  websites and when you use the sign in dialogue to sign in again, the page is
  blank and goes off quickly." 这是登录后的回传交接问题，不是页面加载问题：
  0.1.32 的 Client Hints 修复后 Google 已能显示并登录。
- **从线上 `https://secure.soundcloud.com/web-auth-callback-google` 页面确认的回调代码**：
  `handleOAuthProviderReturn` 要求存在 `window.opener`，比较
  `window.opener.location?.origin` 与 `getAuthUiHost()`（`https://secure.soundcloud.com`），
  再要求 `window.opener.webOAuthCallback`，并调用
  `window.opener.webOAuthCallback({provider, idToken, state})`。之后无论成功与否都会调用
  `window.close()`。auth UI 把自己的接收函数设置为
  `window.webOAuthCallback = handleProviderOAuthCallback`（并不是 message listener）。
- **为何失败**：我们的假 `window.opener`（OPENER_SHIM）只有 `closed`、`postMessage`、
  `close`、`focus`、`blur`。`opener.location` 为 undefined，origin 检查失败
  （`Window opener is not of the expected origin`），回调函数也缺失
  （`Expected callback not set on the opener`）。随后回调页仍调用 `window.close()`，
  直接销毁登录对话框而没登录。再次点击 Sign in 会重复同一回调且没有 hook，所以页面看似
  空白并迅速消失——正是用户描述的现象。也说明 SoundCloud 并不走
  `opener.postMessage` 路径。
- **0.1.33 修复**：
  - OPENER_SHIM 的假 opener 增加
    `location: { origin: String(window.location.origin || "") }` 以及
    `webOAuthCallback(payload) → bridge.webOAuthCallback(JSON.stringify(payload))`。
  - ZenPopupBridge 增加 `onOAuthCallback` 回调与 `webOAuthCallback` 方法，并加入
    `methodList`。
  - Gecko `deliverArkPopupMessage` 现在检查保存的 opener iframe window：若
    `entry.win.webOAuthCallback` 是函数（SoundCloud 的
    `handleProviderOAuthCallback`），先用 `Cu.cloneInto(data, entry.win)` 再直接调用
    `entry.win.webOAuthCallback(payload)`。只有不存在该函数时才派发 MessageEvent；
    这个事件现在带回调页的 `origin` 与 `source: entry.stub`（popup WindowProxy stub），
    最后回退 postMessage。这样既覆盖 SoundCloud 的自定义 hook，也覆盖常见会检查
    source/origin 的 `opener.postMessage` 站点。
  - 补丁：`engine/patches/zen-ohos-oauth-callback-0.1.33.patch`（36 行）。
- **预期新行为**：provider 回调会把 id_token/state 传给 iframe 已注册的 OAuth 回调。
  SoundCloud 的异步 `OAuthSignIn` 在 Gecko iframe 中继续执行；`window.close()` 关闭
  ArkWeb 对话框后主 SoundCloud 标签应变为已登录。若已有 Google 会话，再次登录可以合理
  地短暂显示账号页并在成功回传后立即关闭。
- **验证**：干净构建 `BUILD SUCCESSFUL in 21 s 754 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。HAP 0.1.33 / 133；
  含 `webOAuthCallback`（4 次）、`onOAuthCallback`。HAP 5,090,431 字节，SHA-256
  `567ed62e772f88b1d5d9217428613defffc6db448df7a747226a2a26a15e55a9`。HSP
  295,640,613 字节，SHA-256
  `ae69668cf232f9ab5e6e397fb6e2982b8cdd37be5d109130478f5298489045cc`；omni.ja
  65,461,371 字节，SHA-256
  `3939d2934513ebfb068b4b253671b58eac6a22872e40656cf172e692c9761e22`。
- **仍需真机确认**：从 Gecko chrome 调用跨域 iframe 的 `webOAuthCallback` 是否成功并
  完成 SoundCloud 登录（这正是此前缺失的 hook）；真实回调页的
  `window.opener.location.origin` 检查能否通过；其他网站是否使用非标准回调；以及对话框
  被回调页关闭后异步登录是否继续完成。对于其他网站，标准 `opener.postMessage` 现在带
  正确 `source`（stub）和 origin；若有不同的自定义 opener API 还需单独 handler。

### 设置：清除历史、缓存和 Cookie（0.1.34）

- **用户需求**：在设置里加入 clean history、clean cache、clear cookies 功能。
- **界面**：SettingsView 在 Privacy 下新增 **Browsing data** 区，包含 **History**
  （Remove all recorded browsing history）、**Cache**（Remove cached pages, images
  and files）、**Cookies**（Sign out of sites and remove their cookies）三个带
  Clear 按钮的行。新增 `onClearHistory`/`onClearCache`/`onClearCookies` 回调和
  `dataActionStatus` 属性；BrowserPage 传入回调并显示 Clearing.../完成状态。
- **History 动作**：BrowserPage `clearBrowsingData('history')` 清 ArkTS
  `BrowserDatabase.clearHistory(PROFILE_ID)`，重置 `lastHistoryUrl`，调用 Gecko
  chrome bridge `clearData {"history":true}`，然后刷新书签/历史/下载列表，使历史
  建议与 History 视图更新。原 HistoryView 的 Clear 按钮也改为调用同一函数，因此它
  现在也会清 Gecko 历史（此前只清 BrowserDatabase）。
- **Cache 动作**：调用 Gecko `clearData {"cache":true}` 和 ArkWeb 静态
  `WebviewController.removeAllCache(true)`；ArkWeb 调用失败（例如尚未加载过 Web
  组件）时只记 warning。
- **Cookies 动作**：调用 Gecko `clearData {"cookies":true}` 和
  `webview.WebCookieManager.clearAllCookiesSync()`，显示 "Cookies cleared."，
  并在 500ms 后重载当前 Gecko 页面以显示已退出登录状态。
- **Gecko bridge**：geckoview.js 的 `OHOSChromeBridge.call` 新增
  `method === 'clearData'`：import
  `resource://gre/modules/Sanitizer.sys.mjs`，按 `arg.history/cache/cookies` 构造
  items，调用 `Sanitizer.sanitize(items, { ignoreTimespan: true })`（异步，完成只
  写 dump），立即返回 `{"ok":true}`。BrowserPage 在回复不是 ok 时写 warning。
  补丁：`engine/patches/zen-ohos-clear-data-0.1.34.patch`。
- **验证**：干净构建 `BUILD SUCCESSFUL in 37 s 250 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`（clearBrowsingData
  中的直接状态赋值新增 5 条性能 warning；无错误）。HAP 0.1.34 / 134；含
  `clearBrowsingData`、`onClearCache`、`onClearCookies`、`removeAllCache`、
  `clearAllCookiesSync`、`clearData`。HAP 5,106,347 字节，SHA-256
  `d369f40b3a1f0ee7de9c33f5b478bfe7dce3c27f0a7d11509e884edd659ad1ad`。HSP
  295,641,529 字节，SHA-256
  `dde5d710765ae802d60bfb3e0097d38637e361b364a525e837296607c8bc30f5`；omni.ja
  65,462,287 字节，SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。
- **尚未真机验证**：GeckoView chrome 中的 `Sanitizer.sanitize({history/cache/cookies})`
  是否可用、生效；有私有窗口/标签时清 cookie 的行为；ArkWeb 未加载 Web 组件时
  `removeAllCache(true)` 是否成功；500ms 后 reload 是否与异步清 Gecko cookie 竞态。
  Clear history 有意不清书签、下载和当前标签的进退栈（`tabHistory`）。新的 Settings
  控件目前仅做了编译/lint 检查。

### Bing 搜索仍显示中文菜单（0.1.35）

- **用户反馈**：Bing 结果页出现中文菜单（`国内版 / 国际版`、中文导航），要求把
  Bing 搜索改为 English (UK)。
- **源码原因**：`TabViewModel.searchUrlFor` 对 Bing（以及默认/未知回退）返回
  `https://cn.bing.com/search?q=…`，因此总是进入中国 Bing 前端及其中文界面。
  另外，`zen-newtab.html` 的搜索表单提交到 `https://www.bing.com/search` 但只有
  `q`，没有市场/语言字段，locale/GeoIP 仍可能选择中文界面。
- **修复**：Bing URL 改为
  `https://www.bing.com/search?q=${encoded}&mkt=en-GB&setlang=en-GB&cc=gb`。
  `mkt` 选择英国市场，`setlang` 选择 English (UK) UI，`cc=gb` 强化国家；新标签页
  表单同样加入隐藏字段 `mkt=en-GB`、`setlang=en-GB`、`cc=gb`。已保存的默认 `Bing`
  设置仍匹配 Bing 分支，无需迁移；用户自定义的搜索 URL 模板不变。
- **验证**：在本地 Chrome 打开
  `https://www.bing.com/search?q=netflix&mkt=en-GB&setlang=en-GB&cc=gb`：
  `document.documentElement.lang=en`，标题 `netflix - Search`，页头为英文（无
  国内版/国际版 菜单），首条结果为英国 Netflix 页（`www.netflix.com › gb`）。
  干净构建 `BUILD SUCCESSFUL in 25 s 251 ms`；71/71 个任务。CodeLinter 退出码 0，
  `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`（警告数不变）。HAP 0.1.35 /
  135；编译后的 ArkTS 无 `cn.bing.com`，含 `www.bing.com` 与 `mkt=en-GB`；HAP 中
  `zen-newtab.html` 含三个隐藏字段。HAP 5,106,574 字节，SHA-256
  `38ee65a7d79f381cdfb781013ab211e1fab406ab17560f3fd65a449e0e394a21`。HSP
  295,641,529 字节，SHA-256
  `c47c4edf598d44ea84b3ce1d24be08708a2922469bf8161d8306a1b9504ebd74`；omni.ja
  不变：65,462,287 字节，SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。
- **尚未真机验证**：设备上已有 Bing cookie/GeoIP 时，Bing 是否仍确认 UK 市场；
  查询参数是 Bing 标准 UI 语言/市场控制，并已在 Chrome 验证。Bing 的费用/同意提示
  或按 IP 的本地结果仍可能出现；自定义的 Bing URL 模板有意不改写。

### macOS-Zen 桌面侧栏/工具栏布局（0.1.36）

- **用户需求**：按 macOS Zen Browser 的结构做布局（整高侧栏顶部是导航 + 地址栏，
  下方标签，末尾 New Tab），使用 HarmonyOS 设计语言与 SymbolGlyph 图标；现有 ArkUI
  布局是页面上方额外一条宽工具栏、下方两条工具条，还有一个很大的顶部 New tab 按钮和
  Tabs 标签，不像 Windows/macOS 的桌面 Zen。
- **侧栏承载工具栏**：`ZenSidebar` 现在 import 并在顶部渲染 `ZenToolbar`。工具栏从原来的
  单条宽横排改为两行紧凑结构：(1) Back、Forward、Reload/Stop、Bookmark、Compact、
  Private 图标按钮；(2) 整条侧栏宽度的圆角地址栏（搜索/private 图标 + TextInput）。
  删除旧 `Go` 按钮（Enter 仍调用 `submit()`）。BrowserPage 里的 `ZenToolbar` import 和
  独立顶部工具栏块已删除。侧栏宽度 280（原 252），主列左留白为
  `ZEN_SIDEBAR_WIDTH + 8`，因此网页从原生标题栏下方直接开始，其列中无横排工具栏/底栏。
- **顶部**：两行 workspace 品牌块缩为 46 高单行（环标、当前工作区名、chevron）；点击
  仍打开完整 workspace 切换器；私有工作区名称粉色。
- **标签**：去掉 “Tabs” 标签/计数和顶部大 New tab 按钮；标签直接开始。激活标签使用
  象牙白 `#F2ECDF` 底 + 深色标题/字形（对应 macOS 参考图的选中样式），xmark 为关闭；
  非激活行沿用淡玻璃 hover。`+ New Tab` 行位于标签滚动列表末尾（所有标签之后），
  与参考一致。工作区切换器及其行为不变。
- **底部停靠栏**：改为纯图标 HarmonyOS SymbolGlyph + accessibility 标签：bookmark、
  clock/history、download、gearshape/settings（高亮当前面板）、magnifyingglass/find、
  keyboard/webpage input，以及紧凑 zoom 行（minus / 百分比 / plus）。这替换旧文字标签
  面板栏、文字标签 Compact/Private 按钮，以及主区域常驻 Find/Input/zoom +
  Compact/Private 两条工具条。相应功能仍由新侧栏图标和 BrowserPage 状态回调
  （`onToggleFind`、`onOpenInput`、`onZoomOut`、`onZoomIn`）保持。
- **HarmonyOS 设计边界**：保留深色半透明玻璃、象牙白强调色与 SymbolGlyph 图标。原生
  HarmonyOS 窗口按钮仍在右上角，不伪造 macOS 红绿灯。macOS 截图中的置顶标签卡片和
  文件夹并非本移植版已有功能，没有造假；Compact 模式仍隐藏侧栏，边缘悬停时以 overlay
  打开同一套新侧栏。
- **验证**：干净构建 `BUILD SUCCESSFUL in 35 s 945 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`。HAP 0.1.36 / 136；
  编译后的 ArkTS 含新回调名，BrowserPage 中没有 `ZenToolbar(` 调用；ZenSidebar 内嵌
  ZenToolbar、宽度 280，New Tab 行位于 ForEach 之后。HAP 5,107,478 字节，SHA-256
  `50041340c37695b3bdf400e4b834efd891d76fb3ab80166cb7bdc8bb8624f704`。HSP
  295,641,529 字节，SHA-256
  `04e79e48810a673739c8e693fa764151a9d8538026542da91550c8c540fb3edb`；omni.ja
  不变：65,462,287 字节，SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。
- **未真机验证**：没有可用 hdc/Computer Use，因此只有编译/内容验证。需要真机截图确认
  像素级 1:1 间距、侧栏字号/行高、与原生标题按钮的交互、更窄宽度下图标停靠栏/zoom 行
  是否换行、compact overlay 的整高侧栏，以及地址 TextInput 移入侧栏后 focus/键盘行为。
  本布局有意不实现参考图的置顶标签/文件夹/红绿灯；若必须要有，需独立功能移植。

## 多点触控输入路由、滚动与双指缩放

### 任意 TouchEvent 上的多指激活（0.1.39）

- **问题**：0.1.37 只在 `event.type === TouchType.Down` 且
  `event.touches.length >= 2` 时才激活多指路径。若 ArkUI 把第二根手指到达报告为
  `Move`，或 Down 事件被合并，则条件永不成立，整条多指路径被跳过。这很可能解释
  为什么触摸屏手势页面仍只看到一个指针。
- **修复**：`handleScreenTouchForward` 对每个非 Cancel 事件先检查触点数。只要
  `event.touches.length >= 2` 且 forwarder 未激活，就调用 `captureScreenTouches`、
  设 `multiForwardActive` 并发送首个批次(action 0)。激活后 Down 发 action 0、Move
  发 action 2，Up 走原部分抬起结束逻辑，Cancel 发 action 3。原来的 Down-only 限制
  已移除。每指 type/pressed、按 untracked id 去重 start、部分抬起 restart 都不变。
- **验证**：干净构建 `BUILD SUCCESSFUL in 28 s 800 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`。HAP 0.1.39 / 139；
  编译后的 ArkTS 中 `handleScreenTouchForward` 含“任意事件且 >=2 触点”的 guard。
  HAP 5,124,185 字节，SHA-256
  `82df5ed116488741be1c404590bfef9fba8de2a025d2363712da76b4b7579a52`。HSP
  295,641,529 字节，SHA-256
  `f47c0317a78bea1788738b967c3ef6a25ec30f82acef036aa8b89e882006bbfc`；omni.ja
  不变：65,462,287 字节，SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。
- **尚未真机验证**：第二指事件是否真的是 Move、overlay 是否确实收到所有触点、
  原生 C 多指路径是否重叠、APZ 是否接受 resulting batches。无 hdc/Computer Use。

### Pinch zoom gestures 的 Pointer Events 预置（0.1.38）

- **用户需求**：要在 0.1.37 多指输入基础上实现 MDN **Pinch zoom gestures** 示例：
  `touch-action:none` 下两枚指针独立 pointerdown/pointermove，距离变大时目标变粉、
  变小时变浅蓝。
- **页面所需**：两枚触摸指针各自的 pointerdown、在目标上的 pointermove、每指稳定的
  pointerId，以及触摸 pointer 的隐式捕获。0.1.37 已通过 overlay →
  `GeckoEngine.dispatchMultiTouch` → Gecko APZ 路径提供原始多指事件；
  `touch-action:none` 会被 Gecko 遵守（`browser.ui.zoom.force-user-scalable` 明确不会
  覆盖 `touch-action:none`，所以手势交给页面 JS 而不是浏览器页面缩放）。
- **0.1.38 新增的显式 Pointer Events 预置**：`EntryAbility` 在启动 user.js 写入
  `user_pref("dom.w3c_pointer_events.enabled", true)` 和
  `user_pref("dom.w3c_pointer_events.implicit_capture", true)`，并在 XPCOM 就绪后调用
  对应 `GeckoViewBoot.setBoolPref`。这避免依赖编译期 `@IS_NOT_ANDROID@` 默认值，并把
  OHOS 上的触摸 pointer 捕获行为显式化。
- **没有新的输入代码**：每指批次构造、重复 start 防护、部分抬起 workaround 仍完全
  同 0.1.37 节。未改 Gecko C++/libxul/omni。
- **验证**：干净构建 `BUILD SUCCESSFUL in 29 s 648 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`。HAP 0.1.38 / 138；
  编译后 ArkTS 中两个 pointer-event pref 名各出现 2 次，并含 0.1.37 多指 handler。
  HAP 5,124,055 字节，SHA-256
  `31c04207df3358ccd211116d93f32d265390376d27ea23d7ccabd34bc1eeae31`。HSP
  295,641,529 字节，SHA-256
  `5d29cd3eb79d13bd67214607af48eb2373c4b09eb756de01220550e91041b271`；omni.ja
  不变：65,462,287 字节，SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。
- **尚未真机验证**：MDN 示例没有在 HarmonyOS 设备上运行（无 hdc shell/Computer Use）。
  依赖 0.1.37 的不确定性：overlay 是否拿到全部触点和正确的 id/type、原生 C 多指路径
  是否重叠、部分抬起后剩余手指重新 pointerdown。该示例设置 `touch-action:none`，所以
  pointer 事件必须交到 content 而不是被浏览器缩放消费；这是主要 runtime check。

### 触屏多指转发（0.1.37）

- **用户反馈**：触摸屏上 missing multi-touch，并链接 MDN Pointer Events
  "Multi-touch interaction"（每根手指独立的 pointerdown/pointermove/pointerup）。
  旧路径只通过 XComponent C 回调转发单指触摸，overlay 只拿两指合成 APZ pinch。
- **新路径**：`GeckoSurface` 在两指以上按下后，把全部 ArkUI `TouchEvent` 触点通过
  既有 `GeckoEngine.dispatchMultiTouch` NAPI 转发。新增
  `handleScreenTouchForward`、`captureScreenTouches`、`sendScreenTouchMoveLike`、
  `finishScreenTouchForward`、`resetScreenTouchForward`，维护每指 id/坐标并传
  action 0/1/2/3、每指 type/pressed、surface 像素坐标。单指手势仍走 XComponent
  C 路径。
- **避免重复 start**：DOWN/MOVE 批次里每指 type 用 `MOVE`(2)、pressed=1。原生
  bridge 只会对尚未 tracked 的 id 生成 TouchStart：若原生路径已经接入了该手势，
  overlay 批次只是一次无害 move；若没有，则未 tracked 的 id 会被收养并生成
  TouchStart。两指之后新增手指同样方式并入，已有触点留在批次里。
- **部分抬起 workaround**：当前打包的 `OHOS_ForwardMultiBatch` 在任何一指抬起时
  都生成包含全部 tracked 的 TouchEnd，会把剩余指也结束。新 handler 在该 End 之后，
  对剩余触点再发一批每指 type=DOWN，让 Gecko 再发一次 TouchStart。网页因此看到
  全部指针 pointerup，再看到仍按在屏幕上的指针 pointerdown。该方式能保持剩余手指
  继续移动，但不是完美的 DOM 事件序列。
- **合成屏幕 pinch 被替换**：overlay `.onTouch` 现在调用
  `handleScreenTouchForward`，不再调用旧 `handleScreenTouch` 合成 pinch。真实多指批次
  现在驱动 Gecko/APZ pinch 与 DOM pointer events。触控板 pinch/滚动（AxisEvent）和
  合成 touchpad `pinchTouchOwner` 路径保留；旧屏幕 pinch 方法/字段仍在但未使用。
- **触摸事件预置**：`EntryAbility` 在启动 user.js 写入
  `user_pref("dom.w3c_touch_events.enabled", 1)`，并在 XPCOM 就绪后调用
  `setIntPref('dom.w3c_touch_events.enabled', 1)`。OHOS
  `nsLookAndFeel::NativeGetInt` 对所有 ID 返回 NS_ERROR_FAILURE；Gecko 的自动检测
  (值 2) 依赖 LookAndFeel 的触屏支持，所以显式设为 1 以启用 W3C touch API（也让
  使用 TouchEvents 的网页可用；pointer events 仍通过多指 bridge）。
- **验证**：干净构建 `BUILD SUCCESSFUL in 36 s 574 ms`；71/71 个任务。CodeLinter
  退出码 0，`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`。HAP 0.1.37 / 137；
  编译后的 ArkTS 含新 handler 名及 `dom.w3c_touch_events.enabled`；旧屏幕 pinch 调用
  已不再接线。HAP 5,123,553 字节，SHA-256
  `c6f950f761f7aea2b58195465ff263d0ea936c67844da5609c005ae912dd062c`。HSP
  295,641,529 字节，SHA-256
  `b0651d1fd0dbd9aaa0104647c9d050ed06590f7a442db710106fadec4d9c429f`；omni.ja
  不变：65,462,287 字节，SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。
- **尚未真机验证**：ArkUI `event.touches`/`changedTouches` 是否按这里假设提供每个
  指针的 id/type；C 原生多指路径是否也同时触发并重复 overlay 批次（type=MOVE 的
  技巧意图使其非致命，但 APZ touch counter 尚未实测）；部分抬起后的重新 Start 序列
  网页是否接受；第二指落下时旧 XComponent 单指路径是否仍把第一指正确交给多指 bridge；
  去掉旧合成 pinch 后真实触屏 pinch 是否能工作。没有 hdc/Computer Use，只有编译/内容
  验证。

### 轴事件投递修复（0.1.4）

- **为何调整处理位置**：华为的 XComponent FAQ 说明，当
  `XComponent(value: {id, type, libraryname, controller})` 形式配置了
  `libraryname` 时，点击、触摸、按键、鼠标等通用事件只响应 C-API 侧。0.1.3 的轴事件
  处理直接挂在 XComponent 上；0.1.4 移除该绑定，把同一套手势逻辑挂到一个普通 ArkUI
  节点上。
- **透明轴事件层**：`GeckoSurface.build` 现在在 XComponent 正上方插入一个空 `Stack`，
  id 为 `gecko-axis-overlay`。它铺满表面、背景完全透明，使用
  `.hitTestBehavior(HitTestMode.Transparent)` 和
  `.onAxisEvent(event => this.handleAxisEvent(event))`，位于隐藏的输入法 `TextInput`
  下方。它是普通 ArkUI 组件，JS 轴事件回调不受 `libraryname` 限制。
- **指针穿透**：`HitTestMode.Transparent` 让浮层自身参与响应，同时不阻挡同级
  XComponent 的命中测试，因此 XComponent 的 C 层触摸、鼠标回调仍可接收指针输入。
  在 0.1.4 状态下浮层没有 `onTouch`、`onMouse`、`onClick` 或手势处理器；0.1.6 为
  触屏捏合添加了 `onTouch` 处理器（见下文）。
- **触摸屏多点触控仍走原生路径（0.1.4 状态）**：XComponent 的 C-API 触摸回调仍是真实触摸的入口，
  包括多个同时触点；随包引擎的 `libgeckoxcomp.so` 通过原生多点触摸桥转发这些触点
  批次。0.1.4 时其上方没有新增 JS 多点触控处理，也没有修改 Gecko 源码/引擎文件。
  从 0.1.6 起浮层也观察裸双指触摸以驱动合成 APZ 捏合；C 多点触控路径仍保留。
- **范围**：这次改的是输入路由，不是新的浏览器外壳手势映射。多点触控区域是网页
  内容：触摸屏捏合/平移与 DOM 触摸事件走 Gecko 原生触摸路径，触控板双指滚动/捏合
  走浮层轴事件路径。

### 原生捏合缩放（0.1.5）

- **触控板捏合不再使用全页缩放**：`GeckoSurface.handlePinchAxis` 以前把
  `axisPinch` 增量交给 `BrowserPage.zoomByFactor`，后者调用
  `GeckoViewBoot.setFullZoom` 重排整页。该回调和方法现已从捏合路径移除。底部
  “−/+” 控件仍用 `setFullZoom`（50–300%）作为显式的全页缩放控件。
- **合成的双触点批次**：捏合 BEGIN（或第一个捏合采样）时，`GeckoSurface` 通过
  `GeckoEngine.dispatchMultiTouch` 发送 `Start[f0]`，再发送 `Start[f0,f1]`；
  UPDATE 发送双指 MOVE 批次；END 发送最终 MOVE 后发送 UP；CANCEL 发送全局 CANCEL。
  两指围绕指针水平分开，距离取自累计的 `AxisEvent.axisPinch` 比例，由 APZ 正常
  捏合识别器完成缩放。批次 id 为 0、1，与引擎验证过的合成捏合形状一致。
- **几何与生命周期**：起始跨度为 min(surfaceWidth, surfaceHeight) × 0.25（上限
  320 px，下限 24），再乘比例，并限制在 0.25–4 倍。中心跟随轴事件的指针位置（换算到
  surface 像素），并夹紧到两个合成触点都在 surface 内。批次携带
  `AxisEvent.timestamp`（ns）；组件消失时取消。缺失 END 时，500 ms 后
  （`TOUCHPAD_PINCH_IDLE_MS`）收尾；活动中的合成捏合遇到非捏合滚动事件时先收尾再滚动。
- **新的 native 桥出口**：`gecko/src/main/cpp/src/gecko_module.cpp` 导出 NAPI
  `dispatchMultiTouchEvent(action, ids, xs, ys, types, pressed, timestampMs)`。
  它校验数组，通过 `dlopen`/`dlsym` 懒解析已加载 `libxul.so` 中的
  `GeckoBridge_DispatchMultiTouchEvent`，把批次转发到 Gecko 主线程。`GeckoEngine`
  导入它并提供带类型的 `dispatchMultiTouch` 包装；声明已加入
  `libgecko_napi/index.d.ts`。`libgecko_napi.so` 重新编入 HSP（103,024 字节）。
  没有修改 Gecko 源码或随包引擎库。
- **缩放权限 pref**：`EntryAbility` 在引擎启动前向 profile 的 `user.js` 写入
  `user_pref("apz.allow_zooming", true)` 和
  `user_pref("browser.ui.zoom.force-user-scalable", true)`，并在 XPCOM 就绪后通过
  `GeckoViewBoot.setBoolPref` 设置同样的 pref。第二个 pref 是 Gecko 允许在
  `user-scalable=no` 或禁止 `touch-action` 捏合的页面上缩放的开关。两项 pref 同时
  作用于真实触屏捏合（原生 C 批次路径）和合成触控板捏合路径。
- **触屏路径**：XComponent 的 C 层多点触控批次转发仍是真实触摸的主路径；合成桥
  **不**用于触屏手指。0.1.5 的 pref 允许这条原生路径在原先拒绝捏合缩放的页面上缩放。

### 通过浮层实现触屏捏合（0.1.6）

- **原因**：用户反馈 0.1.5 的触屏捏合仍不缩放，单靠 pref 没让捏合工作。0.1.6 增加
  不依赖 XComponent C 多点触控批次的浮层路径。
- **浮层触摸处理器**：XComponent 上方同一个透明浮层（接收滚轮/触控板轴事件）现在还有
  `.onTouch(event => this.handleScreenTouch(event))`。
- **识别**：只处理恰好两个活动触点。两指按下时记录初始 span 和中点。两指平移只要
  span 变化在 2% 以内就不启动合成捏合；当 span 变化超过
  `TOUCH_PINCH_START_THRESHOLD`（0.02）时，用初始和当前的 span/中点启动合成双触点
  批次，并立即移动到当前比例。如果 C 原生捏合也同时生效，两边可能都会缩放；这一
  重复风险尚未验证。
- **更新与收尾**：触摸坐标从 vp 换算到 surface 像素。每次 Move 更新合成 span 和中心
  （夹紧到 surface 内）；Up、Cancel、第三根手指或不足两指都会结束/取消合成捏合。
  500 ms 空闲计时器收尾缺失的 END。`pinchTouchOwner` 单属主标志防止触屏和触控板
  合成捏合会话冲突。
- **触控板不变**：`AxisEvent.axisPinch` 继续驱动同一合成桥；轴事件浮层仍在。原
  XComponent C 层多点触控转发和 0.1.5 的缩放权限 pref 也都保留。

源码层实现：

- **触控板滚动**：`GeckoSurface.handleAxisEvent` 识别 `SourceTool.TOUCHPAD` 的双指
  滑动轴事件。`axisHorizontal`/`axisVertical` 为 vp 位移（`AxisEvent` API）；代码会
  将其换算为 Gecko 滚轮桥接层所需的行单位。换算使用随包 GeckoView 滚轮 pref
  （`mousewheel.default.delta_multiplier_x` 为 1.0、`delta_multiplier_y` 为 0.7）和
  默认正文字体度量（平均字符宽约 8vp、行高约 19px），换算约为每横向滚轮行 8vp、
  每纵向滚轮行 13.4vp。
- 触控板增量与光标位置会累积，每 16 ms 合并成一次 Gecko 滚轮事件发出，从而把
  60–120Hz 的触控板事件流限制到约每帧一次。随包 Gecko 已启用
  `general.smoothScroll`，并在 `mAPZC` 可用时让滚轮输入走 APZ 路径；应用依赖这套
  引擎侧平滑滚动动画，不额外叠加第二层动画。
- 物理鼠标滚轮仍走原有的直接转发路径（不做单位换算和合并），行为不变。
- **捏合手势**：`GeckoSurface` 读取 `AxisEvent.axisPinch`（当前双指距离与首次接触距离
  的累计比例，API 21+），并送入上述合成双触点 APZ 序列。处理
  `AxisAction.BEGIN` / `END` / `CANCEL`；500 ms 空闲计时器结束缺失的 END。捏合
  CANCEL 发送 CANCEL 批次，而不发送最后一次增量。缩放动画由 APZ 完成。
- 滚动与捏合只在指针位于透明轴事件层时生效；该层覆盖 Gecko 网页区域，但不覆盖
  边栏/工具栏。工程 API 26 目标上可用；不需要新增权限。
- 使用的官方 API 参考：
  - <https://developer.huawei.com/consumer/en/doc/harmonyOS-references/ts-universal-events-axis>
  - <https://developer.huawei.com/consumer/en/doc/harmonyOS-GUIDES/arkts-interaction-development-guide-touchpad>
  - <https://developer.huawei.com/consumer/cn/doc/harmonyOS-faqs/faqs-arkui-909>
  - <https://developer.huawei.com/consumer/en/doc/doccenter-references/api/ts-universal-attributes-hit-test-behavior?docScope=all>

编译产物检查：

- HAP 的 `ets/modules.abc` 包含浮层标记 `gecko-axis-overlay`、新的
  `dispatchMultiTouch` 桥调用，以及 pref 字符串 `apz.allow_zooming` 和
  `browser.ui.zoom.force-user-scalable`。触控板/捏合的编译名称仍保留，包括
  `TOUCHPAD_VP_PER_LINE_X`、`TOUCHPAD_VP_PER_LINE_Y`、`TOUCHPAD_PINCH_IDLE_MS`、
  `SourceTool`、`axisPinch`。旧的 `onPinchZoom` 和 `zoomByFactor` 已消失。
- 0.1.6 的 HAP 还包含浮层触屏捏合名称 `handleScreenTouch`、`beginScreenPinch`、
  `updateScreenPinch` 和 `touchPinchCandidate`。
- HSP 的 `libs/arm64-v8a/libgecko_napi.so` 包含新的 `dispatchMultiTouchEvent`
  出口名和 `GeckoBridge_DispatchMultiTouchEvent` 符号依赖。该出口名只在运行时解析
  NAPI 属性后才可达。

尚未真机验证：

- 目标设备上的实际滚动速度/手感。vp 到滚轮行单位的常量按随包 Gecko 的 pref 和默认
  字体度量标定，拿到真实触控板数值后可能需要调整。
- Gecko APZ 平滑滚动动画与 16 ms 合并器在慢速、快速滑动以及横向滚动下是否配合顺畅。
- **触屏捏合仍未验证**：用户反馈 0.1.5 的触屏捏合仍不缩放。0.1.6 新增浮层裸触摸
  捏合路径。该路径能否在真机看到双指触摸、能否在 2% span 阈值后启动并正确驱动 APZ，
  仍是最高优先级的真机检查。
- **合成触控板捏合仍未验证**：`dlsym` 能否在运行时解析
  `GeckoBridge_DispatchMultiTouchEvent`；APZ 是否接受 0/1 的合成批次并围绕指针平滑
  缩放；END/CANCEL/500 ms 空闲收尾与连续重捏是否干净；从捏合快速转为滚动是否不留下
  卡住触摸态。
- **缩放权限 pref 尚未验证**：声明 `user-scalable=no` 或限制 `touch-action` 的页面
  是否能捏合，以及 pref 是否改变普通页面的布局/视口行为。
- **缩放模型已改变**：触控板捏合现在是围绕指针的 APZ 视觉缩放，不再是原先的
  50–300% 整页重排；底部缩放按钮仍是 50–300% 全页缩放。两种缩放模型的边界需要真机
  确认。
- 触控板手势只在指针位于网页区域时生效；在边栏/工具栏上做手势不会被转发为页面滚动/
  缩放。
- **浮层投递与穿透尚未验证**：真实设备是否会把轴事件和裸触摸投递到透明 Stack；该
  Stack 是否仍允许点击、拖动、悬停、右键、触摸全部到达 C 层 XComponent；引入浮层后是否
  出现重复处理。
- **重复缩放尚未验证**：浮层合成触屏捏合和保留的 XComponent C 多点触控路径都会
  馈入 Gecko；如果 C 路径也启动缩放，两边可能叠加，需真机确认不会双倍缩放。
- **触摸屏多点触控尚未验证**：尚未用真实手指验证多点触控画布/网页应用及原生路径的
  双指平移。

## 下游解码器诊断日志补丁（未编译，0.1.51 候选）

`engine/patches/zen-ohos-video-decoder-instrumentation-0.1.51.patch`（211 行，SHA-256 964776fecc322827e6fbdeb27390d211f524ac47b6545274db0b3b93d6417ebf）在五个解码器补丁之后应用。新增输入/输出回调计数、pending promise 时间戳和 LogStateLocked()：STATE 行含 flush 代际、EOS、sample queue/ring/free-input 深度、累计丢帧、回调计数、Decode/Drain pending 和 age。OnError 记录实际 OHOS 错误码和快照；EOS_PUSH/OUTPUT/RESOLVE/DRAIN、DRAIN、FLUSH_START、SHUTDOWN 及周期 INPUT/OUTPUT 均带上下文。日志沿用 OHOS_HLOG（由 OHOS_DIAG_LOG 启用）。六个补丁顺序 dry-run 通过；未编译、未真机验证，无新 HAP；仍需采集 hilog，补丁本身不改变解码行为。

## 下游 Decode Promise 语义补丁（未编译，0.1.51 候选）

`engine/patches/zen-ohos-video-decoder-decode-promise-0.1.51.patch`（71 行，SHA-256 9a5b78c8dc9e5fdb457936879ef084f90d8a1825bc2e8312acd3acc10040c21b）在四个既有解码器补丁之后应用。新增 ResolveDecodePromiseIfReady(bool) 并集中 OnNeedInputBuffer 的决议逻辑；DecodeFrame 在 FrameRingPush 后调用它，使真实解码输出能唤醒 pending 的 DecodePromise。按 MediaDataDecoder 契约，只有样本确实被 codec 接收后才允许以空列表表示“需要更多输入”（B 帧延迟）；未推入的样本保持 pending。Flush/EOS 逻辑不变。五个补丁顺序 patch -p1 --dry-run 通过；未编译、未真机验证，无新 HAP。

## 下游 Flush 代际与 CSD 重发补丁（未编译，0.1.51 候选）

`engine/patches/zen-ohos-video-decoder-flush-generation-0.1.51.patch`（88 行，SHA-256 1460fb0b27ad5bfa39e44d8b0eba0486ccfbca54c91a91d759b736fc855b1c19）在帧环、Drain/EOS、帧时长补丁之后应用。OnNewOutputBuffer 在首次 mFlushing 检查前捕获代际，注册 active callback 后再检查代际/关闭/刷新，丢弃旧代输出回调。Flush+Start 成功后 mNeedCodecConfig=true，TryPushInput 在下一媒体样本前用 AVCODEC_BUFFER_FLAGS_CODEC_DATA 重发 mInfo.mCodecSpecificConfig，并继续使用下一个空闲 input slot。四个补丁顺序 patch -p1 --dry-run 通过；未编译、未真机验证，无新 HAP。

## 下游帧时长补丁（未编译，0.1.51 候选）

`engine/patches/zen-ohos-video-decoder-frame-timing-0.1.51.patch`（58 行，SHA-256 92f8adfe30939e0534e8c05f1f18517550b4ee4281940e8e87b9c8496ca2c794）在帧环与 Drain/EOS 补丁之后应用。新增 mLastFramePts、mLastFrameDurationUs、mHasLastFramePts；DecodeFrame 用当前与上一输出 PTS 差值（0<delta<=1s）计算时长，首帧/无效差值沿用上次时长（初始 33333us），并写入 VideoData::CreateFromImage；Flush/Shutdown 清除 PTS 连续性。三个补丁顺序 dry-run 通过；未编译、未真机验证，无新 HAP。

## 下游 Drain/EOS 补丁（未编译，0.1.51 候选）

`engine/patches/zen-ohos-video-decoder-drain-eos-0.1.51.patch`（90 行，SHA-256 96593ddd35a3b7fc5e9ea30aeee624ab5d6c4464e34336cc1383f5cfd09f6694）在帧环形补丁之后应用。新增 mDrainPromise；Drain() 置 mEOS 并 TryPushInput() 后返回待决 promise，仅在输出回调收到 AVCODEC_BUFFER_FLAGS_EOS、ResolveFrames() 执行时 resolve；错误、Flush、Shutdown 时 reject。重复 Drain 共享 pending promise；无 codec 时直接返回队列帧。顺序应用帧环补丁后 patch -p1 --dry-run 通过；未编译、未真机验证，无新 HAP。

## 下游帧环形队列补丁（未编译，0.1.51 候选）

`engine/patches/zen-ohos-video-decoder-frame-ring-0.1.51.patch` 应用在主 142 OHOS 补丁之后，修改 OHOSVideoDecoder.h/.cpp：mFrames 改为 12 项 std::array FIFO 环，删除旧的 4 帧 drop-oldest 循环；新增计数/峰值/累计丢帧、限频 overflow 日志、FRAME_DROP 标记及关闭时汇总。所有生产者/消费者路径改用 FrameRingPush/Take/Clear，保持原有锁。对基线补丁还原出的文件执行 patch -p1 --dry-run 通过；本工作区无 Gecko 源码/构建机，未编译，未产出新 HAP/版本。属于有界环形缓解，并非真正背压，也未验证能修复 YouTube 卡顿。

## Qmart 单 HAP 安装修复（0.1.53）

0.1.52 的 entry HAP 单独安装报 9568305（gecko 依赖不存在）。现在 gecko 从 hspTasks/shared 改为 harTasks/type har，静态合入 entry HAP；entry 的 module.json dependencies=[]，仍为 2in1；HAP 内含 libxul、Gecko 原生库和 omni.ja（303,136,493 字节，48 条目），无需单独 HSP；EntryAbility 读取 omni.ja 时先尝试 gecko module context，再回退 entry resourceManager。只用 assembleHap 构建。验证 BUILD SUCCESSFUL in 27 s 812 ms；Lint 0 error/30 warning；SHA-256 4816b4736646c118930a0c8195f4d084189142547ac60c563fac89d282903fd7。未真机验证 Qmart 签名/安装和合并 HAR 的 Gecko 启动。

## 仅 PC / 2-in-1 清单（0.1.52）

entry/src/main/module.json5、entry/src/ohosTest/module.json5、gecko/src/main/module.json5 的 deviceTypes 仅保留 ["2in1"]，移除 tablet；全项目没有 phone 声明。产物 HAP/HSP 的 pack.info deviceType 均为 ["2in1"]。验证：BUILD SUCCESSFUL in 27 s 812 ms；71/71；Lint 0 error/30 warning；HAP 6,032,963 字节，SHA-256 4c5f81d034640c29b75f687d64e785b2aba91a28187fb0682d0a00ee459eaa0d；HSP SHA-256 8de2ed8c922dd2e2526712e033b649fe1b8b737bfd9631abff14fb51d3352163。未真机验证。

## 崩溃缓解：禁用 Glean/FOG（0.1.51）

报告的 FaultLog 为 libxul cppcrash，可见线程 glean.dispatche。OHOS profile 原先只禁用 toolkit.telemetry.unified 与 dataSubmissionEnabled，未关闭决定 Glean SDK 的 datareporting.healthreport.uploadEnabled。user.js 与运行时 prefs 现设四个 telemetry pref 为 false（含 telemetry.fog.init_on_shutdown）以阻止不支持的 embedder 初始化 Glean 数据库。撤销 0.1.50 的 media.av1/webm 全局禁用（后续录屏仍卡顿且未证实有效）。验证：BUILD SUCCESSFUL in 27 s 812 ms；71/71；Lint 0 error/30 warning；HAP 0.1.51/151 6,032,990 字节，SHA-256 b6f4dda9e2b6618c76391b0f1d68099b11d68599d65838d26069dca4218a2f4d；HSP SHA-256 7721d3f0efbaaa09782cfa72e07caa148d3d82cfa7b22e1b9e16bc4aadb2068e。截图未见完整崩溃头，属于针对性缓解，未真机确认根因。

## YouTube 稳定性与全屏光标淡出（0.1.50）

录屏显示 YouTube 设置打开后约 7.65 秒出现 “Something went wrong”。OHOSDecoderModule 仅硬解 H.264/HEVC，VP9/AV1 为软件解码。user.js 与运行时 prefs 关闭 media.av1.enabled / media.webm.enabled，优先 H.264/AAC MP4（全局副作用：其他站 WebM/VP9/AV1 失效）。全屏 2600ms 后 Exit 提示和指针通过透明 16x16 PixelMap + CursorController.setCustomCursor 一起隐藏；鼠标移动恢复指针/提示，退出时恢复。验证：BUILD SUCCESSFUL in 27 s 812 ms；71/71；Lint 0 error/30 warning；HAP 0.1.50/150 6,032,476 字节，SHA-256 6a699d57bef55093c84ce325cd62bab37ff9e6b3f233e808bf93805f345c9573；HSP SHA-256 2bbaf1afc278d7c8f3eaea090a6d5c7a170b29f447b06d5bf8ecdb183e0c56a7。未真机验证。

## 原生 Widevine 播放器多媒体集成（0.1.49）

仅应用层（外部 Widevine 页）：创建/激活 video AVSession，回传播放状态/位置/时长/尺寸并响应 play/pause/stop/seek；AudioKit 媒体会话以 CONCURRENCY_PAUSE_OTHERS 激活、报告输出设备、退出释放；能力文本显示 display.hdrFormats（含 VIDEO_HDR_VIVID）、GeckoEngine.codecProbe() 与 AudioKit 输出。验证 27 s 812 ms；71/71；Lint 0 error/30 warning；HAP 0.1.49/149 6,027,834 字节，SHA-256 ac6e1ab4a8e236e1cb94039ba33542715aef78949ef7c5fc6b34fb4840e21773；HSP SHA-256 842763d176a9887f555c14f5152725d6e8a1e368802fc21c4f8d2dae0d95171c。浏览器页面级 HDR/AVCodec/AudioKit/AVSession/DRM Kit 仍需 Gecko 源码与下游补丁。未真机验证。

## 全屏提示自动淡出（0.1.48）

全屏 Exit 提示保留 2600ms 后隐藏；全屏时根节点 onMouse 调用 showFullscreenNotice() 重新显示/重置；380ms OPACITY 过渡，aboutToDisappear 清计时。之前没有任何计时/淡出逻辑。视频卡顿仍属引擎/图形层限制（单进程单 EGL surface、软件 video/WebRender、60fps 上限）；本次未改解码器或帧率。验证：27 s 812 ms；71/71；Lint 0 error/30 warning；HAP 0.1.48/148 6,007,064 字节；HSP SHA-256 e9f852cfb9428323cd65d3a935bc841edecabd2f979dc096bd066e415c0d99ea。未真机验证。

## 标签加载指示（0.1.47）

TabChip 增加 loading 字段；syncTabs 在底层 TabModel 为 LoadingState.LOADING 时填充。
ZenSidebar 对加载中的标签在标题旁显示 16vp LoadingProgress，并把 loading 放入 ForEach
key。地址栏/主页搜索或 URL 回车已通过 TabViewModel.navigate/Gecko load 事件设置
loading；现在标签列表可见该状态。验证：BUILD SUCCESSFUL in 27 s 812 ms；71/71；
CodeLinter 0 error/30 warning。HAP 0.1.47/147，6,003,360 字节，SHA-256
`69c1e5ce6561d69787e732a3b2443742b939dc714cc7b3c8fda173a71c66a6fd`；HSP SHA-256
`aef5a2294c4f881d3743b78c47deb09f83de987f9294a704713d9ecada139c46`。尚未真机验证
Bing 加载时 spinner 的可见性及 Gecko 事件是否及时更新 loadingState。无 hdc/Computer Use。

## 原生 Widevine 外部播放器（0.1.46）

- engine/widevine-hmos 引入 llnode/widevine-hmos；用 OHOS SDK CMake 编译 libwvs.so /
  libwidevine_player.so，放在 entry/libs/arm64-v8a 并打进 HAP。
- 新增 pages/WidevinePlayerPage：独立 ArkUI XComponent 播放页，接受 JSON CENC/fMP4
  描述（licenseUrl、psshB64、videoUrl，可选 audioUrl/SIDX/尺寸/UA/自定义头）。license 交换
  把 base64 challenge 解码为字节 POST 到 licenseUrl，并将原始 ArrayBuffer 响应交给 CDM。
  Zen features 有 Open native Widevine player 按钮，DRM 域名会显示状态提示。
- 这不是 Gecko EME，不会抓取/驱动 Netflix/Spotify/Disney+/Prime/HBO/Apple 的播放，也不包含
  libwidevinecdm.so；仍需用户提供修补后的 linux_arm64 CDM（此内核锁定 4.10.3112.0）。没有
  CDM 二进制可测试。
- 验证：BUILD SUCCESSFUL in 27 s 812 ms；71/71；CodeLinter 0 error/30 warning。
  HAP 0.1.46/146，6,001,324 字节，SHA-256
  9576d1104f956baa8cf868cfcd5388d7dbac9d210d6e26d73cca7e2242d05ef7；HAP 含
  libwvs.so、libwidevine_player.so 与 WidevinePlayerPage 路由；HSP
  SHA-256 00438b4e401463c1990ab3f9c835dd7aa3d2bc905d2afc743225e7a173372eb5；
  omni.ja 不变。尚未真机验证 native surface/音频、CDM init、license 请求、编解码和站点整合。
  无 hdc/Computer Use。

## 毛玻璃门控修复（0.1.45）

BrowserPage 的 `glassActive()` 为 `windowVisible && appForeground && windowActive`，替换六处 `backdropBlur` 仅判断 windowVisible 的旧条件；ZenSidebar 主毛玻璃面使用同样三态。AppStorage 的 zenAppForeground/zenWindowActive 现在被实际消费，应用后台与窗口失焦时 blur 归零，深浅主题一致；0.1.42 浅色主题与高亮色不变。

验证：`BUILD SUCCESSFUL in 27 s 812 ms`；71/71；CodeLinter 0 error/19 warning。HAP 0.1.45/145 含 glassActive、zenAppForeground、zenWindowActive；HAP 5,272,781 字节，SHA-256 `c6b52f632fa671527232da88206a634925646f2ba46d2a2f46785805b2aba723`；HSP SHA-256 `8ee928906e5cc1822ffc6a15931f38c85c3bbe4ea57a08249d5ad0d3daa718ac`。未真机验证：前后台/焦点事件的实际送达及浅色玻璃观感；无 hdc/Computer Use。

## 跟随系统语言的 i18n 基线（0.1.44）

- 移除强制英文的 `i18n.System.setAppPreferredLanguage('en-Latn-US')`。
  `common/I18n.ets` 用 `i18n.System.getSystemLanguage()` 初始化：`zh*` 选简体中文，其他系统语言回退英文。
  `uiText(en, zh)` 用于侧栏/工作区、工具栏标签与占位符、设置标题/控件、Zen features 按钮。
  新增 `AppScope/resources/zh_CN`、`entry/src/main/resources/zh_CN` 应用名/描述字符串。
- 这是基线：长说明、状态消息、诊断仍为英文；切换系统语言需重启应用。
- 验证：`BUILD SUCCESSFUL in 27 s 812 ms`；71/71；CodeLinter 退出码 0，19 warning。
  HAP 0.1.44/144；`initUiLanguage`/`getSystemLanguage` 已编译。HAP 5,268,799 字节，SHA-256
  `8b7fb006dce86f84353d8323e6ac7049d49d224536e614f3f68b47e2ffb4d186`；HSP 295,641,580 字节，
  SHA-256 `d391f87f19dd7dccfdcfc3e6f78871767e78fdb5a7b31399086ecd99ef0200ed`；omni.ja 不变。
- **尚未真机验证**：中文系统下实际选择、zh_CN 资源打包、运行时切换语言，以及剩余英文覆盖。
  无 hdc/Computer Use。

## 键盘快捷键（0.1.43）

BrowserPage 根节点的窗口级 `.keyboardShortcut`：Ctrl+T 新标签、Ctrl+L 聚焦地址栏、
Ctrl+W 关闭活动标签、Ctrl+R / Ctrl+Shift+R 刷新、Ctrl+F 查找栏、Ctrl+D 书签、
Ctrl+H 历史面板、Ctrl+J 下载面板、F5 刷新、F11 全屏。根节点 `handleGlobalKeyEvent`
fallback 通过 `getModifierKeyState` 读取 Ctrl/Shift，并支持 Ctrl+Tab / Ctrl+Shift+Tab
在当前工作区标签间切换。Ctrl+L 在需要时打开 compact 侧栏并递增 `addressFocusNonce`，
ZenToolbar 监听后调用 `getFocusController().requestFocus('zen-address-input')`。
以上都是同步、幂等的状态操作；F11 沿用现有全屏逻辑。

验证：`BUILD SUCCESSFUL in 27 s 812 ms`；71/71 任务；CodeLinter 退出码 0，19 个 warning。
HAP 0.1.43/143 含 runShortcut、cycleTab、zen-address-input、addressFocusNonce。
HAP 5,260,743 字节，SHA-256
`3dd1819ddf441135454474c35d710b61eae19fa32a0326e2fd84a19247234020`；HSP
SHA-256 `5890335b35e98307b32a038c9d2836d8e6b5ac1cb897d3e0a542d5da8913f774`。
尚未真机验证：Gecko XComponent 获得焦点时 keyboardShortcut 是否送达、compact 侧栏动画
后 Ctrl+L 的地址聚焦，以及平台/监听器是否先消费按键。无 hdc/Computer Use 连接。

## 浅色主题与自定义强调色（0.1.42）

- **Settings → Appearance**：Dark/Light 按钮与自定义 accent 十六进制输入（预设
  #E7C59A、#8AB4F8、#F4A6C6、#9AD6B2）。accent 统一为 `#RRGGBB`，非法输入会提示。
  复用已有 `browser.appearance.theme`（本版开始生效），新增
  `browser.appearance.accent`（默认 #E7C59A），并写入导出快照。
- **浅色渲染**：这是初始实现，不是完整调色板重写。侧栏/工具栏包装层通过
  `invert(1)` 在浅色底色上反转，使现有深色组件调色板变成浅色，同时保留工作区切换
  交互；五个数据面板同样反转，主内容背景改为 #EEEAE0。瞬时菜单与弹窗仍用深色。
- **强调色**：BrowserPage 计算 accent 传给 ZenSidebar/ZenToolbar；Light 模式传补色，
  经外侧反转后显示为请求的 accent。用于当前标签图标、地址栏聚焦边框、主内容边框和
  选中的 Light 按钮；未覆盖时工作区保留自身配色。
- **验证**：`BUILD SUCCESSFUL in 27 s 812 ms`；71/71 任务；CodeLinter 退出码 0，18 个
  既有 warning。HAP 0.1.42 / 142；编译 ArkTS 含 `Appearance`、
  `Theme accent color`、`Light theme enabled`、`sidebarAccentColor`、
  `browser.appearance.accent`。HAP 5,245,301 字节，SHA-256
  `9b38e55d71055eddcb5f22aaeb022c15ea559921b35c15f733e9a962db93c523`。HSP
  SHA-256 `12871c050ab26b8686bb4ed3efffa3045faf45a9c0ef6e99b4b5a77b7f4e0ca6`；
  omni.ja 不变。
- **尚未真机验证**：反转后的观感/对比度、任意 accent 的可见性、面板可读性，以及剩余
  深色浮层是否可接受。无 hdc/Computer Use 连接。

## Zen 功能前端 MVP（0.1.41）

侧栏底部新增星标 **Zen features** 项（panel `zen`），`ZenFeaturesView` 提供四个
可用的前端切片，但不声称与桌面 Zen 等价：

- **Split View / Glance**：`ZenPreviewPane.ets` 是带独立 `WebviewController` 的
  ArkWeb `Web` 预览窗格，位于活动内容 Stack 右侧 48%，左侧 Gecko XComponent 保持交互。
  面板可输入 URL（默认当前 URL），以 `split` 或 `glance` 打开，BrowserPage 跟踪
  `zenPaneMode`/`zenPaneUrl`。窗格的 **Open in tab** 会关闭窗格、在 Gecko 工作区新建
  标签并导航；另有关闭按钮。单进程 Gecko 仍只有一个 surface，因此这是 ArkWeb 侧栏
  并列窗格，不是两个 Gecko 浏览器。
- **Zen Mods**：自定义 CSS 编辑器，以 `browser.zen.modsCss` 持久化到
  `SettingsRepository`，并纳入设置导出快照。Apply 通过
  `GeckoViewBoot.chromeJSCall('evalContent', ...)` 向当前 Gecko 页面注入
  `<style id="zen-user-mods">`；页面加载完成后 250ms 自动重应用。Remove 删除该节点。
  CSS 只作用于 Gecko 页面，不作用于 ArkWeb 预览窗格。
- **Sync**：面板复用现有本地账号快照导出/导入
  （`accountService.buildExport/importFromFile`）并显示反馈。不是 Firefox Account
  云同步，也不是跨设备复制。
- **Extension store**：按钮在当前 Gecko 标签打开
  `https://addons.mozilla.org/firefox/`。OHOS 嵌合层未暴露桌面 WebExtension 安装器，
  所以商店页面可访问，但实际安装支持仍未验证/不可用。

验证：干净构建 `BUILD SUCCESSFUL in 23 s 119 ms`；71/71 任务；CodeLinter 退出码 0，
`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`。HAP 0.1.41 / 141；编译后的
ArkTS 含 `ZenFeaturesView`、`ZenPreviewPane`、`Open Split View`、`zen-user-mods`、
`Zen Sync` 与 AMO 地址。HAP 5,214,003 字节，SHA-256
`39b6da88817716e31790f5b76363f7ca4d26130cfc25312b67eda25a8260232e`。HSP
295,641,529 字节，SHA-256
`9c5658eb03e6d23a0a2af8ed4010095645ac690aa27d34e43e9f41a41282281b`；omni.ja 不变。

**尚未真机验证**：ArkWeb 子 Web 在内容 Stack 中的渲染/输入、右侧窗格覆盖 Gecko
surface 的层级、导航后重应用自定义 CSS、打开 side pane 时 `evalContent` 的行为、
新增 key 的快照选择器 round-trip、AMO 兼容性；数据格式/schema 重置未测试。无 hdc /
Computer Use 连接。

## DRM 能力探测（0.1.40）

这是只做诊断、尚未开始 Gecko/DRM Kit bridge 的版本。设置页底部（**Open Gecko
diagnostics** 下方）新增 **Run DRM capability probe** 按钮，结果在多行状态块中直接显示。

探测包含两个独立检查：

1. **HarmonyOS DRM Kit**：从 `@kit.DrmKit` 导入 `drm`，调用
   `drm.getMediaKeySystems()` 并列出设备报告的插件名称与 UUID；随后分别调用
   `drm.isMediaKeySystemSupported('com.widevine.alpha')` 和
   `drm.isMediaKeySystemSupported('com.wiseplay.drm')`，即使设备有其他 DRM 插件也能看出
   是否缺少 Widevine。异常显示为 `DRM Kit error: ...` / `... query error: ...`。
2. **Gecko EME**：通过 `GeckoViewBoot.chromeJSCall('evalContent', ...)` 在当前 Gecko
   内容页执行：

   ```js
   navigator.requestMediaKeySystemAccess('com.widevine.alpha', [{ initDataTypes: ['cenc'] }])
   ```

   resolved 的 key system 或 rejection 名称写到 `window.__zenWidevineEme`，1.5 秒后第二次
   `evalContent` 读回。原始回复显示在 `Gecko EME:` 后。它与 HarmonyOS 结果独立：
   系统有插件不代表 Gecko 有 CDM backend。

如何解读：

- DRM Kit 列出 Widevine **且** Gecko EME 拒绝 → 设备有 provider，Gecko 需要按设计讨论
  接入 EME/CDM bridge。
- DRM Kit 未列出 `com.widevine.alpha` → Gecko bridge 到 DRM Kit 也没有 Widevine provider
  可调用；ArkWeb 播放仍需单独测试。
- Gecko EME 完成 `requestMediaKeySystemAccess` → 先检查是否意外自动下载到 CDM，
  再决定是否继续做 bridge。

实现文件：`BrowserPage.ets`（`runDrmCapabilityProbe`、状态 `drmProbeStatus`、Settings 回调
接线）与 `SettingsView.ets`（按钮、内联结果）。**Open Gecko diagnostics** 页面未改。

0.1.40 验证：干净构建 `BUILD SUCCESSFUL in 31 s 147 ms`；71/71 个任务；CodeLinter
退出码 0，`Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`。HAP 元数据
0.1.40 / 140；编译后的 ArkTS 含 `runDrmCapabilityProbe`、`getMediaKeySystems`、
`com.widevine.alpha` 与 `__zenWidevineEme`。HAP 5,135,960 字节，SHA-256
`7ba15606917e65ba90fb4f086944d200c7a2035424729d524c790cedadc1d2eb`。HSP
295,641,529 字节，SHA-256
`050b5ff2ddac8dcb7a499d8bc787f6e79bfc7760de34dcc3abea3b7c8f6af426`；omni.ja
不变：65,462,287 字节，SHA-256
`cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。

**尚未真机运行**：没有 hdc shell（`ECONNREFUSED`）或 Computer Use 会话，因此本版只添加
探测，不包含实际插件列表或 Gecko EME 结果。下一步是在目标设备上按 Settings 按钮，
并回报显示内容。

## F11 全屏实现与检查

源码层实现：

- `GeckoSurface.handleKey` 在把按键转发给 Gecko 之前消费 F11；隐藏的输入法
  `TextInput` 通过 `onKeyPreIme` 拦截 F11，GeckoSurface 根容器另有
  `onKeyEvent` 兜底。
- `BrowserPage` 根容器绑定了窗口级
  `.keyboardShortcut(FunctionKey.F11, [], ...)`。按 HarmonyOS 文档，只要窗口获焦，
  组件快捷键无论哪个子组件持有焦点都会响应；这是 F11 的主路径，上面按焦点分流的
  处理保留为兜底。根容器也注册了 `onKeyEvent`。
- `BrowserPage.toggleFullscreenFromKey` 把浏览器全屏与引擎的 HTML Fullscreen 回调
  合并到同一个 `fullscreenUi` 状态；对重复的 F11 按下事件做 300 ms 节流，避免键盘
  连发和事件冒泡导致来回切换。
- 进入全屏时隐藏边栏、工具栏、查找栏、面板、网页输入浮层，并关闭已打开的右键菜单。
  F11 和顶部居中的 `Exit fullscreen` 按钮共用 `exitFullscreen` 退出路径。
- 窗口切换调用 `Window.maximize(MaximizePresentation.
  ENTER_IMMERSIVE_DISABLE_TITLE_AND_DOCK_HOVER)`、`setWindowDecorVisible(false)`、
  `setWindowLayoutFullScreen(true)` 和系统栏开关；进入前记录窗口是否已最大化，退出时调用
  `recover()`，如果进入前是最大化状态，再用 `EXIT_IMMERSIVE` 恢复最大化。这些 API 在
  工程的 API 26 级别可用（沉浸式最大化 presentation 自 API 14 起提供）。

编译产物检查：

- HAP 的 `ets/modules.abc` 包含与 F11 相关的编译字符串，包括 `KEYCODE_F11`、
  `Exit fullscreen`、`setWindowDecorVisible` 和 fullscreen maximize 失败日志。
- 实现只使用已有的 Gecko fullscreen 回调 / `exitFullscreen` 桥；Gecko 引擎文件未改动。

尚未真机验证（沿用 0.1.2）：

- HarmonyOS PC 是否会在每种焦点状态下通过窗口级快捷键送达 F11，以及系统级按键
  分配是否会抢先消费 F11。
- 沉浸式最大化时标题栏与 dock 在目标设备上是否完全隐藏，悬停顶部热区是否也保持隐藏。
- 各种切换（浮动/最大化窗口按 F11、网页请求全屏、两者同时存在）退出后是否能恢复
  精确的窗口状态。
- 顶部居中的 `Exit fullscreen` 按钮覆盖在实时 Gecko 内容上时的位置与点击穿透行为。

## 英文界面检查

- 对 `entry/src/main/ets/**/*.ets` 的源码扫描：不再有中文用户可见界面字符串。仅剩的
  中文字面量都是有意保留、不会显示的查找键：迁移键（`个人`、`本地用户`）、旧标题
  `新标签页`/`Zen 起始页` 的映射、搜索引擎名称别名（`百度`、`谷歌`、`搜狗`、
  `360搜索`），以及 `BrowserPage.localizedMenuLabel` 中的引擎右键菜单标签分支
  （`geckoview.js` 输出的 11 个标签都会在显示前被匹配并替换）。
- `entry/src/main/resources/rawfile/zen-newtab.html` 已完全英文（`lang="en"`，标题
  `Zen Start Page`），包括 JS 问候语与日期格式。
- 浏览器外壳、工作空间切换器、书签、历史、下载、设置、页内查找、诊断页、隐私/恢复提示、
  错误信息、起始页以及 F11 的 `Exit fullscreen` 控件均已覆盖英文文案。
- OHOS Gecko 嵌入层在 `chrome/geckoview/content/geckoview.js` 里硬编码的中文页内右键
  菜单标签，由 `BrowserPage.localizeMenuItems` 在显示时映射为英文；菜单命令仍按引擎
  item id 执行。覆盖在新标签页打开链接、复制链接、保存/复制图片、复制选中文本、刷新、
  后退/前进、“更多”子菜单以及复制页面地址/标题。
- `EntryAbility.onCreate` 将应用偏好语言设为 `en-Latn-US`，使 HarmonyOS 资源和系统提供的
  选择器跟随英文应用语言（按 HarmonyOS 的应用级语言规则生效；应用自身硬编码的英文文案
  不需要重启）。
- 已有安装的数据迁移：工作空间 `个人` → `Personal`，旧默认标签标题显示为 `New Tab`，
  本地账户默认名 `本地用户` 映射为 `Local User`。
- 不属于应用可控范围：网页自身的标题/内容（例如本地化的 Netflix 页面标题）由站点提供。
- 同时修复了标签列表在 `Scroll` 中默认垂直居中的问题（补齐 `align(Alignment.TopStart)`），
  这正是 0.1.0 截图中标签出现在边栏中部的原因。

## 产物内容检查

HAP（`entry-default-unsigned.hap`）包含：

- `module.json`，版本 0.1.53（versionCode 142）；
- `ets/modules.abc`（ArkTS 编译产物，包含英文界面、F11 处理、透明轴事件层、触控板
  滚动、浮层触屏捏合处理、捏合桥调用、缩放权限 pref，以及图标使用的 `SymbolGlyph`
  系统资源引用、`setWindowLayoutFullScreen`、`setWindowSystemBarProperties`、
  `expandSafeArea`、`.backdropBlur` chrome 模糊、`animateTo` 与转场代码）；编译模块
  含 `backdropBlur`，`backgroundBlurStyle` 为 0、`backgroundEffect` 为 0，且不再有
  ArkGraphics3D `ZenGlassDepth` 层；还包含 `GECKO_HARMONYOS_SANS_PREFS` 启动
  `user.js` 字符串及其 `font.name.sans-serif.*`、`font.name-list.sans-serif.*` 条目，
  以及 `zenAppForeground`、`zenWindowActive`、`windowEvent`、
  `gfx.display.max-frame-rate`、`browser.sessionstore.interval`、
  `WEB_BACKGROUND_PAUSE_JS`、`__zenBgPaused` 等续航生命周期标记；还包含
  `setWindowDecorVisible(false)`、EntryAbility / F11 辅助函数中的
  `setWindowTitleButtonVisible(true, true, true)`、`getTitleButtonRect`、
  `zenTitleButtonTop`、`zenTitleButtonHeight`；不含 `windowBar`、
  `windowControlButton`、`windowMaximizeButton`、`zenWindowMaximized` 或
  `startMoving`（`windowStatusChange` 仅用于刷新标题按钮矩形）；不含
  `zen_ambient`、`windowTransparent` 或 `zenWindowTransparent` 标记/回退资源；
- `resources/rawfile/zen-newtab.html`（英文 Zen 起始页，9,825 字节）；
- 启动图标资源（`background.png`、`foreground.png`、`startIcon.png`）；
- 源码获取说明、NOTICE、许可证文本。

HSP（`gecko-default-unsigned.hsp`）包含：

- `libs/arm64-v8a/libxul.so`（184,293,544 字节）；
- `libs/arm64-v8a/libgeckoview.so`（97,160 字节）；
- `libs/arm64-v8a/libgecko_napi.so`（103,024 字节，已重新编译，含
  `dispatchMultiTouchEvent`）；
- `resources/rawfile/omni.ja`（65,454,896 字节，含 0.1.24 的
  `createPopupForContentWindow`、`__popup__`/`__popupclose__` chrome JS；SHA-256
  `39807588610b8f68fa7bc5aa747686ed0b0a6e39a5c6a6eda9d53ad2645099ca`）；
- 其余 Gecko 运行库（NSS、NSPR、mozjs 等）。

HAP 的 `module.json` 声明了 `ohos.permission.INTERNET`、
`ohos.permission.SET_WINDOW_TRANSPARENT`（主窗口容器透明的开放系统授权权限）、
`ohos.permission.kernel.ALLOW_WRITABLE_CODE_MEMORY` 和
`ohos.permission.kernel.DISABLE_CODE_MEMORY_PROTECTION`。后两项是 JIT 所需的 ACL 权限，
需要在签名 profile 中授权。本次 F11、触控板手势或轴事件层没有新增权限。HAP 需用
包含所请求权限的 profile 签名；窗口透明权限是系统授权，无需运行时弹窗。

## 静态检查

在清空签名的副本中运行 `CodeLinter`（该副本能得到完整报告）：
退出码 0，`Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`。告警均为
Fenwing 来源代码和 Zen 边栏中的性能/风格建议（循环内读取状态变量等）；没有 lint 错误。

## 未验证项与原因

1. **0.1.42 的安装/启动**：当前环境没有可用的 hdc shell（`hdc shell` 返回
   `ECONNREFUSED`），电脑控制权限被拒绝，用户签名材料又在可读范围之外。因此 0.1.42
   构建尚未签名、安装或重新截图确认。
2. **实时窗口透明与 `backdropBlur` 磨砂**：透明主窗口在
   `setWindowBackgroundColor('#00000000')` 与 `setWindowContainerColor` 之后是否
   真的透出桌面；`.backdropBlur` 能否通过透明窗口采样桌面（公开 API 语义是在
   当前窗口内采样），45–90% 染色在亮/暗壁纸和其他窗口上是否仍清晰可读；
   半透明标题栏文字是否可读；45–60% 染色在亮/暗壁纸上
   是否仍有足够对比度。还应临时拒绝该权限以确认回退底图路径。本轮没有适配减少动效
   或低端 GPU 降级。
3. **沉浸式系统栏与安全区**：`setWindowLayoutFullScreen(true)` 和透明系统栏颜色在
   目标设备是否生效（窗口化 PC 可能不显示系统栏；主要检查 Tablet/2in1）；
   `expandSafeArea` 是否只延伸背景而让工具栏/侧栏避开状态栏/导航栏；白色系统栏
   内容在壁纸上是否可读；F11 退出后边到边布局和透明系统栏是否恢复。
4. **环境玻璃与动效真机行为**：圆角网页裁剪是否可接受；160–280 ms 过渡是否平顺；
   实时/回退背景下建议与菜单是否保持足够对比度。
5. **Symbol 图标真机行为**：安装后的 HAP 能否正确解析并显示这些 HarmonyOS Symbol
   资源；Medium 字重与 12–20vp 尺寸层级在目标屏幕上的视觉平衡；新的可访问性标签是否
   被正确朗读。
6. **捏合真机行为**：浮层能否收到裸双指触摸并让合成 APZ 捏合在 2% 阈值后启动、在
   up/cancel/空闲后干净收尾、且不与 C 路径双倍缩放；`dispatchMultiTouchEvent` 是否
   能解析 libxul 符号，合成触控板批次是否能平滑、围绕指针缩放且不卡住。
7. **浮层真机行为**：透明浮层能否在真实设备收到轴事件和裸触摸；`HitTestMode.Transparent` 下
   所有触摸、拖动、悬停、点击、右键是否仍到达下方 XComponent；是否出现重复输入。
8. **触控板真机行为**：轴值单位/幅度、平滑滚动手感、横向滚动、50–300% 全页缩放按钮、
   捏合事件节奏及 END/CANCEL/500 ms 空闲收尾。
9. **触摸屏多点触控真机行为**：浮层合成捏合与引擎原生 C 触摸路径下的双指平移，以及
   网页应用的多点触控 DOM 事件。
10. **F11 真机行为**：不同焦点状态下的按键送达、沉浸式全屏与标题栏/dock 隐藏、退出后
   窗口状态恢复都需要真机验证。
11. **已有待真机确认项**：标签列表顶部对齐修复、`setAppPreferredLanguage` 的系统语言
   效果、新的英文文案以及已存数据迁移。0.1.0 截图确认了底层浏览器外壳、引擎渲染和
   起始页可以工作。
12. **自动化测试**：未运行 ohosTest，也没有新增设备测试。

## 建议的真机验收清单（签名 0.1.42 产物后）

- [ ] 使用同一签名安装 0.1.42 的 HAP + HSP。在 SoundCloud 登录 iframe 中点击
      Continue with Google 后，Sign in 对话框应显示**移动 Google 账号 UI**（不能空白）。
      先出现 about:blank 的弹窗随后应通过 __arkpopupnav__ 导航到 SoundCloud 生成的
      accounts.google.com OAuth URL。
      同时确认 Client Hints 改动后 Facebook/Apple 仍可登录，且 Sign in 窗口现在直接
      显示 provider 页面（不再先空 about:blank）；查看 hilog tag `ZenLogin` 的 page
      begin/end host 与 load error。
- [ ] 完成 Google 登录。`secure.soundcloud.com/web-auth-callback-google` 应调用 iframe 的
      `webOAuthCallback`，对话框由回调页的 window.close 关闭，原 SoundCloud 标签变为
      已登录（异步 OAuthSignIn 在 Gecko iframe 中继续）。若已有 Google 会话，再次登录
      可能在回传 token 后迅速关闭；不应再白屏或停在未登录状态。确认 Facebook/Apple
      回调也仍能完成。
- [ ] 设置 → Privacy → Browsing data：点 Clear History 后 History 面板与地址建议清空，
      书签/下载保留；点 Clear Cache 应显示 Cache cleared，页面仍能用且重载取新资源；
      点 Clear Cookies 后当前标签重载为未登录、各站点丢失登录 cookie。确认 Gecko 浏览
      和 ArkWeb 登录弹窗（Google/Facebook/Apple cookie）都被清。测试从未打开过登录
      弹窗时 ArkWeb cache 清理路径，以及存在私有/次级内容时；若 Gecko sanitize 失败，
      查看 hilog 的 `Gecko clearData(...) reply=` warning。
- [ ] 从地址栏和新标签页搜索框分别搜索 Netflix：两个 Bing 结果页都应显示英文
      （UK）导航及英国结果，即使设备 locale 或已有 Bing cookie 也不应出现
      国内版/国际版 菜单。
- [ ] 桌面布局：侧栏 280 宽、头部单行；back/forward/reload + bookmark/compact/
      private 以及圆角地址栏都在侧栏内；webview 上方没有工具栏，下方没有 Find/
      Input/zoom 或 Compact/Private 工具条。标签直接在地址区后开始，激活标签为象牙
      白，`+ New Tab` 位于标签之后。检查纯图标底部栏和当前面板高亮、compact 模式
      overlay、移入侧栏后地址栏的 focus/Enter，以及约 900px 宽度下的表现；原生标题
      按钮仍在右上角。
- [ ] 打开 MDN Pointer Events Multi-touch interaction demo（touch-action:none）：两根
      或三根手指应各自出现独立的 pointerdown/pointermove，而不是只剩一个指针；两指中
      抬起一指后剩余指针应继续移动（我们的 workaround 会再发 pointerdown）。确认不再
      需要旧的合成双指 pinch，且真实触屏 pinch 仍能缩放。检查 C 路径与 overlay 的重复
      move、pointerup 顺序、部分抬起后的 APZ 滚动/pinch，以及单指点击/滚动是否不变。
      触摸网页中也检查 `TouchEvent` 是否存在及 `navigator.maxTouchPoints`。
- [ ] 在触屏打开 MDN Pinch_zoom_gestures.html（touch-action:none）：#target 上两指
      按下必须各自触发 pointerdown；两手爪向外移动须把目标变粉、向内变浅蓝，两枚
      pointerId 的 pointermove 都应送达。确认 implicit pointer capture 使 move 留在
      #target 上，且浏览器页面缩放不会抢走手势。
- [ ] 打开设置按 **Run DRM capability probe**，回报整块内容：DRM Kit 插件名称/UUID、
      Widevine 与 WisePlay 支持布尔值、Widevine query error（如有）和 Gecko EME 结果。
      这是决定是否做 DRM Kit bridge 的输入。
- [ ] 打开侧栏星标 **Zen features**：输入 URL 测试右侧 Split View 与 Glance，确认左侧
      Gecko 页面仍可滚动，再使用 Open in tab；应用 CSS Zen Mod 并刷新确认重应用；导出/
      导入本地快照；在当前标签打开 AMO。
      查看 hilog tag `ZenLogin`：`login page url length`、`page begin host`、
      `page end host` 及任何 load error。若仍白屏，确认 iframe 钩子是否运行
      （出现 `__arkpopup__` 还是 `__popup__`），以及对话框收到的 URL 是否为 Google 账号地址。
- [ ] 点击 SoundCloud 登录提供方按钮（Google/Facebook/Apple）：应打开带原生装饰的
      “Sign in” 子窗口，内含 ArkWeb 提供方页面，可触摸、输入并完成登录。确认原
      SoundCloud 标签收到回调 postMessage 并变为已登录；用 X 关闭后 opener 仍可
      使用，再点登录能重新打开。确认主 Gecko 视图不被空白/干扰（不同于 0.1.26）。
      另测一个普通 window.open 网站和 target=_blank；检查 ArkWeb 中的 opener 域
      cookies 是否需要同步回 Gecko。
- [ ] 在浏览器处于后台/失焦时打开 HarmonyOS PC Control Panel：侧栏、工具栏、紧凑
      把手、搜索建议、右键菜单、查找栏、状态胶囊、缩放条和外侧留白应保持磨砂可读，
      而不是褪成普通透明染色。关闭面板后焦点正常；最小化浏览器应关闭模糊，恢复后
      模糊回来。若仍失效，请用日志确认 Control Panel 发送的是 `WINDOW_INACTIVE`
      （预期）还是 `WINDOW_HIDDEN`（会仍关闭模糊）。
- [ ] 在 SoundCloud（或其他 OAuth 测试页）点击 Google/Facebook/Apple 登录：应弹出一个
      **独立带原生装饰的 OS 窗口**，标题 “Sign in”，在主窗口上方居中浮动（带系统
      标题栏与关闭按钮）。其中应显示提供方登录页，而不是主页面副本或黑屏。在表单
      输入、完成登录，确认 opener 标签收到 postMessage、弹窗关闭后返回原页面。用
      系统 X 关闭另一个弹窗，确认主 Gecko 视图在原标签/尺寸恢复重绘（不黑屏/冻结）。
      关闭设置 → Allow pop-up windows 后弹窗应重新被拦截。
- [ ] 打开设置 → Content：“Allow pop-up windows” 应默认开启，重启后仍保留。点击
      SoundCloud 登录对话框的 Google/Facebook/Apple：不应再卡在 Gecko，也不应再显示
      “Please enable popup windows and try again.”（默认 `browser.link.open_newwindow=3`
      且 `dom.disable_open_during_load=false`）。再关闭该开关并重载/重启，确认
      window.open 重新被拦截。另测一个通用 OAuth 弹窗及普通 target=_blank。
- [ ] 在 SoundCloud 的 “Create an account or sign in” 对话框（或 Google OAuth 测试页）
      点击 Continue with Google/Facebook/Apple：不应再出现
      “Please enable popup windows and try again.”；应打开新的登录标签并渲染提供方
      页面。完成登录后确认原 opener 标签收到结果，弹窗调用 `window.close()` 后切回
      原标签。检查普通 target=_blank/新标签仍正常，带着弹窗关闭应用仍稳定。
- [ ] 点一下网页让浏览器获得焦点，确认网页四周不再是实心灰而是透出桌面；再点其他
      窗口，确认边框变为不透明深色 `#1A1A1A`（系统固定非焦点 alpha 为 FF，属预期）。
      若焦点窗口仍为实心，请记录 `setWindowContainerColor failed: code=… message=…`
      日志（201 权限、801 能力）并检查 `setWindowBackgroundColor` 是否失败。若焦点
      留白透出清晰壁纸，说明保留的组件级 `backdropBlur(30)` 没有采样到窗口外桌面；
      API-26 没有普通应用可用的公开窗口级模糊 API。
- [ ] 确认留白/chrome 后方不再出现旧的铜蓝环境渐变（HAP 已无 `zen_ambient.jpg`）。
      10vp 边框和顶部按钮带应显示真实桌面壁纸，并由 30 半径留白模糊呈现磨砂；若
      留白是纯色，说明设备的 `setWindowBackgroundColor('#00000000')` 失败（按用户
      要求已不再绘制任何回退图）。同时复查日志中可选的 `setWindowContainerColor`
      是否失败，以及 F11/失焦时的模糊门控。
- [ ] 对比侧栏/菜单玻璃和窗口 10vp 边框/留白（含顶部按钮带）：壁纸/渐变在该处应
      仍可见、但像右侧菜单玻璃一样被模糊；若边框仍是清晰的原始壁纸，说明目标
      合成器不向 ArkUI 背景采样暴露桌面（代码路径与侧栏模糊相同，跨窗口采样取决于
      OS）。检查 F11 时留白模糊消失、应用后台/窗口失焦时半径归零，再检查额外的
      GPU 开销。
- [ ] 紧凑模式下对比网页左右留白：两侧应均为 10vp（截图里左侧贴边、右侧内缩）。
      检查圆角以及打开/关闭侧栏浮层后的页面；普通侧栏模式保留侧栏偏移，F11 仍
      全出血。
- [ ] 确认普通模式下右侧**只显示原生最大化/最小化/关闭三键**：无应用内窗口栏、
      标题文字、拖动条、自绘按钮或重复图标。工具栏应从
      `getTitleButtonRect()` 预留区下方开始，不与其重叠也不出现多余空带；侧栏
      保持全高；原生标题栏/边框文字消失，应用玻璃背景覆盖窗口边缘。F11 应隐藏
      原生按钮，退出后恢复且只恢复这三个按钮。缩放和最大化/还原后检查矩形刷新，
      并在需要时使用系统任务栏/窗口管理器操作。
- [ ] 续航循环：打开带 CSS 动画的网页，前台停留（观察并测量），切到其他应用再回来、
      锁屏空闲，然后与 0.1.15 在相同工作负载下对比 Power & battery 用量。确认回来时
      模糊恢复；后台期间当前网页 rAF/CSS 动画暂停，音频/视频继续；存储守护回前台
      重启（日志为 120s 周期）；确认 60fps 上限下滚动手感可接受。
- [ ] 打开提供的 Bing 搜索页面（以及普通的 `font-family: sans-serif` 拉丁网页）：
      文字应以 HarmonyOS Sans 渲染，而不是原先的 Noto/其他无衬线字体；比较字形
      （`a`、`g`、`l`）是否与应用界面一致。打开 zh-CN 和 zh-TW 页面检查 SC/TC 字形；
      检查合成粗体与斜体是否清晰。显式 `@font-face` 或 web font 的页面应保留该字体
      （只改通用 sans-serif 默认）。
- [ ] 实时窗口透明生效时，对照左侧参考右键菜单检查侧栏、工具栏、浮层、底部控件和
      外留白：应是圆角深色半透明面板，背景被模糊、文字清晰。如果窗口后方的壁纸
      没有被模糊，说明此渲染器上的跨窗口采样未生效（ArkUI `backdropBlur` 只采样
      当前窗口）。
- [ ] 浏览及空闲时检查 GPU/耗电：整窗模糊层已移除，只有 8 个可见表面带模糊，窗口失焦/
      回到前台时半径应切到 0 再恢复。进入/退出 F11、切换标签，检查是否出现残留模糊
      或性能下降。
- [ ] 在 Tablet/2in1（或显示系统栏的模式）检查：状态栏/导航栏透明、图标文字为白色，
      环境/回退背景延伸到系统栏下方，工具栏/侧栏仍留在安全布局内；若可旋转/缩放，
      确认安全区边界仍正确。
- [ ] 按两次 F11：进入时系统栏隐藏、外壳消失；退出后半透明系统栏、边到边页面布局和
      正常 chrome 恢复，系统栏不应变回实色。
- [ ] 把窗口移到彩色壁纸和其他应用窗口上方：侧栏、工具栏和底部控制胶囊后面应出现
      **类似右键菜单的、带模糊背景的磨砂玻璃**，而不是固定的棕/蓝底图。如果只有
      染色随背景变化而壁纸细节仍清晰，说明此设备渲染器没有通过 `backdropBlur`
      采样桌面；窗口内回退的 ambient 图仍应被模糊。移动后方窗口检查模糊是否实时跟随。
- [ ] 普通模式：网页是内嵌圆角深色画布；10vp 外留白和 8vp 侧栏间隙显示实时桌面；
      半透明标题栏文字仍可读。
- [ ] 临时拒绝 `SET_WINDOW_TRANSPARENT` 或去掉权限构建：应用仍应以烘焙底图回退启动，
      不应出现白屏。
- [ ] 侧栏/工具栏文字和图标在半透明染色上保持可读；激活标签与工作区强调色可区分。
- [ ] 聚焦地址栏：边框/光晕有过渡；输入查询时圆角搜索建议卡淡入上移，可选行可点；
      失焦/导航后建议收起。
- [ ] 打开右键菜单：背景遮罩变暗，圆角玻璃卡片出现，行和快捷键可读，选择仍到达 Gecko。
- [ ] 切换紧凑模式：工具栏淡出/滑出且网页平滑扩展；移到左边缘显示半透明侧栏和遮罩，
      点击遮罩可以关闭；18px 边缘条悬停仍能触发。在网页加载时重复操作以确认没有
      卡住的尺寸/手势状态。
- [ ] 悬停标签并切换工作空间：强调色胶囊有动画，文字不抖动，Workspaces 切换器淡入/
      淡出，激活工作空间/标签状态正确。
- [ ] F11 全屏：无留白、圆角、底图或外壳残留；网页铺满窗口，退出后恢复环境玻璃布局。
- [ ] 工具栏：后退/前进、刷新/停止、搜索/隐私指示、书签、紧凑模式、隐私模式图标
      以 HarmonyOS Symbol 渲染，视觉字重一致，禁用/激活颜色清晰可辨。
- [ ] 边栏：工作空间箭头、新标签加号、关闭标签、当前工作空间勾选以及四个底部图标
      渲染正确；文案、点击区域和可访问性标签保持不变。
- [ ] 打开右键菜单和底部缩放条后，菜单箭头/勾选与缩放减/加图标显示正常。
- [ ] 加入透明浮层后，鼠标在网页内容上悬停/光标、左键点击、拖动选择、右键菜单仍正常。
- [ ] 触摸屏在网页内点按、单指平移、双指捏合与双指平移：原生多点触控路径没有被浮层
      阻断。
- [ ] 多点触控网页应用/画布：两个手指触点得到各自的 pointer/touch 位置，捏合不会产生
      重复或卡死事件。
- [ ] 在长网页上用触控板双指上下滑动：运动平滑、大致跟随手指、停止干净、没有反复跳动。
- [ ] 触控板横向滚动；对比纵向与横向速度。
- [ ] 触控板双指张合：原生 APZ 缩放跟随轴比例并围绕指针；不再整页重排；松手后
      缩放不冻结、不卡住。
- [ ] 在普通页面以及声明 `user-scalable=no`（或限制 `touch-action`）的页面，
      用触摸屏捏合放大/缩小：缩放跟随手指，并以捏合点为中心。
- [ ] 触摸屏两指跨距基本不变的双指平移不触发捏合；跨距变化超过 2% 后开始捏合，
      且不会双倍缩放。
- [ ] 触控板捏合超过初始比例再返回；连续快速重复捏合；若缺少 END，确认 500 ms 后
      收尾；捏合后立即滚动。
- [ ] 页面输入框/输入法激活时捏合；不丢输入，不出现滚动卡死。
- [ ] 快速双指滑动后立即捏合（以及反向顺序），确认没有混合/卡死手势状态。
- [ ] F11 浏览器全屏状态下捏合。
- [ ] 鼠标滚轮仍能正常滚动（直接路径未变）。
- [ ] 焦点在网页内容、地址栏及网页输入框时按 F11：界面外壳隐藏，网页铺满屏幕，
      标题栏/dock 隐藏；再次按 F11 恢复之前的窗口状态。
- [ ] 所有浏览器界面为英文：边栏、工作空间切换器、顶部工具栏、起始页、查找栏、
      书签/历史/下载/设置面板、诊断页。
- [ ] 已存的 `个人` 工作空间显示为 `Personal`；默认标签显示 `New Tab`。
- [ ] 标签列表紧接在 `Tabs` 标签下方，不再垂直居中。
- [ ] 起始页标题为 `Zen Start Page`；地址栏为空。
- [ ] 既有会话/工作空间数据在升级后仍保留。
- [ ] 系统文件选择器/保存对话框按应用英文语言显示（在系统支持的前提下）。
- [ ] 新建/关闭标签；关闭最后一个标签后自动补新标签并正常渲染。
- [ ] 工作空间：新建、切换、切回；标签隔离；重启恢复。
- [ ] 紧凑模式：进入/退出、左边缘悬停、Zen 标记点击、选标签后收起。
- [ ] 书签、历史、下载、设置；隐私模式进出。
- [ ] 右键菜单、新标签打开链接、输入法、文件选择、下载导出、全屏、页内查找、缩放按钮。
- [ ] 若测试带两条内核权限的 profile，检查 JIT/ACL 行为。

## 相关文档

- [README（中文）](../README.zh-CN.md)
- [上游与路线（中文）](UPSTREAM.zh-CN.md)
- [对应源码说明](SOURCE-OFFER.md)
- [引擎来源](../engine/PROVENANCE.md)

English version: [VERIFICATION.md](VERIFICATION.md).
