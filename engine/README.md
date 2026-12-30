# engine/ — Gecko 侧：基线、补丁、复现

这个目录回答：**当前的 `libxul.so`（176 MB）、`omni.ja`（62.4 MB）是从什么源码状态编出来的，怎么复现。**

## 基线

| 项 | 值 |
|---|---|
| 上游 | mozilla-central（Firefox `142.0a1`） |
| pinned commit | `5836a062726f715fda621338a17b51aff30d0a8c`（2025-07-08） |
| target | `aarch64-unknown-linux-ohos` |
| 工具链 | OpenHarmony 7 native SDK（clang/LLVM，API 26）+ Rust stable |
| 构建宿主 | WSL2 Ubuntu 24.04 |
| 当前构建树 | `obj-hw`（`--disable-webrtc`；`libxul.so` 3.48 GB 未 strip → 176 MB strip 后） |
| 旧构建树 | `obj-aarch64-unknown-linux-ohos`（11-17 基线构建，脚本里仍指向它） |
| 本快照时间 | 2026-12-15（WSL 源码 mtime 最新至当日 20:34，`obj-hw` dist/bin 20:27） |

## 补丁

```
patches/firefox-ohos-gecko-5836a06272.patch      5.9 MB   1145 个文件
patches/firefox-ohos-gecko-5836a06272.patch.gz   1.2 MB   （同一份，gzip）
```

### 0.1.24 登录弹窗的 omni.ja 覆写

`patches/zen-ohos-web-popup-0.1.24.patch` 是在上述整树补丁基础上、另行对
`omni.ja` 中两个 chrome JS 文件应用的运行时覆写（不是 WSL 整树补丁的一部分）：
移除 `geckoview.js` 里返回 `null` 的 `window.open` 替身，并让
`GeckoViewNavigation.createContentWindow` 在 `window.open` 时用同一 chrome
窗口里的新 `<browser>` 标签（带 `openWindowInfo`）作为新内容窗口。这样网页拿到
真正的 WindowProxy/opener，OAuth 回调的 `postMessage` 与 `window.close()` 才可用。
`omni.ja` 是 STORED（未压缩）zip；将上表整树补丁编出的 omni 解包后
`patch -p1 < engine/patches/zen-ohos-web-popup-0.1.24.patch` 并重打包即可复现。
当前仓库的 `gecko/src/main/resources/rawfile/omni.ja` 已包含此覆写。

### 0.1.28 的 ArkWeb 登录弹窗 chrome 覆写

`patches/zen-ohos-arkpopup-0.1.28.patch` 在 0.1.24 的 chrome JS 基础上再增加一层
`window.open` 拦截：`geckoview.js` 在页面加载后导出 `openImpl`，通知
`airweb-tab-state` `__arkpopup__` 并返回一个 `Cu.cloneInto` 到页面 compartment 的
WindowProxy stub（含 `closed`、`focus`、`blur`、`close`、`postMessage`）。
`OHOSChromeBridge.call` 新增 `deliverArkPopupMessage`（把 ArkWeb 回传的 JSON data
投递到原 opener 窗口）和 `markArkPopupClosed`（将 stub.closed 置 true）。
ArkTS 的 `WebLoginPopupPage` 使用 ArkWeb Web 组件显示登录页并把回调页的
`window.opener.postMessage` / `window.close()` 经 `zenPopupBridge` 转回。
当前 `omni.ja` 为 65,457,536 字节，SHA-256
`4847923735ff1ded5d6a049ee935d1d16f7d86bdf100e800d6c71e405dcd2f85`；两个补丁
（0.1.24 弹窗标签 + 0.1.28 ArkWeb 桥）都已包含。

### 0.1.30 的 iframe window.open 覆写

SoundCloud 的登录模态框实际位于跨域 iframe
`https://secure.soundcloud.com/web-auth?...&embedded_in_iframe=true` 内；0.1.28 的
`window.open` 替身只装在顶层 window，无法拦截 iframe 自己的 `window.open`。
0.1.30 把替身抽成 `ohosArkOpenHookForWindow`，并用
`Services.obs.addObserver(..., "document-element-inserted")` 对新文档安装，同时在
chrome 窗口用 400ms 的 `ohosArkStartFramePoll` 枚举 `TabManager._tabs` 各浏览器的
`contentWindow.frames` 兜底。这样从登录 iframe 点 Google 也会返回
WindowProxy stub、发 `__arkpopup__` 并打开 `WebLoginPopupPage`，且
`ohosArkPopups` 中记录的 opener window 是 iframe（`deliverArkPopupMessage` 会把
postMessage 送回去）。`patches/zen-ohos-arkpopup-frames-0.1.30.patch` 记录此差异。
当前 `omni.ja` 为 65,459,444 字节，SHA-256
`722bd45516ba0a041878f164b9447a15110ccbae0834b24237344080b6bd9c47`。

