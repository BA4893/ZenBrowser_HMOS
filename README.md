# Zen Browser for HarmonyOS PC

**Community port preview · Gecko 142 engine · native ArkTS chrome**

> Unofficial project. Not affiliated with, sponsored by, or endorsed by the Zen Browser team or Mozilla Foundation.

This project brings Zen Browser's core browsing experience to HarmonyOS PC: a vertical tab sidebar, workspaces, and compact mode. Web pages are rendered by a real **Gecko 142** engine shipped in the `gecko` HSP, not by the system ArkWeb/Chromium `Web` component.

This first port takes the **"reuse the existing OHOS Gecko engine port, rebuild Zen's defining interactions in ArkTS"** route. Zen Desktop's browser chrome (Firefox's desktop XUL chrome) is not compiled into this app. Current Zen releases are based on Firefox 162, while the reusable OHOS Gecko port is based on Gecko 142. Compiling Zen's frontend directly would mean rebasing the large OHOS port to Zen's Firefox baseline and adding desktop-chrome window support. See [docs/UPSTREAM.md](docs/UPSTREAM.md).

- Delivered in this pass: Gecko engine integration, a Zen-style native shell, workspaces, vertical tabs, compact sidebar, an F11 fullscreen toggle, native pinch zoom for touchscreen and touchpad, touchpad smooth scrolling, multi-touch gesture routing for the Gecko surface, HarmonyOS Symbol iconography for native chrome, a live transparent glass UI over the desktop with HDS-style motion, a local Zen start page, launcher branding, build tooling, and provenance docs.
- Not included: signed packages. The initial 0.1.0 build was installed and visually checked on a HarmonyOS PC; the 0.1.43 build (English UI, F11 fullscreen, native pinch zoom, touchpad gestures, touchscreen pinch routing, HarmonyOS Symbol icons, live-transparent `backdropBlur` frosted-glass UI, transparent edge-to-edge system bars, HarmonyOS Sans default sans-serif web font, foreground/background battery optimizations, borderless window chrome with only the native title buttons, symmetric compact-mode webview gutters, frosted window-border gutters, no ambient-gradient fallback, valid active-transparent container color, native window.open/opener sign-in popups, Allow pop-up windows setting, floating OS sign-in subwindow, Control Panel keeps chrome frosted, ArkWeb login popup dialog) is compile-verified and still needs a device reinstall/signing check.
- Build verification: clean build succeeded and produced an HAP and an HSP. See [docs/VERIFICATION.md](docs/VERIFICATION.md).

## Current features

Unless noted otherwise, the capabilities marked "code-ready" either come from Fenwing's device-tested shell or were added in this pass. **This delivery has been compile-verified only**; the rewritten Zen UI has no device-run evidence yet.