### 0.1.31 的 popup 导航覆写

SoundCloud 的 `secure.soundcloud.com/web-auth` 脚本先同步调用
`window.open("about:blank", "_blank", "width=450px,height=600px")`，之后在 provider URL
生成完成时调用 `popup.location.assign(providerUrl)`。0.1.30 的 WindowProxy stub 只有
`closed/focus/blur/close/postMessage`，没有 `location`，于是 assign 抛错，ArkWeb
对话框停在 about:blank 白屏。0.1.31 在 `geckoview.js` 的 `baseStub` 增加
`location.assign/replace`；它们通过 `sendNavigation` 发出
`airweb-tab-state` 的 `__arkpopupnav__`（`{id,url}`），并用 `new URL(target,
wwo.location.href).href` 规范化。`patches/zen-ohos-arkpopup-nav-0.1.31.patch` 记录
这一 34 行差异。当前 `omni.ja` 为 65,460,193 字节，SHA-256
`5996289de1cb2f79a2dba1064ed01b101eab4146ebec3f2ab85b2621eadec101`。

### 0.1.32 的关闭后迟到导航保护

0.1.32 在 `sendNavigation` 中增加 `if (!ohosArkPopups.has(id)) return;`：如果用户已经关闭登录
子窗口（`markArkPopupClosed` 已从 Map 删除该 id），provider URL 生成后才到来的
`popup.location.assign()` 不应再把 `__arkpopupnav__` 发出并重新打开窗口。补丁
`patches/zen-ohos-arkpopup-close-0.1.32.patch`。当前 `omni.ja` 为 65,460,271 字节，SHA-256
`98377c0238734f9ac4d588082880a5122666b73dec10d70a2cc8be8933dc85c7`。

### 0.1.33 的 SoundCloud webOAuthCallback 回调覆写

SoundCloud 的 `secure.soundcloud.com/web-auth-callback-google` 页先比较
`window.opener.location.origin` 与 `https://secure.soundcloud.com`，再调用
`window.opener.webOAuthCallback(payload)`，最后 `window.close()`。0.1.32 的假 opener 只有
`closed/postMessage/close/focus/blur`，缺 location 和 webOAuthCallback，导致回调被拒绝
且页面立刻关闭。0.1.33 的 geckoview.js 在 `deliverArkPopupMessage` 中：若 opener iframe
有 `webOAuthCallback`，把 data 用 `Cu.cloneInto` 后直接调用它；否则派发带真实 origin、
`source: entry.stub` 的 MessageEvent（再回退 postMessage）。补丁
`patches/zen-ohos-oauth-callback-0.1.33.patch`。当前 `omni.ja` 为 65,461,371 字节，
SHA-256 `3939d2934513ebfb068b4b253671b58eac6a22872e40656cf172e692c9761e22`。

### 0.1.34 的 clearData 桥

`patches/zen-ohos-clear-data-0.1.34.patch` 在 geckoview.js 的 `OHOSChromeBridge.call` 增加
`clearData` 方法：根据 `{history, cache, cookies}` 调用
`Sanitizer.sanitize(items, { ignoreTimespan: true })`，立即返回 `{"ok":true}`（清理在 Gecko 内
异步完成）。ArkTS Settings→Browsing data 的三个按钮经此桥清 Gecko 数据；历史同时清
BrowserDatabase，缓存/ Cookie 同时调用 ArkWeb 的 `removeAllCache(true)` /
`clearAllCookiesSync()`。当前 `omni.ja` 为 65,462,287 字节，SHA-256
`cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`。

这是**整树快照**：对 `5836a062` 检出的完整 diff（含所有未提交新文件，如 `dom/media/platforms/ohos/`、
`widget/openharmony/`、`ports/ohos/`）。相对 v1.3.0（1139 文件），v1.4.0-dev.24 新增/更新了：

- **硬解修复**（`OHOSVideoDecoder.{h,cpp}`、`OHOSDecoderModule.cpp`、`moz.build`、`MediaFormatReader.cpp`、
  `MediaDecoderStateMachine.cpp`、`MediaChangeMonitor.cpp`）：HEVC `codec_config`（hvcC/avcC）透传、
  输出 stride/对齐与实际尺寸、样本队列背压模型、帧队列上限 4、`mFrameMutex`、`mShuttingDown`、
  libyuv NV12→I420、AVBuffer 回调生命周期处理；