| Capability | Status | Notes |
|---|---|---|
| Real Gecko 142 rendering | Integrated | `libxul.so`, `libgeckoview.so`, and `omni.ja` from Fenwing v1.4.0-dev.24, composited via an XComponent surface |
| Web content sans-serif font | Code-ready | The startup profile `user.js` sets Gecko's generic sans-serif name/name-list prefs to the system HarmonyOS Sans families before the engine starts: `HarmonyOS Sans` for x-western, x-unicode and x-cyrillic, with `HarmonyOS Sans SC` as the CJK fallback; zh-CN uses `HarmonyOS Sans SC`, zh-TW/zh-HK use `HarmonyOS Sans TC`. Serif, monospace and other language-specific script fonts are unchanged |
| Vertical tab sidebar | Code-ready | Native ArkTS tab list scoped to the active workspace |
| Workspaces | Code-ready | Create and switch, per-workspace accent color; tab membership persists in `session.json`, workspace catalogue in `zen-workspaces.json` |
| Compact mode | Code-ready (simplified) | Hides sidebar and toolbar; move the pointer to the left edge or tap the top-left Zen mark to reveal the sidebar. The webview keeps equal 10vp left/right gutters when compact (previously left 0 / right 10). No floating omnibox yet |
| Zen start page | Code-ready | Local `zen-newtab.html`, works offline, with a search box and quick links |
| Zen-style toolbar | Code-ready | Back, forward, reload/stop, address field, go, bookmark, compact, private |
| Chrome iconography | Code-ready | ArkUI `SymbolGlyph` with HarmonyOS system Symbol resources (`sys.symbol.*`) for toolbar, sidebar, tabs, menu markers, zoom strip, and accessibility labels. Icons are font-weighted vector glyphs instead of Unicode characters (back, forward, reload/stop, search, private, bookmark, sidebar, add, close, history, downloads, settings, chevrons, checks) |
| Live transparent glass UI and motion | Code-ready | The window content is made transparent with `SET_WINDOW_TRANSPARENT`, and the native window decor and native title buttons are hidden for borderless chrome; `setWindowLayoutFullScreen(true)` lets the page draw behind transparent status/navigation bars, and the root `Stack` uses `expandSafeArea(SYSTEM, TOP/BOTTOM)` so decorative backgrounds bleed while interactive children keep safe layout. `backgroundBlurStyle` and `backgroundEffect` remain absent. Frosted glass uses ArkUI `.backdropBlur(radius)` with translucent RGBA tints on eight visible glass surfaces: sidebar 30, toolbar 24, compact handle 20, suggestions 26, context menu 32, find bar 20, status pill 18, zoom strip 22; hairline borders, rounded corners and shadows remain. In addition, a full-window transparent gutter pass at radius 30 frosts the wallpaper visible around the webview and behind the chrome; it exists only when not in F11 fullscreen and drops to radius 0 only when the window is hidden/minimized/destroyed; losing focus to Control Panel or another window keeps the frost active. The 0.1.13 ArkGraphics3D Blend-depth layer was removed because `Blend` only alpha-blends 3D material and did not give the context-menu frosted look. ArkUI `backdropBlur` samples the visual content behind the component within the current window; whether a transparent window also samples the desktop through the compositor is renderer-dependent and not device-verified. An inset rounded webview, workspace-accent tabs, animated focus rings, fade/slide popovers and a slide-in compact sidebar complete the HDS-style motion. The baked ambient-gradient fallback was removed in 0.1.22 so it cannot cover the live desktop transparency/blur. In 0.1.23 the main-window container is set with the valid active `#00000000` / inactive opaque `#FF1A1A1A` pair (the OS fixes inactive alpha to FF), which is required for the focused window to become transparent. Component-level `backdropBlur` still cannot be guaranteed to sample the OS desktop behind the window; window-level blur APIs are system-only |
| Borderless window with native title buttons | Code-ready | `loadContent` succeeds → `setWindowDecorVisible(false)` removes only the native title bar/frame and `setWindowTitleButtonVisible(true, true, true)` keeps the native maximize/minimize/close buttons on the right. No in-app title bar, title text, drag strip or custom window buttons are drawn. `getTitleButtonRect()` publishes the OS title-button bounds to `zenTitleButtonTop`/`zenTitleButtonHeight`; the main content top padding reserves that area (the sidebar remains full height; no overlap with the toolbar). F11 hides the native buttons; the F11 exit/recover/maximize helper restores them. |
| Battery and lifecycle efficiency | Code-ready, unmeasured | `onForeground`/`onBackground` and `windowEvent` drive `zenAppForeground`, `zenWindowActive` and the new `zenWindowVisible`: all nine blur passes drop to radius 0 only when the window is hidden/minimized/destroyed (`WINDOW_HIDDEN`/`WINDOW_DESTROYED`), so Control Panel or another window taking focus does not strip the chrome frost. The gutter pass is omitted in F11 fullscreen. Background page-animation pause still follows `zenAppForeground`. The storage guard interval was raised from 30s to 120s, stops while backgrounded, and no longer recursively sizes the whole files directory every tick (the app-cache scan runs every 8th tick). Backgrounding queues the active page's `requestAnimationFrame` callbacks and pauses running CSS/Web Animations, restoring them on foreground; audio, video and timers are left running. `user.js` caps `gfx.display.max-frame-rate` at 60 and sets `browser.sessionstore.interval` to 60s. No public full-engine suspension API was available, and actual battery savings still need a device measurement |
| Session restore | Code-ready, unverified | On by default in this port. Fenwing's release disabled it due to known restart issues; `noresume` launch parameter reverts to a clean start |
| Bookmarks, history, downloads, settings | Inherited | Available from the sidebar footer and panels |
| Find in page, zoom, IME, download export, file picker | Inherited | From Fenwing; find/zoom remain on the slim bottom strip |
| Fullscreen (F11) | Code-ready | F11 toggles browser fullscreen; content-requested fullscreen shares the same state. Chrome is hidden, the window enters immersive fullscreen and is restored on exit |
| Multi-touch gesture routing | Code-ready | A hit-test-transparent ArkUI overlay above the XComponent receives touchpad/wheel axis events and observes two-finger touchscreen pinch; both feed Gecko's native APZ path through a small `libgecko_napi` bridge (ArkUI sends JS handlers on an XComponent with `libraryname` through the C API only). The XComponent's native C-API multi-touch path remains in place |
| Touchpad scrolling | Code-ready | Two-finger swipe axis deltas received by the transparent axis overlay are converted from vp to Gecko wheel units and coalesced per frame before entering Gecko's native APZ smooth-scroll path |
| Pinch-to-zoom (touchscreen + touchpad) | Code-ready | Touchscreen pinch is detected from the overlay's two-finger touch stream; touchpad `AxisEvent.axisPinch` supplies the same ratio. Both are dispatched as a synthetic two-pointer touch batch to Gecko's APZ pinch bridge, anchored at the gesture centre, instead of reflowing the page with `setFullZoom`. `browser.ui.zoom.force-user-scalable` lets pinch zoom through pages that disable user scaling. The bottom zoom strip remains the explicit 50–300% full-page zoom control |
| Context menus, open link in new tab | Inherited | Gecko chrome callbacks plus an ArkTS menu overlay |
| Web sign-in popups (`window.open`) | Code-ready (ArkWeb dialog) | `geckoview.js` intercepts `window.open`, returns a content-visible WindowProxy stub, and publishes `__arkpopup__ {id,url}`. BrowserPage opens a separate decorated OS subwindow hosting `WebLoginPopupPage` with an ArkWeb `Web` component. The dialog injects `window.opener`/`window.close` shims at document start and registers the `zenPopupBridge` JS proxy; callback `opener.postMessage(data)` is forwarded through `OHOSChromeBridge.deliverArkPopupMessage` to the Gecko opener tab via `window.postMessage`, and dialog close sets `stub.closed` via `markArkPopupClosed`. Settings → Content → Allow pop-up windows (default on) controls `dom.disable_open_during_load`; `browser.link.open_newwindow=3`/`setIntPref` and the 0.1.24 Gecko popup path remain but are bypassed by the ArkWeb shim |
| Zen Split View / Glance / Zen Mods / Sync / extension store | Partial frontend MVP | 0.1.41 adds a Zen features panel from the sidebar star: a right-hand ArkWeb Split View/Glance pane beside the live Gecko page; persistent custom-CSS Zen Mods injected into the active Gecko page (`evalContent`); local Sync snapshots via the existing export/import file flow; and an extension-store entry that opens addons.mozilla.org. Installing WebExtensions and Firefox Account cloud sync still need embedder support |
| Zen Desktop's original XUL UI | Not used | The OHOS engine currently hosts a GeckoView-style embedder, not Firefox desktop chrome |
| Light theme, custom theme colors | Initial implementation (0.1.42) | Settings → Appearance switches Dark/Light and sets a custom accent hex (`browser.appearance.accent`, default `#E7C59A`). Light mode inverts the sidebar/toolbar and data panels with a light backing, and uses the accent for the active-tab glyph, focused address border and main-content border. Transient menus/popup dialogs and some overlay surfaces still use the dark palette; this is not a full dual-palette rewrite. |
| UI language | English | Browser chrome, start page, panels, and diagnostics are English; the app-preferred language is set to English so HarmonyOS resources and system-provided UI follow |
| Keyboard shortcuts (Ctrl+T / Ctrl+L, etc.) | Implemented (0.1.43) | Window-level `.keyboardShortcut` bindings plus KeyEvent fallback: Ctrl+T new tab, Ctrl+L focus address, Ctrl+W close tab, Ctrl+R / Ctrl+Shift+R / F5 reload, Ctrl+F find, Ctrl+D bookmark, Ctrl+H history, Ctrl+J downloads, Ctrl+Tab / Ctrl+Shift+Tab cycle tabs (KeyEvent path), F11 fullscreen. Ctrl+L opens the compact sidebar and requests focus on the address field. |
| Multi-process isolation, crash reporting, DRM | Not implemented | Inherited embedder limitations |