- **B 站/WebGL2 兼容**：`nsHttpChannel.cpp` 的 URL 子串黑名单（`ohos.content.blocked_url_substrings`，
  默认拦 `search.bilibili.com` 的 `gentleman/polyfill.js`）、桌面 UA、JS 基线；
  `mobile/shared/chrome/geckoview/geckoview.js` 与 `browser/base/content/ohos-chrome-bridge.js` 的
  `window.open` 覆盖与 `evalContent` 调试通道；
- **日志门控/诊断**：`ports/ohos/geckoview.cpp`、`nsprpub/pr/src/io/prlog.c`、`xpcom/build/Omnijar.cpp`、
  `nsChromeRegistryChrome.cpp`、`ScriptLoader.cpp`、`GlobalStyleSheetCache.cpp`、`OHOSView.cpp`、
  `OHOSNativeWindowBridge.cpp`、`nsBaseAppShell.cpp`、`message_pump_ohos.cc`、`ohos_probe.rs`、
  `renderer/upload.rs`、`mozglue/static/rust/wrappers.cpp`、`nsResProtocolHandler.cpp`、
  `DefaultCLH.sys.mjs` 等（详见 WSL 树与审计文档）。

> ⚠️ 审计（12-15 中午）指出：最终二进制里仍有调试残留（如 `[TEST]` 无条件写 `gecko_nspr.txt`、
> 权限放宽、`platform.ini` BuildID 不一致等）。补丁是**如实快照**，不是清理后的发布版源码。

### 为什么是整树补丁而不是提交序列

WSL 的 Gecko 树是浅克隆 + 未提交工作区（1 个 commit，约 1145 个改动文件），没有可移植的提交历史；
社区 `ohos_gecko` 的拆分补丁是 CRLF 且上下文漂移，不能干净 `git apply`。所以发布的是**能精确重建
本工程内核树的整树 diff**：不漂亮，但可验证、可复现。

## 已验证

2026-12-15 用**只读**方式重新生成并验证（不修改 WSL 的 index/工作区）：

```
HEAD=5836a06272
changed files: 1145
apply to pristine 5836a062 checkout: APPLY_OK
compared=1145 mismatches=0
```

## 应用

```bash
git clone --filter=blob:none --no-checkout https://gitee.com/mirrors/gecko-dev.git gecko
cd gecko
git fetch --depth 1 origin 5836a062726f715fda621338a17b51aff30d0a8c
git checkout 5836a062726f715fda621338a17b51aff30d0a8c
git apply -p1 /path/to/engine/patches/firefox-ohos-gecko-5836a06272.patch
```

或直接跑 [`apply-port.sh`](apply-port.sh)。

## 构建

```bash
# 依赖：OHOS native SDK（/opt/ohos-sdk/native）、Rust、clang、python3、autoconf 等
cp /path/to/engine/mozconfig ./mozconfig
export OHOS_SDK_NATIVE=/opt/ohos-sdk/native
MOZ_OBJDIR=$PWD/obj-hw ./mach build -j$(nproc)    # 当前硬解构建在 obj-hw
```

> 裸 `./mach build` 默认写旧 objdir `obj-aarch64-unknown-linux-ohos`（11-17 构建），不会更新 `obj-hw`。

产物在 `obj-hw/dist/bin/`：`libxul.so`（约 3.48 GB 未 strip）、`libgeckoview.so`、
`libnspr4/libnss3/libgkcodecs/libmozjs…` 等运行时依赖。

### 瘦身与注入（P2-3 / JIT）

```bash
bash ../scripts/p23-strip.sh          # 全量 llvm-strip --strip-unneeded
llvm-objcopy --add-section .permission=ports/ohos/permission.json \
             --set-section-flags .permission=readonly libxul-stripped.so libxul-jit.so
```

> ⚠️ **不要盲目重跑本地 staging 脚本**：`stage-hw-libxul.sh` 会原地 strip 并可能覆盖 3.48 GB
> 未 strip 备份与当前库；`build-omni.sh` / `stage-engine.sh` 仍指向旧 objdir。审计文档 §2.2/§5 有详细说明。

### omni.ja

当前为 **STORED**（62.4 MB，5384 条目，2026-12-15 重打）。P2-3 试过 deflate（约 20 MB）可正常加载，
但当前构建未使用；要换回需整包重打、替换并重新验证：

```bash
cd obj-hw/dist/bin
zip -6 -r -X /tmp/omni.ja chrome defaults components modules res actors hyphenation localization dictionaries \
  platform.ini chrome.manifest greprefs.js application.ini
cp /tmp/omni.ja /path/to/app/gecko/src/main/resources/rawfile/omni.ja
```

## 来源与归属

见 [PROVENANCE.md](PROVENANCE.md)。