Engine limitations inherited from Fenwing: single process, single EGL surface; WebGL2 disabled by default to avoid `EGL_BAD_PARAMETER` on the target device; no crash reporting; ~284 MB HSP; JIT requires an ACL-signed profile and otherwise falls back to the interpreter. Gecko 142 predates the Firefox 162 baseline used by Zen 1.28b and is not a current security baseline. **Do not treat this preview as a daily-driver browser until the engine baseline is upgraded and the port is device-tested.**

The interface is fully English. The app-preferred language is set to English on startup so HarmonyOS resources and system-provided pickers follow the app language; an in-app language picker is not exposed yet.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│ entry HAP (ArkTS / ArkUI, Stage model, API 26, arm64-v8a)   │
│                                                             │
│ EntryAbility ─ stages omni.ja and zen-newtab.html           │
│      │                                                      │
│ BrowserPage ─ tab model, session, workspaces, panels, menus │
│   ├─ ZenSidebar  vertical tabs / workspaces / compact mode  │
│   ├─ ZenToolbar  address field and navigation controls      │
│   ├─ GeckoSurface ─ XComponent(SURFACE) + input/IME bridge  │
│   └─ WorkspaceStore (zen-workspaces.json)                   │
│                                                             │
│ BrowserDatabase, SettingsRepository, SessionStore and the   │
│ bookmarks/history/downloads/settings views are inherited    │
└──────────────────────────┬──────────────────────────────────┘
                           │ NAPI (libgeckoview.so)
┌──────────────────────────▼──────────────────────────────────┐
│ gecko HSP (Gecko 142 / OHOS port)                           │
│   libxul.so  libgeckoview.so  libgeckoxcomp.so  NSS/NSPR... │
│   omni.ja                                                    │
│   one nsWindow + multiple <browser> GeckoView-style host    │
└─────────────────────────────────────────────────────────────┘
```

Key files:

- `entry/src/main/ets/pages/BrowserPage.ets`: shell page; coordinates workspaces, tabs, and Gecko session mapping.
- `entry/src/main/ets/components/ZenSidebar.ets`: vertical tabs, workspace switcher, compact sidebar overlay.
- `entry/src/main/ets/components/ZenToolbar.ets`: Zen-style address field and navigation controls.
- `entry/src/main/ets/model/WorkspaceModels.ets`, `service/WorkspaceStore.ets`: workspace model and persistence.
- `entry/src/main/resources/rawfile/zen-newtab.html`: local start page.
- `gecko/`: Gecko HSP facade, prebuilt runtime libraries, `omni.ja`, and the small `libgecko_napi.so` bridge.
- `engine/`: Fenwing's Gecko OHOS port patch and build instructions (MPL-2.0).

## Build

Requirements:

- HarmonyOS SDK / DevEco Studio with API 26 (project target/compatible SDK: 26.0.0);
- device types `2in1` (HarmonyOS PC) and `tablet`;
- ABI `arm64-v8a`;
- a writable `HOME` for hvigor/ohpm caches.

### Command line

```bash
export DEVECO_HOME=/path/to/command-line-tools   # contains node, hvigor, ohpm, sdk
./scripts/build.sh
```

The script runs `ohpm install --all`, then `hvigor assembleHsp assembleHap --no-daemon`. If the current `HOME` cannot create dotfiles, it falls back to `DSHM_SANDBOX_HOME` or a project-local `.build-home`. On DSHM PC, `DEVECO_HOME` defaults to `/data/service/hnp/hmos-clt.org/hmos-clt_1.0.0`.

If the Gecko runtime has not been staged yet (for example after extracting the
source archive), the script first runs `scripts/stage-engine.sh`. That script
downloads Fenwing's pinned `fenwing-engine-1.4.0-dev.24.zip`, verifies SHA-256
`42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6`, and copies
the libraries, native link libraries, headers, and `omni.ja` into `gecko/`. To
use an existing download instead, set `ZEN_ENGINE_ZIP=/path/to/fenwing-engine-1.4.0-dev.24.zip`.
The delivered workspace and unsigned artifact bundle already include the staged
engine.

If a working copy contains a local DevEco `signingConfigs` profile, hvigor will try
to sign with it; this command-line build path needs those credentials to be readable.
The distributed source archive ships without signing material and is intended for
unsigned builds; use DevEco Studio (or a machine with your signing profile) to
produce signed HAP/HSP packages.

### DevEco Studio

1. Open the project root in DevEco Studio and sync.
2. Configure a local signing profile under **File > Project Structure > Signing Configs** (no signing material is included).
3. Build the `entry` HAP and `gecko` HSP together.

### Signing and ACL

The distributed source and artifact packages contain no signing material; without a local `signingConfigs` profile, command-line builds only produce `*-unsigned.hap` / `*-unsigned.hsp`, which cannot be installed as-is. A working copy may contain a device-specific DevEco auto-signing configuration; keep it private. JIT additionally needs ACL approval for these permissions, which are declared in `module.json5`:

- `ohos.permission.kernel.ALLOW_WRITABLE_CODE_MEMORY`
- `ohos.permission.kernel.DISABLE_CODE_MEMORY_PROTECTION`

An ordinary debug signature still runs the app but forces Gecko into interpreter mode. With your own signed artifacts, install them with (example):

```bash
hdc file send entry-default-signed.hap /data/local/tmp/
hdc file send gecko-default-signed.hsp /data/local/tmp/
hdc shell bm install -p /data/local/tmp/entry-default-signed.hap /data/local/tmp/gecko-default-signed.hsp
```

If session restore causes trouble, start the ability with the `noresume` launch parameter (`--ps noresume 1` in a debug launch) to start from one clean tab.

## Using the shell

- **Workspace name (top-left):** opens the workspace switcher; select a workspace or create a new one. Each workspace owns its tabs and accent color.
- **+ New tab:** creates a tab in the current workspace.
- **✕ on a tab:** closes it; closing the last tab of a workspace automatically creates a fresh one there.
- **Sidebar footer:** bookmarks, history, downloads, settings, compact mode, private browsing.
- **Compact mode:** the sidebar and top toolbar hide. Move the pointer to the left edge or tap the Zen mark in the top-left corner to reveal the sidebar. Choosing a tab collapses it; “Exit compact” restores the full chrome.
- **Fullscreen:** press **F11** to toggle browser fullscreen. The sidebar, toolbar, find bar, and panels hide, and the window enters immersive fullscreen. Press **F11** again or click **Exit fullscreen** to restore the previous window state. If a page itself requested fullscreen (for example a video), F11 also leaves that state.
- **Touchpad:** swipe with two fingers to scroll (vertical and horizontal); the delta is normalized and handed to Gecko's smooth-scroll animation. Pinch out/in for native pinch zoom anchored under the pointer. **Touchscreen:** pinch with two fingers; the overlay observes the touch stream and drives the same native APZ pinch bridge. Pinch zoom is allowed even on pages that declare `user-scalable=no` or restrict `touch-action`. Pinch gestures are recognized while the pointer is over the webview. Axis events come from the hit-test-transparent layer because an XComponent created with `libraryname` routes its JS pointer events through the C API; the XComponent's native C-API multi-touch path also remains active. The bottom zoom strip is still the explicit 50–300% full-page zoom control.
- **Address field:** Enter or “Go” navigates. `about:newtab` is shown by the local Zen start page and appears as an empty address field.

## Upstream, provenance, and licensing

- **Zen Browser:** <https://github.com/zen-browser/desktop> / <https://zen-browser.app/>. This port references its public product design (workspaces, vertical tabs, compact mode) and public theme tokens; it does not compile Zen's desktop XUL frontend. At the time of writing, the latest release is `1.28b` (based on Firefox 162.0.2, 2026-12-23).
- **Fenwing:** <https://github.com/qiorz/fenwing>. The OHOS Gecko 142 port and browser shell foundation, MPL-2.0. Used engine binaries: v1.4.0-dev.24, release asset SHA-256 `42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6`. Portions of Fenwing's ArkTS shell are reused and modified.
- **Gecko / SpiderMonkey / NSS / NSPR:** Mozilla Foundation, MPL-2.0, baseline `5836a062726f715fda621338a17b51aff30d0a8c` (Gecko 142.0a1). The OHOS patch is included at `engine/patches/firefox-ohos-gecko-5836a06272.patch`.
- **ohos_gecko-opensource:** <https://gitcode.com/OpenHarmonyPCDeveloper/ohos_gecko-opensource>, MPL-2.0; the basis of Fenwing's OHOS platform layer.
- The launcher icon rasterizes Zen's public three-ring mark. The Zen name and mark belong to their owners and identify the project being ported; no official cooperation is implied.

Added/modified source is released under **Mozilla Public License 2.0**, see [LICENSE](LICENSE). Engine binary source availability, third-party components, and trademark notes:

- [NOTICE.en.txt](NOTICE.en.txt) (English) / [NOTICE](NOTICE) (Chinese) — English summary: this is an unofficial Zen UX port built on Fenwing's Gecko 142 OHOS engine, MPL-2.0; engine binaries come from Fenwing v1.4.0-dev.24 with source at the pinned mozilla-central revision plus `engine/` patch; FFmpeg/libvpx are dynamically linked under LGPL-2.1+/BSD-3-Clause.
- [docs/SOURCE-OFFER.en.md](docs/SOURCE-OFFER.en.md) (English) / [docs/SOURCE-OFFER.md](docs/SOURCE-OFFER.md) (Chinese; English section below)
- [docs/THIRD-PARTY-NOTICES.md](docs/THIRD-PARTY-NOTICES.md)
- [engine/PROVENANCE.md](engine/PROVENANCE.md)

**Source offer (English):** this repository contains the complete shell source and the OHOS Gecko patch. To rebuild the engine, check out mozilla-central at `5836a062726f715fda621338a17b51aff30d0a8c`, apply `engine/patches/firefox-ohos-gecko-5836a06272.patch`, and use the configuration in `engine/`. The prebuilt binaries are exactly Fenwing's `fenwing-engine-1.4.0-dev.24.zip`; see <https://github.com/qiorz/fenwing/releases/tag/v1.4.0-dev.24> and its SOURCE OFFER. FFmpeg and libvpx are dynamically linked and unmodified; their sources are at <https://ffmpeg.org> and <https://chromium.googlesource.com/webm/libvpx>.

## Verification and open items

- Build-verified; no devices. See [docs/VERIFICATION.md](docs/VERIFICATION.md).
- The 0.1.43 verification build used a copy with no signing material because the local DevEco signing credentials were not readable from the build sandbox; its outputs are unsigned. No usable `hdc shell` was available for device verification, and the host's computer-control permissions were denied.
- **0.1.43 keyboard shortcuts:** added window-level keyboardShortcut bindings for Ctrl+T (new tab), Ctrl+L (focus address field), Ctrl+W (close active tab), Ctrl+R / Ctrl+Shift+R (reload), Ctrl+F (find bar), Ctrl+D (bookmark), Ctrl+H (history), Ctrl+J (downloads) and F5 (reload), with the existing F11. BrowserPage also recognizes the same Ctrl commands and Ctrl+Tab / Ctrl+Shift+Tab in `handleGlobalKeyEvent` via `getModifierKeyState` as a fallback. Ctrl+L opens the compact sidebar if needed and increments `addressFocusNonce`, which triggers ZenToolbar to request focus on the new `zen-address-input` TextInput.  Settings → Appearance adds Dark/Light buttons and a custom hex accent (presets plus free form; persisted as `browser.appearance.theme` / `browser.appearance.accent`). In light mode the sidebar/toolbar wrapper and the five data panels are rendered through an inverted light surface (with a light backing behind the translucent sidebar), the main content surface becomes light, and the accent colors the active-tab glyph, focused address border, main-content border and selected Light button. `ZenSidebar` now takes the accent from `browser.appearance.accent`. This covers the chrome and panels; transient context menus/popup overlays remain on the old dark palette.  the sidebar star opens a Zen features panel. **Split View** and **Glance** open a right-hand ArkWeb preview pane (`ZenPreviewPane.ets`) beside the still-live Gecko surface; pane mode/URL are tracked in BrowserPage and "Open in tab" promotes the URL to a Gecko tab. **Zen Mods** is a persistent custom-CSS editor (`SettingsRepository` key `browser.zen.modsCss`): Apply injects a `zen-user-mods` style through Gecko's existing `evalContent` bridge and reloads of the active page re-apply it. **Sync** exposes the existing export/import snapshot flow (local backup, not Firefox Accounts) with inline status. **Extension store** opens AMO in the active tab; WebExtension installation and cloud sync still depend on missing Gecko embedder capabilities.  Settings now has a `Run DRM capability probe` button. It calls HarmonyOS `drm.getMediaKeySystems()` / `drm.isMediaKeySystemSupported()` for Widevine and WisePlay and shows names/UUIDs + support flags inline; it also runs `navigator.requestMediaKeySystemAccess('com.widevine.alpha', [{initDataTypes:['cenc']}])` in the current Gecko page and reports the promise result. This is only a diagnostic (no DRM bridge yet), added before deciding whether a Gecko DRM Kit bridge is viable on the device. **0.1.39 touch-point robustness:** the overlay multi-pointer state machine now activates on ANY TouchEvent that reports two or more current pointers, rather than requiring event.type === Down. This catches devices/ArkUI versions that report the second finger's arrival as a Move (otherwise the multi-touch path would never start). Once active, Down → action 0 and Move → action 2 batches are sent through the same Gecko dispatchMultiTouch bridge; pointer prefs/touch-events pref from 0.1.38 remain. **0.1.38 pinch-zoom Pointer Events setting:** explicitly enables `dom.w3c_pointer_events.enabled` and `dom.w3c_pointer_events.implicit_capture` in the startup profile and runtime prefs, alongside 0.1.37's real multi-pointer touch stream. This targets MDN's Pinch zoom gestures page (two pointerdown/pointermove tracks with `touch-action:none`, background colour switching pink/lightblue) and ensures the pointer events/implicit touch capture are available on this OHOS Gecko build. No engine source change beyond the 0.1.37 touch forwarding. **0.1.37 touchscreen multi-pointer input:** the transparent ArkUI overlay now observes all touch points and, once two fingers are down, forwards the complete multi-pointer set (ids, positions, per-pointer pressed state) into Gecko through the existing `GeckoEngine.dispatchMultiTouch` bridge; single-finger input stays on the XComponent native path. The previous overlay synthetic pinch was replaced by this real multi-pointer route so pages receive independent pointerdown/pointermove/pointerup/pointercancel events (Pointer Events, MDN multi-touch interaction). The bridge keeps its own pointer set, avoids duplicate starts when the native path already adopted a gesture, and re-announces remaining pointers after a partial lift because the current native multi-touch state machine emits TouchEnd for every tracked pointer. Also explicitly sets `dom.w3c_touch_events.enabled=1` at startup/runtime because OHOS `nsLookAndFeel` cannot autodetect touch support. Source files: `GeckoSurface.ets`, `EntryAbility.ets`. **0.1.36 macOS-Zen desktop structure:** the desktop layout now follows the macOS Zen screenshot: the full-width omnibus (navigation row + rounded address field) and tab strip live inside the sidebar instead of a main-area top bar; the sidebar is 280 wide and its header is single-line; tabs follow directly with the ivory active row, and the + New Tab row is at the end of the tab list; the footer is an icon-only HarmonyOS Symbol dock (Bookmarks, History, Downloads, Settings, Find, keyboard/input, zoom −/100%/+), with active-panel highlight. The main content begins directly under the native title bar with no top toolbar/footer bars. Compact and private become icon actions in the sidebar toolbar. Native HarmonyOS window controls stay on the right (the macOS traffic lights are not faked); pinned-tab/folder features shown in the reference are not present in this port. **0.1.35 Bing English UK:** default Bing searches now use `https://www.bing.com/search?q=…&mkt=en-GB&setlang=en-GB&cc=gb` instead of `cn.bing.com`, so the results page opens in English (UK) with UK market results rather than the Chinese 国内版/国际版 menu. The new-tab search form posts the same `mkt`/`setlang`/`cc` hidden fields to `www.bing.com/search`. Existing saved default `Bing` settings pick up the new URL with no migration. **0.1.29 root-cause fix:** the `EntryAbility.onTitle` relay only forwarded events whose `title.length > 0` or whose session was `__opentab__` / `__scroll__`. `__arkpopup__` (like the earlier `__popup__`/`__popupclose__`) carries an empty title, so ArkTS never received the popup event and never opened the ArkWeb dialog. The filter now also admits `__arkpopup__`, `__popup__` and `__popupclose__`. **0.1.34 browsing-data controls:** Settings → Privacy now has a **Browsing data** section with Clear buttons for **History**, **Cache**, and **Cookies**. History clears the ArkTS `BrowserDatabase` history plus Gecko history via `Sanitizer.sanitize({history:true},{ignoreTimespan:true})` and refreshes history/suggestions. Cache clears Gecko cache via the new chrome bridge `clearData` method and ArkWeb cache with `WebviewController.removeAllCache(true)`. Cookies clear Gecko cookies via the bridge and ArkWeb cookies with `WebCookieManager.clearAllCookiesSync()`, then reload the active page after 500 ms. Settings shows a Clearing/cleared status line. The bridge is added to geckoview.js `OHOSChromeBridge.call` (`method === "clearData"`); patch `engine/patches/zen-ohos-clear-data-0.1.34.patch`. **0.1.33 SoundCloud callback/hook fix:** SoundCloud's `web-auth-callback-google` page checks `window.opener.location.origin` and then calls `window.opener.webOAuthCallback(payload)`, finally `window.close()`. Our fake opener lacked both `location` and `webOAuthCallback`; the callback was never delivered and the dialog closed immediately (white). The fake opener now exposes `location.origin` and `webOAuthCallback`, with a new `webOAuthCallback` bridge method. Gecko's `deliverArkPopupMessage` detects the opener iframe's `window.webOAuthCallback` function, clones the payload and calls it directly (SoundCloud registered `handleProviderOAuthCallback` there); sites using `opener.postMessage` instead get a MessageEvent with the real origin and `source` set to the popup stub, with postMessage fallback. **0.1.32 Google compatibility + faster load:** Facebook and Apple work after 0.1.31, but Google still showed a white ArkWeb dialog. ArkWeb was using only a `Web.userAgent` string override, so its User-Agent Client Hints (`Sec-CH-UA`, platform/mobile/model) still described the default ArkWeb browser; the login Web now uses `WebviewController.setCustomUserAgent` plus `setUserAgentClientHintsEnabled(true)` and `setUserAgentMetadata` with matching Android Chrome 132 mobile metadata (Google Chrome/Chromium/Not_A Brand brands, Pixel 8, Android 14.0.0, mobile, arm64). Google pages are excluded from the injected fake-opener/window.open shim so Google sees a normal Web page. To load faster, the initial about:blank window is no longer created or loaded: BrowserPage waits for `__arkpopupnav__` and creates the dialog with the real provider URL directly (2.5s fallback), eliminating the blank flash/double navigation. A late location.assign from a user-closed dialog is ignored. **0.1.31 navigation fix:** SoundCloud calls `window.open("about:blank", "_blank", "width=450px,height=600px")` first, builds the provider URL asynchronously, then calls `popup.location.assign(providerUrl)`. The ArkWeb WindowProxy stub had no `location`, so that assign threw and the Web dialog stayed on about:blank (white). The stub now exposes `location.assign/replace`, relaying `__arkpopupnav__` (also added to the EntryAbility zero-title allow-list) to BrowserPage; the page's `@Watch` loads the provider URL with `WebviewController.loadUrl`. This applies to Google, Facebook and Apple. **0.1.30 iframe-hook fix:** the 0.1.29 sign-in window appeared, but SoundCloud's login modal is rendered in the cross-origin `secure.soundcloud.com/web-auth` iframe. The 0.1.28 `window.open` override was installed only on the top-level window, so the iframe's Google click bypassed the ArkWeb stub and used the older Gecko popup path (the white Sign in window). The hook is now installed into every frame via a `document-element-inserted` observer plus a 400 ms frame poll; this returns the stub from the iframe and records that iframe as the opener for `deliverArkPopupMessage`. The ArkWeb dialog now also sets a mobile Android Chrome UA (no WebView token), initializes the ArkWeb engine at startup, and logs page-load errors. The 0.1.30 ArkWeb login popup dialog passed only compile/content checks. window.open now opens a decorated OS subwindow (createSubWindowWithOptions "zen-ark-login") hosting WebLoginPopupPage with ArkWeb `Web`; a Cu.cloneInto stub is returned to the page, and a javaScriptOnDocumentStart opener shim forwards postMessage/close through zenPopupBridge to the Gecko opener tab. It still needs device verification that ArkWeb loads in the subwindow, provider login completes, opener.postMessage is accepted (origin/source semantics), window.close closes only that dialog, and normal window.open sites are not regressed. The 0.1.27 Control Panel blur fix and 0.1.26 floating Gecko popup remain device-unverified. The 0.1.25 popup prefs fix and 0.1.23 window-container check (focused transparency, gutter backdropBlur sampling, inactive opacity) remains open. The 0.1.20 compact-gutter check (equal 10vp left/right gutters) remains open. The 0.1.19 native-title-buttons check (only the system buttons on the right, title-button rect clearance, F11 hide/restore) and window-edge resizing/system taskbar actions remain open. The 0.1.16 battery measurement (Power & battery over the same workload and an idle/background soak: foreground/window-active blur gating, background rAF/animation pause and resume, storage-guard stop/restart, 60fps cap smoothness) is still open. Also still open: the HarmonyOS Sans font resolution check, `backdropBlur` cross-window glass, window transparency, edge-to-edge safe areas, transparent system bars, rounded-XComponent clipping, motion/reduced-motion, and touchscreen/touchpad overlay input.
- Workspaces, compact-mode hover/touch behavior, start-page routing, and session restore have not been exercised on a device.
- Before a distributable release: signing and ACL, English-UI device QA, rebasing the Gecko OHOS port to a current security baseline, process isolation/crash handling, more Zen features, and a device compatibility matrix.

## Credits

Thanks to the Zen Browser team and community for the product design, and to the Fenwing / ohos_gecko-opensource authors for making Gecko run on HarmonyOS. This preview stands on their work.

中文版说明见 [README.zh-CN.md](README.zh-CN.md)。
