# Verification record

Date: 2026-12-26 (UTC; session timezone Europe/London)
Target: Zen Browser for HarmonyOS, version `0.1.55`, bundle `com.appfactory.zenbrowser`.

## Summary

- **Verified:** a clean unsigned build of 0.1.53 (English UI, F11 fullscreen, pinch zoom
  for touchscreen and touchpad, touchpad scrolling, multi-touch gesture routing, and
  HarmonyOS Symbol chrome icons, and the live transparent glass/motion UI) succeeds; ArkTS and
  the native bridge compile without errors; artifact
  contents and version metadata were inspected; the compiled ArkTS module contains the
  F11, axis-overlay, pinch-bridge, and preference code. CodeLinter reports 0 errors.
- **Observed on device (previous build):** the user supplied a screenshot of the 0.1.0
  build running on a HarmonyOS PC (start page, sidebar, toolbar, and tab list visible).
  That build had a Chinese interface. No device run of 0.1.1 through 0.1.53 has been
  recorded.
- **Changed in 0.1.4:** the touchpad/wheel axis handler moved from the XComponent itself
  to a transparent, hit-test-transparent ArkUI overlay. Huawei documents that an
  XComponent configured with `libraryname` routes its JS general-event callbacks through
  the C API. The overlay is a normal ArkUI node that directly receives `onAxisEvent`,
  while the XComponent's C-level touch/mouse path remains below it.
- **Changed in 0.1.5:** touchpad pinch no longer calls `setFullZoom` (the full-page
  reflow zoom the user described as a magnifier view). A new `libgecko_napi` export
  forwards a synthetic two-pointer touch batch to Gecko's existing
  `GeckoBridge_DispatchMultiTouchEvent`/APZ pinch bridge; the center follows the
  pointer, and the batch state maps BEGIN/UPDATE/END/CANCEL, cancels on scroll/loss, and
  closes after 500 ms without an event. The startup profile and runtime pref pass now
  explicitly set `apz.allow_zooming=true` and
  `browser.ui.zoom.force-user-scalable=true`; the latter allows pinch zoom on pages
  that declare `user-scalable=no` or restrict touch actions.
- **Changed in 0.1.6:** the user reported that touchscreen pinch still did not zoom
  with 0.1.5. The same hit-test-transparent overlay now also handles raw `onTouch`:
  when exactly two fingers are down and their span changes by more than 2%, it starts
  the same synthetic two-pointer APZ pinch sequence used for touchpad pinch. The
  existing synthetic batch is updated/ended/cancelled with the touch stream, and a
  500 ms idle timer remains as a fallback. The touchpad axis path and the preexisting
  C-API multi-touch path are unchanged. This makes touchscreen pinch independent of
  the XComponent C multi-touch batch forwarding.
- **Changed in 0.1.7:** every ad-hoc Unicode icon in native chrome is replaced with an
  ArkUI `SymbolGlyph` using HarmonyOS system Symbol resources (`sys.symbol.*`). The
  mapping covers toolbar navigation (chevron left/right, reload/stop), the omnibox
  search/private indicator, bookmark, compact/private tool buttons, sidebar workspace
  chevron, new-tab plus, tab close, workspace check, footer panel icons, context-menu
  chevrons/checks, zoom minus/plus, and the new-workspace button. Symbols use one
  medium font weight and a consistent size scale; icon-only buttons have accessibility
  labels. No bitmap assets, engine code, permissions, or gesture logic changed.
- **Changed in 0.1.8:** the flat solid-grey chrome is restyled as a warm ambient-glass
  interface in the direction of Zen's macOS UI: an ambient backdrop under blurred,
  tinted sidebar/toolbar/menu surfaces, an inset rounded webview canvas with a hairline
  border, workspace-accent tab states and focus rings, and short fade/slide transitions
  for the chrome, compact sidebar, suggestions and context menu.
- **Changed in 0.1.9:** the 0.1.8 baked image was not real-time. The app now declares
  `ohos.permission.SET_WINDOW_TRANSPARENT`, makes the main window content transparent
  with `setWindowBackgroundColor('#00000000')` and the title bar translucent with
  `setWindowContainerColor`, and removes the baked image from the live view. The
  translucent sidebar/toolbar/popovers raise their blur from Thin to Regular and lower
  their tint alpha to about 60%; the image remains only as a fallback selected through
  `zenWindowTransparent` when window transparency is unavailable.
- **Changed in 0.1.10:** all `backgroundBlurStyle` calls were removed from ArkTS source.
  The glass surfaces now use explicit ArkUI `backgroundEffect({ radius, saturation,
  brightness, color })` with a per-surface translucent RGBA tint; separate
  `backgroundColor` tint layers on those surfaces were removed. Sidebar: radius 30,
  saturation 1.35, `#73181B24`; toolbar: radius 24, saturation 1.35, `#80181B24`;
  compact handle 20; suggestions 26; context menu 32; find bar 20; zoom strip 22;
  status pill 18. Window transparency from 0.1.9 is retained.
- **Changed in 0.1.11:** the main window now opts into edge-to-edge immersive layout:
  `EntryAbility.applyImmersiveWindowLayout` calls `setWindowLayoutFullScreen(true)` and
  `setWindowSystemBarProperties` with transparent status/navigation bar colors and
  white icon/text colors after content loads. The root `Stack` and fallback backdrop
  `Image` call `expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`
  so decorative background can bleed into the system areas while interactive child
  layout remains inside the safe area. F11 exit re-applies the full-screen layout and
  transparent bars instead of disabling layout fullscreen.
- **Changed in 0.1.12:** per the user's clarification, `backgroundEffect` is removed as
  well. ArkTS source and the compiled HAP now contain zero `backgroundBlurStyle`,
  `backgroundEffect` and `backdropBlur` references. The eight glass surfaces keep only
  their translucent RGBA `backgroundColor` fills (sidebar `#73181B24`, toolbar
  `#80181B24`, handle `#80181B24`, suggestions/find `#CC1A1D26`, menu `#E61B1D27`,
  status/zoom `#99181B24`), using borders, rounded corners and shadows for depth over
  the live transparent window. The 0.1.9 window transparency and 0.1.11 immersive
  system bars/safe-area setup remain.
- **Changed in 0.1.13:** following the user's `Blend` / `SceneResources` API reference,
  a new `ZenGlassDepth` ArkGraphics3D layer renders behind the chrome only while the
  window is transparent and not in browser fullscreen. It uses
  `Material.blend = { enabled: true }` on three translucent panes (one `UNLIT`, two
  `METALLIC_ROUGHNESS`) inside a transparent `Component3D` surface; see the dedicated
  section below. The blur APIs remain at zero occurrences.
- **Changed in 0.1.14:** after the user clarified with a screenshot that the target
  "glass UI" is the blurred dark context-menu look, the 0.1.13 ArkGraphics3D Blend
  layer was removed (Blend only alpha-blends 3D material, it does not blur).
  Frosted glass is restored with ArkUI `.backdropBlur(radius)` on the translucent
  surfaces plus one full-window blur pass for the gutters; `backgroundBlurStyle`
  and `backgroundEffect` remain at zero occurrences. See the dedicated section.
- **Changed in 0.1.15:** Gecko's generic sans-serif font now resolves to the
  system HarmonyOS Sans families. `EntryAbility` writes 12 `user_pref` entries
  into the startup profile `user.js` before Gecko starts: both `font.name.sans-serif.*`
  and `font.name-list.sans-serif.*` for x-western, x-unicode, x-cyrillic, zh-CN,
  zh-TW and zh-HK. Western/Unicode/Cyrillic use `HarmonyOS Sans` with HarmonyOS
  Sans SC/TC fallbacks; zh-CN uses `HarmonyOS Sans SC`, zh-TW/zh-HK use
  `HarmonyOS Sans TC`. Serif, monospace and ja/ko/th/other script defaults are
  unchanged. No native engine rebuild or new asset was required.
- **Changed in 0.1.16:** battery-efficiency pass for foreground/background
  management. `zenAppForeground`/`zenWindowActive` now gate backdrop blur;
  the full-window blur pass was removed (8 surface blurs remain, radius 0 when
  background/inactive); the storage guard runs every 120s, pauses in background,
  and no longer recursively sizes all of `filesDir` on every tick; backgrounding
  queues page `requestAnimationFrame` and pauses running CSS/Web Animations,
  resumed on foreground (audio/video/timers unchanged); Gecko startup prefs
  now set `gfx.display.max-frame-rate=60` and `browser.sessionstore.interval=60000`.
  See the dedicated section.
- **Changed in 0.1.17:** the native window decor and container tint are removed so the
  app background covers the full window. A 38vp in-app `windowBar` with drag region and
  real minimize / maximize-restore / close controls replaces the framework title bar;
  it takes part in the foreground/window-active backdrop-blur gate and hides in F11.
  See the dedicated section.
- **Changed in 0.1.18:** removed the 0.1.17 in-app window bar, window-button glyphs,
  drag handlers and maximize-state state/listeners; no custom window navigation is drawn.
  Borderless remains: native decor is hidden and `setWindowTitleButtonVisible(false,
  false, false)` also hides the native three-button overlay that otherwise sinks into
  the page (and duplicated the custom buttons in 0.1.17). F11 keeps both hidden. See
  the dedicated section.
- **Changed in 0.1.19:** per the user clarification, the native three window buttons are
  shown on the right again (only those; no custom window navigation). Borderless decor
  remains hidden. `getTitleButtonRect()` publishes the native button bounds so the main
  content can reserve their area; F11 hides/restores the native buttons. See the
  dedicated section.
- **Changed in 0.1.20:** the compact-mode webview now has symmetric 10vp left/right
  gutters. `BrowserPage` main-column padding changes left from 0 to 10 when
  `compactMode` is true and not fullscreen (`left: fullscreenUi ? 0 : (compactMode ? 10
  : ZEN_SIDEBAR_WIDTH + 8)`), matching the existing right 10; screenshot before the
  fix showed left 0 / right 10. No other layout/behavior change. See the section below.
- **Changed in 0.1.21:** per the user request, a full-window transparent gutter blur
  (`.backdropBlur`, radius 30) is added behind the content and after the fallback image so
  the window-border/gutter wallpaper is frosted like the sidebar/menu glass. It is
  present only outside F11 fullscreen and follows the foreground/window-active gate.
  See the dedicated section.
- **Changed in 0.1.22:** removed the `zen_ambient.jpg` ambient-gradient fallback that
  was covering the live desktop transparency/blur (the 0.1.20 screenshot border colours
  match that baked image). Removed the `zenWindowTransparent` state and the
  `@StorageProp`/fallback Image; the root is always transparent. The optional
  `setWindowContainerColor` call no longer gates transparency. See the section below.
- **Changed in 0.1.23:** diagnosed the solid-grey chrome: `setWindowContainerColor` was
  called with an entirely transparent inactive colour, but the official contract fixes
  inactive alpha at FF. The call now uses active `#00000000` / inactive `#FF1A1A1A`
  (official example: active `#00000000`, inactive `#FF000000`) and logs real error
  code/message. See the investigation section; ambient fallback is already removed.
- **Changed in 0.1.24:** implemented web `window.open` sign-in popups. Removed the
  OHOS `geckoview.js` override that returned null (SoundCloud's popup-blocked message).
  Patched `GeckoViewNavigation.createContentWindow` to create a new same-window
  `<browser>` tab with `openWindowInfo` and return its browsing context for real
  WindowProxy/opener semantics; ArkTS adopts the new engine session as a tab. See the
  dedicated section; a 65,454,896-byte modified omni.ja and its diff are recorded.
- **Changed in 0.1.25:** fixed why 0.1.24 still stalled in Gecko. GeckoView defaults
  `browser.link.open_newwindow` to 1 (OPEN_CURRENTWINDOW), so `window.open` never
  reached the new-tab popup branch; it is now set to 3 (OPEN_NEWTAB) in profile
  user.js and at runtime via newly exposed `setIntPref`. Added a Settings "Allow
  pop-up windows" toggle (default on) that controls `dom.disable_open_during_load`.
  See the dedicated section.
- **Changed in 0.1.26:** per the user request, web sign-in popups now open in a real
  decorated floating OS subwindow. BrowserPage uses `createSubWindowWithOptions` and
  a new GeckoPopupPage hosting a second GeckoSurface XComponent; Gecko's process-
  global native window pointer rebinds the single renderer to that window. On close
  the main GeckoSurface is remounted so the renderer binds back. See the section below.
- **Changed in 0.1.27:** fixed chrome frosted glass disappearing into plain transparency
  when the app loses focus to the HarmonyOS PC Control Panel. Blur gates now follow
  a new `zenWindowVisible` state (true for WINDOW_SHOWN/ACTIVE, false only for
  WINDOW_HIDDEN/DESTROYED and window-stage destroy) instead of `windowActive`/
  `appForeground`. Focus loss to Control Panel/another window keeps the nine blur
  passes; minimizing/hiding drops them. See the dedicated section.
- **Changed in 0.1.28:** web account-login `window.open` now opens an ArkWeb `Web`
  component in a decorated OS subwindow (`WebLoginPopupPage`) instead of trying to
  render a second Gecko surface. The Gecko chrome JS returns a WindowProxy stub,
  injects an `opener.postMessage`/`window.close` bridge into ArkWeb, and relays the
  OAuth callback back to the Gecko opener tab. See the section below.
- **Changed in 0.1.29:** root cause for the login dialog still not appearing: the
  `EntryAbility.onTitle` relay dropped zero-title `__arkpopup__` events before they
  reached BrowserPage. The relay now admits `__arkpopup__`, `__popup__` and
  `__popupclose__`. See the section below.
- **Changed in 0.1.30:** SoundCloud's sign-in modal is an iframe. The
  `window.open` shim installed only in the top window; install it in all frames
  (document observer + frame poll), set the ArkWeb dialog to a mobile Chrome UA,
  pre-initialize ArkWeb, and log load errors. See the section below.
- **Changed in 0.1.31:** SoundCloud opens an about:blank popup and later calls
  popup.location.assign(providerUrl). The ArkWeb stub lacked location; add
  location.assign/replace, relay __arkpopupnav__, and load the provider URL in
  WebLoginPopupPage. See the section below.
- **Changed in 0.1.32:** Facebook/Apple sign-in works, Google is still a white ArkWeb
  dialog. Match User-Agent Client Hints metadata to our mobile UA, skip the fake
  opener shim on Google pages, wait for the provider URL before creating the
  dialog (faster), and ignore late navigation after the dialog is closed. See
  the section below.
- **Changed in 0.1.33:** Google sign-in now completes at Google but the SoundCloud
  callback was not connected: the fake opener now supplies the expected
  `location.origin` and `webOAuthCallback`, and Gecko calls the opener iframe's
  `window.webOAuthCallback(payload)` directly (plus a proper MessageEvent for
  postMessage sites). See the section below.
- **Changed in 0.1.34:** adds Settings → Privacy → Browsing data with Clear
  History, Clear Cache and Clear Cookies (Gecko Sanitizer + ArkTS database +
  ArkWeb login stores). See the section below.
- **Changed in 0.1.35:** the default Bing search URL now targets `www.bing.com`
  with `mkt=en-GB`, `setlang=en-GB`, and `cc=gb`; the new-tab search form also
  posts those fields. This removes the Chinese Bing menus. See the section below.
- **Changed in 0.1.36:** desktop chrome restructured to the macOS-Zen sidebar
  composition: sidebar owns workspace header, navigation/address toolbar, tab
  strip, + New Tab at the end and icon-only dock; main content has no toolbar.
  See the section below.
- **Changed in 0.1.37:** multi-pointer touchscreen input forwarded from the ArkUI
  touch overlay through Gecko's dispatchMultiTouch bridge; the previous
  two-finger synthetic pinch is replaced by that path and the
  `dom.w3c_touch_events.enabled` pref is forced on. See the section below.
- **Changed in 0.1.38:** explicitly enables `dom.w3c_pointer_events.enabled` and
  `dom.w3c_pointer_events.implicit_capture` on top of 0.1.37 multi-pointer touch
  forwarding, targeting MDN Pinch zoom gestures. See the section below.
- **Changed in 0.1.39:** the multi-pointer handler activates on any event with
  2+ current touches, not only when event.type is Down (second-finger arrival
  may be reported as Move). See the section below.
- **Changed in 0.1.40:** adds Settings DRM capability probe for HarmonyOS DRM Kit
  (`getMediaKeySystems`, Widevine/WisePlay support) and Gecko EME support. See
  the section below.
- **Changed in 0.1.41:** Zen features MVP — right-hand ArkWeb Split View/Glance
  pane, persistent CSS Zen Mods, local Sync snapshot buttons and AMO entry. See
  the section below.
- **Changed in 0.1.42:** Settings → Appearance Dark/Light switch and custom accent color;
  light rendering for sidebar/toolbars, data panels and main surface. See section below.
- **Changed in 0.1.43:** window-level Ctrl shortcuts + Ctrl+Tab/Fullscreen fallback. See below.
- **Changed in 0.1.44:** system-language-driven UI localization baseline. See below.
- **Changed in 0.1.45:** frosted-glass blur gating by window visibility + foreground + focus. See below.
- **Changed in 0.1.46:** native external Widevine player page and bundled libwidevine_player/libwvs. See below.
- **Changed in 0.1.47:** per-tab loading spinner tied to TabModel loading state. See below.
- **Changed in 0.1.48:** fullscreen Exit notice auto-fade and mouse-move reveal. See below.
- **Changed in 0.1.49:** app-level AVSession, AudioKit focus/device reporting and HDR/AVCodec capability panel for the native Widevine player. See below.
- **Changed in 0.1.50:** H.264/AAC YouTube codec preference and fullscreen pointer auto-hide. See below.
- **Changed in 0.1.51:** Glean/FOG telemetry disabled to address cppcrash thread; reverted codec restrictions. See below.
- **Changed in 0.1.52:** manifest device types narrowed to 2in1 only. See below.
- **Changed in 0.1.53:** gecko converted to HAR and merged into a single self-contained HAP. See below.
- **Changed in 0.1.55:** DonatePage reload button moved beside the title block, away from the window controls. See below.
- **Not verified for 0.1.55:** a signed build, installation, and a device run. The local
  DevEco signing credentials could not be read by the build sandbox, so verification
  artifacts are unsigned. Whether the transparent window actually composites the
  desktop, whether the blur-free translucent tints stay legible over bright and dark
  wallpapers, whether `.backdropBlur` samples the desktop through the transparent
  window as in the reference context-menu screenshot, rounded XComponent
  clipping, animation timing and reduced-motion behaviour have not been visually
  checked; `sys.symbol.*` rendering from 0.1.7 remains
  unverified too. Whether the overlay receives raw two-finger touch and the
  synthetic APZ pinch works for touchscreen and touchpad, whether any duplicate zoom
  occurs if the C-API path also works, overlay pointer pass-through, F11 window
  behavior, and prior saved-data migration are especially in need of a device check.
- **Not run:** ohosTest / Hypium, automated device UI tests, performance tests, stability
  tests.

## Environment

| Item | Value |
|---|---|
| Host | HarmonyOS PC, DSHM runtime (device form desktop, reported model HAD-W32) |
| SDK | HarmonyOS 26.0.1.130 (API 26, Release) |
| hvigor | 7.26.15 |
| ohpm | 6.0.1 |
| Node.js | v24.18.1 (bundled with DevEco command-line tools) |
| Project target / compatible SDK | 26.0.0 (`build-profile.json5`) |
| ABI / device types | `arm64-v8a` / `tablet`, `2in1` |
| Engine | Fenwing Gecko 142 engine package v1.4.0-dev.24 |
| Device access | `hdc list targets` returned `127.0.0.1:45595 device`, but `hdc shell` returned `ECONNREFUSED`; Computer Use permissions (accessibility and screen recording) were denied |

## Signing configuration and verification copy

The working project contains a local DevEco auto-signing configuration generated by the
user (credentials are outside the workspace and were not readable from the DSHM build
sandbox). That configuration was **not modified and is not included in any source or
binary archive produced here**.

To build and inspect the 0.1.53 changes, a copy of the project was made with
`signingConfigs` cleared; it was then built with the ohpm/hvigor steps below. The
resulting HAP/HSP are unsigned. The complete source archive in `dist/` is built from the
same source and also carries an empty `signingConfigs`.

## Commands actually run

```bash
# In the sanitized copy (same source as the 0.1.53 tree); ohpm dependencies were
# already present from the earlier ohpm install, and build outputs/caches were
# cleared before this build:

# Local-only toolchain note: this session's CLI Node, cmake and ninja binaries
# need the SDK libc++_shared.so, while restool, es2abc and the packing tools need
# the DSHM/system libc++ runtime. Both use the same SONAME. A temporary Node
# preload shim routed LD_LIBRARY_PATH per tool; it is not part of the project and
# is not included in either archive.
node $DEVECO_HOME/hvigor/bin/hvigorw.js assembleHsp assembleHap --no-daemon

# Static lint:
codelinter -c code-linter.json5 -f default entry/src/main/ets
```

Result: `BUILD SUCCESSFUL in 27 s 812 ms`; 71 tasks total, 71 executed, 0 up-to-date,
0 failed. The build log contains the usual ArkTS warnings (API availability / deprecation)
and `WARN: No signingConfig found for product default`.

## Artifacts

| Artifact | Bytes | SHA-256 |
|---|---|---|
| `entry-default-unsigned.hap` | 303,136,493 | `4816b4736646c118930a0c8195f4d084189142547ac60c563fac89d282903fd7` |
| gecko HSP | — | No longer produced; gecko is a HAR merged into the entry HAP |

- HAP app metadata: `versionName` `0.1.53`, `versionCode` `153`, bundle
  `com.appfactory.zenbrowser`.
- HAP is about 4.7 MiB; HSP is about 282 MiB.
- Because no signing material was available in the sanitized copy, both outputs carry
  the `-unsigned` suffix and must be signed before installation.

## HarmonyOS Symbol icon system (0.1.7)

- **Scope:** all native chrome icons that were previously Unicode glyphs are now
  ArkUI `SymbolGlyph` components backed by HarmonyOS system Symbol resources
  (`$r('sys.symbol.*')`). This follows the HarmonyOS Symbol design guidance supplied by
  the user: <https://developer.huawei.com/consumer/en/doc/design-guides/system-icons-0000001929854962>
  and the ArkUI component reference
  <https://developer.huawei.com/consumer/en/doc/harmonyos-references/ts-basic-components-symbolglyph>.
  The variant symbols remain vector/font glyphs, so their weight can follow the text
  hierarchy instead of depending on raster assets.
- **Toolbar mapping:** back/forward `chevron_left` / `chevron_right`; reload/stop
  `arrow_clockwise` / `xmark`; omnibox indicator `magnifyingglass` in normal mode and
  `private_browsing_mode` in private mode; bookmark `star`; compact mode
  `close_sidebar`; private mode `private_browsing_mode`.
- **Sidebar mapping:** workspace switcher `chevron_up` / `chevron_down`; new tab and
  new workspace `plus` (the new-workspace component now combines a SymbolGlyph plus
  with its text label); tab close `xmark`; selected-workspace check `checkmark`;
  footer panel icons `bookmark`, `clock`, `download`, and `gearshape`.
- **Menu and zoom mapping:** context-menu hierarchy uses `chevron_right` /
  `chevron_down`; checked items use `checkmark`; the bottom zoom strip uses `minus`
  and `plus`.
- **Type treatment:** icons use `FontWeight.Medium`; size scale is 20 for nav controls,
  19 for toolbar tool buttons/new-tab plus, 18 for sidebar footer icons, 16 for the
  search indicator/workspace chevron, 14 for zoom/check marks, 13 for tab close, and 12
  for menu markers. Navigation/zoom colors and active states stay aligned to the
  existing dark theme so only the icon glyph source changes.
- **Accessibility and hit areas:** icon-only toolbar buttons have `.accessibilityText`
  labels (Back, Forward, Reload/Stop loading, Bookmark this page, Enter compact mode,
  Enter/Exit private mode, Zoom in/Zoom out). The tab-close SymbolGlyph is labelled
  Close tab and remains in the existing 24×24 hit area; the sidebar footer icons keep
  their text labels. No new permissions or `Image` assets are introduced.
- **Compiled-artifact checks:** the HAP's `ets/modules.abc` references the numeric
  HarmonyOS Symbol resource IDs for these `sys.symbol.*` names (for example 125832663
  for `chevron_left`, 125831487 for `xmark`, 125831500 for `magnifyingglass`,
  125833255 for `private_browsing_mode`, 125831493 for `gearshape`). A source scan finds
  no remaining ad-hoc icon glyph literals in `entry/src/main/ets`; the 0.1.7 HAP
  metadata was 0.1.7 / 107 and no new `media` assets were added then. Visual
  appearance is **not** device-verified.

## Ambient glass UI and motion (0.1.8 baseline)

- **Design references:** the user's macOS Zen Browser reference video and Huawei's
  material guidance:
  <https://developer.huawei.com/consumer/en/doc/harmonyos-references/ui-design-hdsmaterial>
  and <https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkgraphics3d-resource-material>.
  The first points at HDS `hdsMaterial`; ArkUI's own immersive material is documented
  at <https://developer.huawei.com/consumer/en/doc/HarmonyOS-Guides/arkts-immersive-light-sense-overview>.
- **API choice (important):** HDS `hdsMaterial` only feeds HdsNavigation title bars and
  HdsTabs floating bars, and ArkUI's `systemMaterial` only takes effect for generic
  components inside a Navigation/NavDestination title bar or a horizontal Tabs bottom
  bar. This browser uses a custom full-window `Stack`/`Column` chrome with a Gecko
  XComponent, not those containers. Replacing it with HDS Navigation/Tabs would change
  the browser's interaction structure, so 0.1.8 keeps the custom chrome and uses the
  same visual approach with ArkUI's widely supported backdrop blur:
  `backgroundBlurStyle(BlurStyle.Thin/Thick, { colorMode: DARK, adaptiveColor: AVERAGE })`
  over translucent tint colors, hairline borders and soft shadows. It does **not**
  claim to call `hdsMaterial`/`uiMaterial.systemMaterial`; no system-material-only
  refraction is assumed. No ArkGraphics3D scene or PBR material was added: browser
  chrome is a 2D surface and the 3D path would add a scene/GPU budget without improving
  legibility; the reference's depth is reproduced with layered 2D glass instead.
- **Ambient backdrop:** a new 1600×1000 baked JPEG, `resources/base/media/zen_ambient.jpg`
  (26,178 bytes), sits full-screen under the chrome. It is an original generated
  aurora/copper-blue gradient with grain, fitted with `ImageFit.Cover` and
  `HitTestMode.None`. The root content column was made transparent so the sidebar and
  toolbar can actually blur this layer; only the webview canvas and control surfaces
  paint on top.
- **Layout and depth:** the main column has a 10vp top/right/bottom gutter (0 in
  fullscreen) and an 8vp gap after the normal sidebar. The webview Stack is an inset,
  rounded 18vp canvas with a dark `#101319` base, a 1vp light border and `.clip(true)`.
  In compact mode and fullscreen the chrome still collapses; fullscreen keeps square
  edges and no gutters. The ambient image and chrome are hidden behind the page canvas
  when fullscreen, and compact mode leaves only the page with a 10vp ambient gutter.
- **Sidebar:** `backgroundBlurStyle(BlurStyle.Thin, scale 0.9)` over a translucent
  `#B8181B24` tint, a 1vp right border, rounded top-right/bottom-right 20vp corners,
  clipping and an outward shadow. Tab rows are 11vp pills with a workspace-colour tint
  and border when active, a translucent hover state, and `.animation(180 ms, EaseOut)`.
  Workspace rows use workspace-colour active pills; footer controls, the new-tab row and
  the new-workspace button use translucent fills instead of opaque grey. The tab close
  glyph, title colours and footer icons keep their contrast.
- **Toolbar and omnibox:** the flat `#1B1B1B` row is now a rounded 20vp glass bar with
  `BlurStyle.Thin`, tint `#B8181B24`, a hairline border and shadow. The address field has
  `@State addressFocused`, animated background/border/shadow, and the search/private
  glyph plus placeholder are lightened for contrast. The Go button is a soft pill with
  an amber shadow. The field and icons keep the existing 32vp hit boxes.
- **Popovers and bottom controls:** search suggestions are an 18vp rounded, clipped
  `BlurStyle.Thin` card with search glyph rows, border and shadow; the context menu is a
  18vp rounded `BlurStyle.Thick` card with a dim scrim. The find bar, status pill, zoom
  strip and compact-handle mark use the same tint/blur tokens; feature panels get
  rounded, bordered darker surfaces. No browser functionality was moved or removed.
- **Motion:** `animateTo` wraps compact-mode toggling (280 ms), compact sidebar opening
  (220 ms), auto-close/closing (200 ms) and workspace-switcher open/close (220 ms/200 ms).
  The toolbar enters/exits with opacity + translate, the compact sidebar slides/fades
  from the left while a scrim fades, suggestions fade/slide 180 ms, the context menu
  160 ms, and tab/workspace pills animate colour and border 180 ms. All are finite,
  event-driven transitions; there are no timers added to the UI animation loop. A
  visible close-on-scrim tap now dismisses the compact sidebar by tapping outside it.
- **Accessibility/motion caveat:** no reduced-motion branch or device-specific motion
  tuning was added in this pass. Blur strength, contrast and the fallback appearance on
  devices with less GPU headroom need a device visual check. `backgroundBlurStyle` is a
  2D blur, not HDS's refraction/highlight material; no false system-material claim is
  made in the UI.
- **Compiled-artifact checks:** HAP 0.1.8 / 108 contains
  `resources/base/media/zen_ambient.jpg` (26,178 bytes); `ets/modules.abc` contains
  `backgroundBlurStyle` and `animateTo`, the new focus/blur state code, and no old
  solid-toolbar background reference is used by the new top-level chrome. CodeLinter is
  0 errors / 13 existing warnings. The actual visual result is **not** device-verified.

### Live window transparency (0.1.9)

- **Why:** the 0.1.8 review video showed the sidebar/toolbar over the app's baked
  ambient image, not the actual HarmonyOS desktop wallpaper and windows. The window
  was opaque, so no amount of backdrop blur inside the app could reveal the live
  desktop. The 0.1.8 layer descriptions above are the baseline; this subsection lists
  the live-transparency correction.
- **Permission and window calls:** `entry/src/main/module.json5` now requests the
  open, system-granted `ohos.permission.SET_WINDOW_TRANSPARENT` permission (PC/2in1
  and Tablet, API 20+; no runtime permission dialog is expected). In
  `EntryAbility.onWindowStageCreate`, after `loadContent` succeeds,
  `applyWindowTransparency` obtains the main window and calls
  `setWindowBackgroundColor('#00000000')` for the transparent content area and
  `setWindowContainerColor('#660B0E14', '#590B0E14')` for a lightly dimmed
  translucent active/inactive title bar. If either call throws, the code logs a
  warning and leaves transparency off instead of crashing.
- **Fallback selection:** `AppStorage.setOrCreate('zenWindowTransparent', false)` is
  set before content loads; it is switched to `true` only after both window-color
  calls succeed. `BrowserPage` reads it through
  `@StorageProp('zenWindowTransparent')`. Live mode omits the baked ambient
  `Image` and makes the root `Stack` transparent. When transparency is unavailable
  the generated `zen_ambient.jpg` remains as the opaque fallback backdrop, so the
  chrome cannot land on a white window. The JPEG therefore remains in the HAP; it
  is not painted in the successful live-glass path.
- **Tint/blur recalibration:** sidebar and toolbar changed from `Thin` with
  `#B8181B24` (roughly 72% alpha) to `BlurStyle.Regular` with `#99181B24` (60%).
  Compact handle, status pill and zoom strip use `Regular` and `#99181B24`;
  suggestion and find cards use `Regular` with `#CC1A1D26` (80%); context menu stays
  `Thick` with `#E61B1D27`. The webpage canvas stays the opaque
  `#101319` rounded panel, and feature panels stay dark so page content remains
  legible. Desktop content is meant to be visible through the 10vp outer gutters,
  the 8vp sidebar gap, and the translucent chrome. The native title bar is a
  translucent dark colour, not an app-drawn blurred surface.
- **Blur mechanism and limit:** the glass surfaces rely on ArkUI
  `backgroundBlurStyle` sampling the compositor backdrop through the transparent
  window (OpenHarmony's unified-rendering path supports cross-window blur; an
  older non-unified renderer does not). The installed SDK 26.0.1.130 exposes no
  public window-background-blur or `window.BlurStyle` method, so this build does
  not call an unverified hidden API and does not claim system-material refraction.
  HDS `hdsMaterial`/ArkUI `systemMaterial` are not called (scope restriction
  explained above). If the platform composites cross-window blur, the real
  wallpaper and windows behind the app are blurred and tinted in real time; if
  not, the wallpaper is still visible through the transparent translucent tint
  but is not blurred. That distinction still needs a device check.
- **Verification:** clean build `BUILD SUCCESSFUL in 40 s 20 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. The HAP
  `module.json` lists `ohos.permission.SET_WINDOW_TRANSPARENT`; the compiled
  `ets/modules.abc` contains `setWindowBackgroundColor`, `setWindowContainerColor`
  and `zenWindowTransparent`. Not device-verified.

### Explicit frosted glass, no backgroundBlurStyle (0.1.10)

- **Directive:** the user asked to remove `backgroundBlurStyle` for the glass/depth
  direction and keep a transparent frosted glass UI. All seven `backgroundBlurStyle`
  calls in ArkTS source were deleted; a source scan finds **0** occurrences. The
  compiled HAP `ets/modules.abc` also contains 0 `backgroundBlurStyle` strings and
  no `BlurStyle`/`ThemeColorMode`/`AdaptiveColor` usage remains in the UI source.
- **Replacement:** each surface now calls ArkUI
  `backgroundEffect({ radius, saturation, brightness, color })` directly, with its
  translucent RGBA tint supplied through `color`; the old separate
  `backgroundColor` on those surfaces was removed to avoid stacking two masks.
  Sidebar: radius 30, saturation 1.35, brightness 1.02, color `#73181B24` (~45%).
  Toolbar: radius 24, saturation 1.35, brightness 1.03, `#80181B24` (~50%).
  Compact handle: radius 20, saturation 1.25, brightness 1.04, `#80181B24`.
  Suggestions/find bar: radius 26/20, saturation 1.2, `#CC1A1D26` (80%).
  Context menu: radius 32, saturation 1.2, `#E61B1D27` (90%). Zoom strip: radius 22,
  saturation 1.25, brightness 1.02, `#99181B24` (60%). Status pill: radius 18,
  saturation 1.2, `#99181B24`. Borders, rounded corners and shadows are unchanged.
- **Transparency preserved:** the 0.1.9 `SET_WINDOW_TRANSPARENT` permission and
  window-level transparency calls remain; the baked ambient image is still only the
  fallback when window transparency is unavailable. No new permissions, native code
  or assets were added in 0.1.10.
- **Verification:** clean build `BUILD SUCCESSFUL in 45 s 518 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata is 0.1.10 / 110. The live frosted result (including whether
  `backgroundEffect` samples the desktop across the transparent window on the target
  renderer) still needs a real-device check. It uses the same ArkUI backdrop/sampling
  path as before, just with explicit radius/saturation/brightness/tint parameters;
  HDS/system-material refraction is not claimed.

### Immersive main window with transparent system bars (0.1.11)

- **Source of the change:** the user supplied the HarmonyOS recipe for a main
  window that draws under transparent status/navigation bars and asked for it to be
  applied. This follows the official safe-area model:
  <https://developer.huawei.com/consumer/en/doc/doccenter-references/api/ts-universal-attributes-expand-safe-area>.
- **Window setup:** a new `EntryAbility.applyImmersiveWindowLayout(windowStage)` runs
  in the `windowStage.loadContent` success callback (alongside
  `applyWindowTransparency`). It gets the main window and calls
  `setWindowLayoutFullScreen(true)` and
  `setWindowSystemBarProperties({ statusBarColor: '#00000000',
  navigationBarColor: '#00000000', statusBarContentColor: '#FFFFFF',
  navigationBarContentColor: '#FFFFFF' })`. Both promise results have `.catch`
  handlers that log a warning; failures are best-effort and do not disable the
  independent window-transparency fallback state. No new permission is required.
- **Safe-area drawing:** the root `Stack` and the fallback ambient `Image` now have
  `.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`.
  Per the safe-area contract, `expandSafeArea` expands drawing without changing
  child layout, so the transparent/ambient background can bleed under the system
  bars while the app's interactive chrome stays in the safe layout. In live
  transparency mode the root background is transparent; in fallback mode the
  ambient image fills the extended area.
- **F11 interaction:** the F11 exit path previously called
  `setWindowLayoutFullScreen(false)`. It now restores
  `setWindowLayoutFullScreen(true)` and re-applies the transparent system-bar
  colors after re-enabling the bars, so leaving browser fullscreen does not lose
  the edge-to-edge immersive layout. F11 entry still hides decor and system bars
  with `setWindowDecorVisible(false)` / `setWindowSystemBarEnable([])`; fullscreen
  remains chrome-free and square as before.
- **Verification:** clean build `BUILD SUCCESSFUL in 25 s 397 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.11 / 111. The compiled `ets/modules.abc` contains
  `setWindowLayoutFullScreen` (3 occurrences), `setWindowSystemBarProperties` (2),
  `expandSafeArea` (1), `backgroundEffect` (1) and 0 `backgroundBlurStyle` strings.
  Not device-verified: on windowed PC the system bars may be absent or these APIs
  may be no-ops; on Tablet/2in1 the safe-area inset, bar contrast, content overlap
  and F11 restore still need a visual device check.

### Blur-API-free transparent glass (0.1.12)

- **Clarified directive:** when asked whether to keep `backgroundEffect` or remove
  it, the user chose **Remove backgroundEffect too**. All eight `backgroundEffect`
  calls were replaced with plain translucent `.backgroundColor(...)` fills; the
  earlier zero-`backgroundBlurStyle` state is retained. Source and compiled HAP
  counts are now: `backgroundBlurStyle` 0, `backgroundEffect` 0, `backdropBlur` 0.
- **Glass surfaces:** sidebar `#73181B24` (~45% alpha), toolbar and compact handle
  `#80181B24` (~50%), suggestions/find bar `#CC1A1D26` (80%), context menu
  `#E61B1D27` (90%), status pill/zoom strip `#99181B24` (60%). Borders, rounded
  corners, clipping and shadows remain for depth. There is no blur sampling from
  the app; the real desktop/wallpaper is simply seen directly through these
  transparent tinted surfaces because the window is transparent.
- **Unchanged:** 0.1.9 window transparency, 0.1.11 immersive full-screen layout,
  transparent system bars and safe-area expansion, all motion and all browser
  features. No new permissions, native code or assets.
- **Verification:** clean build `BUILD SUCCESSFUL in 22 s 103 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.12 / 112. The compiled `ets/modules.abc` contains 0
  `backgroundBlurStyle`, 0 `backgroundEffect`, 0 `backdropBlur`, and retains
  `setWindowLayoutFullScreen`, `setWindowSystemBarProperties` and `expandSafeArea`.
  Not device-verified: the look is now a clear translucent tint with no blur; its
  legibility over bright/dark wallpapers and the interactive safe-area placement
  need a device visual check.

### ArkGraphics3D Blend-enabled glass depth layer (0.1.13)

- **User-supplied API:** `Blend.enabled` (API 20+,
  `SystemCapability.ArkUi.Graphics3D`) controls material transparency for
  ArkGraphics3D `SceneResources.Material`; reference:
  <https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-inner-scene-resources#materialtype>.
  It is a 3D material property, not an ArkUI backdrop filter and not a blur API.
- **New layer:** `entry/src/main/ets/components/ZenGlassDepth.ets` obtains the
  default render context, creates an empty scene via
  `RenderResourceFactory.createScene()`, adds a camera (FOV 60°, z 2.6,
  `clearColor = { r: 0, g: 0, b: 0, a: 0 }`) and an environment with
  `EnvironmentBackgroundType.BACKGROUND_NONE`. Two directional lights (warm key
  2.0, cool rim 1.1) light three `PlaneGeometry` panes created with
  `createMesh` / `createGeometry`:
  - a 10×7 `UNLIT` veil, alpha 0.035;
  - a 1.9×4.4 `METALLIC_ROUGHNESS` warm pane, alpha 0.075, roughness 0.30;
  - a 4.0×0.95 `METALLIC_ROUGHNESS` cool pane, alpha 0.055, roughness 0.22.
  Every material sets `blend = { enabled: true }` and `cullMode = CullMode.NONE`;
  PBR material factors set roughness/metallic/reflectance. The PBR panes are in
  a `try/catch` so a PBR failure still leaves the unlit veil usable.
- **Placement:** `BrowserPage` renders `ZenGlassDepth()` after the fallback image
  and below the main chrome only when `windowTransparent && !fullscreenUi`.
  `Component3D` fills the layer, sets `.backgroundColor(Color.Transparent)` and
  `HitTestMode.None`; the component root also ignores hits. It is skipped in
  fullscreen; on disappearing it destroys the scene. If the render context is
  null or scene creation/setup fails, the component logs and renders nothing,
  leaving the 0.1.12 translucent-tint UI intact.
- **Still no blur:** `backgroundBlurStyle`, `backgroundEffect` and `backdropBlur`
  remain at 0 source/HAP occurrences. `Blend` only alpha-blends the 3D panes with
  what is behind them; it does not blur or sample the desktop. The 0.1.9 window
  transparency and 0.1.11 immersive system bars/safe areas remain. No new
  permissions, native code or raw assets.
- **Compatibility:** `Blend` and `METALLIC_ROUGHNESS` require API 20+ and
  `SystemCapability.ArkUi.Graphics3D`; `MaterialType.UNLIT` requires API 23.
  The project's `compatibleSdkVersion` and `targetSdkVersion` are 26.0.0, so all
  are within the declared SDK. ArkGraphics3D may be absent on devices that
  report the capability missing; then the layer is omitted.
- **Verification:** clean build `BUILD SUCCESSFUL in 32 s 363 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.13 / 113. Compiled `ets/modules.abc` contains `ZenGlassDepth` and
  the three pane/material code (and `createScene`, `METALLIC_ROUGHNESS`, `UNLIT`),
  with 0 blur API names. Not device-verified: transparent `Component3D`
  compositing with the transparent window, actual pane visibility/alpha over
  wallpaper and the UI tints, lighting/brightness on the target display, 3D GPU
  cost during browsing, and F11 unmount/remount remain to be checked. Fallback
  when ArkGraphics3D setup fails is also logical-only until tested.

### Restored frosted glass via `backdropBlur` (0.1.14)

- **User clarification:** the supplied screenshot shows the target glass look is
  the blurred dark context menu (left reference image); the flat translucent
  chrome in the main screenshot was not sufficient. The user's red outlines
  mark the title/tool strip, sidebar, webview surround and bottom controls.
- **Removed the 0.1.13 3D layer:** `ZenGlassDepth.ets`, its import/usage and the
  three Blend-enabled planes are removed. `Material.blend` only alpha-blends 3D
  material; it never blurred the backdrop, so it did not provide the requested
  frosted context-menu effect. There is no `ZenGlassDepth`, `createScene`,
  `METALLIC_ROUGHNESS` or `UNLIT` code left in the 0.1.14 HAP.
- **New blur pass:** ArkUI's `.backdropBlur(radius)` is used with the existing
  translucent RGBA tints:
  - full-window transparent `Row` after the fallback image and before the chrome,
    radius 30, `HitTestMode.None`, also `expandSafeArea(SYSTEM, TOP/BOTTOM)`;
  - sidebar 30, toolbar 24, compact handle 20, search suggestions 26, context
    menu 32, find bar 20, status pill 18, zoom strip 22;
  - the same hairline borders, rounded corners and shadows remain. Tint alphas
    are unchanged (sidebar 45%, toolbar/handle 50%, suggestions/find 80%, menu
    90%, status/zoom 60%).
- **API constraints (important):** `backgroundBlurStyle` and `backgroundEffect`
  remain at **0** source occurrences, as requested. The blur now comes from
  `.backdropBlur` (a numeric-radius CommonMethod, not `BlurStyle`). Its public
  contract samples visual content behind the component within the current
  window. The current SDK exposes no public window background blur method (only
  a shadow blur parameter on window APIs); Huawei's forum guidance likewise says
  component `backdropBlur` is not a general cross-window blur replacement. So in
  fallback-ambient mode the blur should act on the in-window ambient image, but
  in live transparency mode whether the desktop/window backdrop is actually
  blurred by the target compositor remains to be verified. If the compositor
  does not expose it, the surfaces still carry the same translucent tint but no
  visible desktop blur; an in-window ambient layer would be needed for a
  deterministic frosted look.
- **Native title bar:** the OS-drawn window title bar is still colored through
  `setWindowContainerColor`; ArkUI `backdropBlur` cannot be applied to that
  system surface. The app content below it (toolbar, sidebar, gutters, popovers)
  gets the new blur. A custom title bar would be a separate window-decor/drag
  redesign and was not introduced here.
- **Verification:** clean build `BUILD SUCCESSFUL in 23 s 514 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.14 / 114. Source has 9 `.backdropBlur(...)` calls (plus one
  explanatory comment), 0 `backgroundBlurStyle`, 0 `backgroundEffect`, and no
  ArkGraphics3D component; compiled HAP contains `backdropBlur` and none of
  `backgroundBlurStyle`, `backgroundEffect` or `ZenGlassDepth`. Not
  device-verified: the actual frosted look over live wallpaper, whether
  cross-window sampling occurs, blur radius/tint contrast, full-window blur GPU
  cost, and native title-bar coverage all remain open.

### HarmonyOS Sans as the Gecko sans-serif font (0.1.15)

- **User request:** change Gecko's sans-serif web font to HarmonyOS Sans.
- **Available system families:** the host's `/system/fonts` contains
  `HarmonyOS_Sans.ttf` (family name `HarmonyOS Sans`), `HarmonyOS_Sans_SC.ttf`
  (`HarmonyOS Sans SC`, also `鸿蒙黑体`) and `HarmonyOS_Sans_TC.ttf`
  (`HarmonyOS Sans TC`). Those names were read from the fonts' TTF `name` tables.
  Gecko already enumerates this directory through `gfxFT2FontList::FindFonts()`
  in the OHOS patch, so no native change or bundled font is needed.
- **Startup prefs:** `EntryAbility.ets` now defines
  `GECKO_HARMONYOS_SANS_PREFS` and prepends it to the profile `user.js` written
  before `GeckoViewBoot.init()` (the same startup path that drives WebGL/APZ
  prefs). 12 `user_pref` entries set both `font.name.sans-serif.*` and
  `font.name-list.sans-serif.*`:
  - x-western: name `HarmonyOS Sans`; list `HarmonyOS Sans, HarmonyOS Sans SC`;
  - x-unicode and x-cyrillic: name `HarmonyOS Sans`; list
    `HarmonyOS Sans, HarmonyOS Sans SC, HarmonyOS Sans TC`;
  - zh-CN: name `HarmonyOS Sans SC`; list `HarmonyOS Sans SC, HarmonyOS Sans`;
  - zh-TW and zh-HK: name `HarmonyOS Sans TC`; list
    `HarmonyOS Sans TC, HarmonyOS Sans`.
- **Scope:** only generic `sans-serif` families are changed. Serif, monospace,
  math and other script/locale groups (including ja/ko/th/ar etc.) keep their
  previous defaults; pages that explicitly name a webfont or font family are
  unaffected by generic prefs. Runtime `setCharPref` is not needed because
  `user.js` is applied before the first page load.
- **Verification:** clean build `BUILD SUCCESSFUL in 39 s 646 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.15 / 115. Source has 6 `font.name.sans-serif.*` and 6
  `font.name-list.sans-serif.*` user_pref lines. Compiled `ets/modules.abc`
  contains `GECKO_HARMONYOS_SANS_PREFS`, `font.name.sans-serif.x-western`,
  `font.name-list.sans-serif.x-western`, `font.name.sans-serif.zh-CN` and
  `HarmonyOS Sans SC`. Not device-verified: whether the engine resolves these
  names to the installed font files as expected for actual webpages, mixed
  Latin/CJK runs, synthetic bold/italic, and language-tagged pages. Pages that
  explicitly set `font-family` (for example a site's own webfont) intentionally
  keep that font; this changes the generic `sans-serif` default only.

### Foreground/background battery-efficiency pass (0.1.16)

- **User request and evidence:** the user supplied the system Power & battery
  screen showing Zen Browser at 15% usage and asked to optimize foreground and
  background management and efficiency. No battery percentage drop has been
  measured; these are code-level reductions of controllable work.
- **Lifecycle state:** `EntryAbility.onCreate` seeds `zenAppForeground=true` and
  `zenWindowActive=true`. `onForeground` sets both true, restarts the storage
  guard and resumes page animation; `onBackground` sets `zenAppForeground=false`,
  stops the storage guard and pauses page animation. The main window's
  `windowEvent` updates `zenWindowActive` on `WINDOW_ACTIVE`/`WINDOW_INACTIVE`;
  `onWindowStageDestroy` sets it false and stops the guard. `onDestroy` uses the
  same guard stop path.
- **Blur gating and removal of the full-window pass:** `BrowserPage`, `ZenSidebar`
  and `ZenToolbar` hold `@StorageProp('zenAppForeground')` and
  `@StorageProp('zenWindowActive')`. All eight remaining `.backdropBlur(radius)`
  calls now use `this.appForeground && this.windowActive ? radius : 0`: sidebar
  30, toolbar 24, compact handle 20, suggestions 26, context menu 32, find 20,
  status 18, zoom 22. The 0.1.14 full-window transparent blur Row was deleted
  completely (it covered the opaque web canvas and all gutters); the webview
  canvas and outer gutters therefore no longer carry a blur layer. This trades
  gutter frosting for much less blurred area, especially when the window is
  occluded or inactive.
- **Storage guard cost reduction:** interval changed from 30s to 120s
  (`startStorageGuard`); background/inactive shutdown via `stopStorageGuard` and
  restart on foreground. `storageGuardTick` no longer recursively computes the
  size of the whole `filesDir` and `profile` tree on every tick (those values
  were only diagnostic). It still measures/trims `profile/cache2` each tick;
  the full app-cache directory check now runs every 8th tick (~16 minutes at the
  new cadence). A `storageGuardTicks` counter drives that cadence.
- **Pause active-page animation work in background:** two new JS snippets
  `WEB_BACKGROUND_PAUSE_JS` / `WEB_BACKGROUND_RESUME_JS` are evaluated through
  the existing `GeckoViewBoot.chromeJSCall('evalContent', ...)` bridge from
  `setWebContentBackgroundPaused`. On background they queue
  `window.requestAnimationFrame` callbacks and pause running
  `document.getAnimations()` entries; on foreground they restore rAF and replay
  queued callbacks and animations. Audio/video playback, network and timers are
  deliberately not paused (music/file downloads continue as normal browser
  behavior). The pause is skipped when `nojs` is set and is best-effort
  (try/catch plus a one-line Powered log). If the page navigates while
  backgrounded, the injected paused state belongs to the old document and the
  new document is not paused until the next background cycle.
- **Gecko startup prefs:** `user.js` adds
  `user_pref("gfx.display.max-frame-rate", 60)` (caps WebRender output to 60
  fps on high-refresh displays) and
  `user_pref("browser.sessionstore.interval", 60000)` (default in bundled
  GeckoView prefs is 15000; cuts periodic session-store disk writes). The
  ArkTS session store behavior is unchanged.
- **Limits:** the installed SDK exposes no public API to call
  `docShellIsActive=false`/suspend the whole Gecko engine or its compositor from
  ArkTS; `onBackground` therefore cannot stop all Gecko timers/compositing, and
  no such claim is made. Background tabs are already deactivated by the existing
  `TabManager` (`docShellIsActive=false`); the new pause only targets the active
  page. Actual battery savings, wakeups and fps behavior remain to be measured
  on device.
- **Verification:** clean build `BUILD SUCCESSFUL in 40 s 402 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.16 / 116. Source has 8 dynamic `.backdropBlur` calls and no
  full-window blur Row; compiled `ets/modules.abc` contains `zenAppForeground`,
  `zenWindowActive`, `windowEvent`, `gfx.display.max-frame-rate`,
  `browser.sessionstore.interval`, `WEB_BACKGROUND_PAUSE_JS` and
  `__zenBgPaused`, with 0 `backgroundBlurStyle`/`backgroundEffect` strings.
  Not device-verified: lifecycle ordering on real foreground/background and
  window inactive events, blur re-enable on refocus, background rAF/animation
  pause/resume, storage timer stop/restart, 60fps cap smoothness, and any
  actual Power & battery reduction all need a device run.

### Borderless app-owned window chrome (0.1.17)

- **User request and reference:** the user supplied the current native Zen
  Browser title-bar crop (rounded framework bar with "Zen Browser" text) and a
  Weather screenshot where the weather background fills the entire window, then
  asked to remove the windows framework border so the app background covers the
  whole window.
- **Native decor removed:** after `loadContent` succeeds,
  `EntryAbility.applyImmersiveWindowLayout` now calls
  `mainWin.setWindowDecorVisible(false)`. `applyWindowTransparency` sets
  `setWindowContainerColor('#00000000', '#00000000')` (previously a dark tint)
  and the window background remains `#00000000`, removing the residual caption
  and container tint. The F11 enter/exit path keeps the decor hidden and
  re-hides it after `recover()` / `maximize(EXIT_IMMERSIVE)` so the native
  title bar does not come back after fullscreen. F11 fullscreen still hides the
  app chrome itself (`fullscreenUi`), while normal / maximized / compact modes
  use the in-app title bar.
- **In-app title bar:** the page body is now wrapped as
  `Column { windowBar(); Stack { existing Column + overlays/sidebar } }` so the
  title bar is outside the sidebar/content split and spans the whole window.
  It is 38vp tall, has a translucent `#40181B24` fill and the same gated
  `.backdropBlur(this.appForeground && this.windowActive ? 24 : 0)` as the other
  chrome (a ninth blurred surface), with no box border. The app icon and "Zen
  Browser" label are at the left. The label strip and the weighted `Blank()`
  area call `window.startMoving()` on `TouchType.Down`; maximize/minimize/close
  controls are separate buttons so their touches do not start a move.
- **Window controls:** a drawn square (or overlapping double square when
  maximized) is the maximize/restore button; minimize and close use
  `sys.symbol.minus` and `sys.symbol.xmark`. Each has an accessibility label.
  The page caches the main window from `p1window.getLastWindow(context)` during
  bootstrap (with a lazy fallback for button presses): minimize calls
  `win.minimize()`, maximize/restore checks `win.getWindowStatus()` and calls
  `win.maximize()` / `win.recover()` then hides decor again, close calls
  `UIAbilityContext.terminateSelf()`. `EntryAbility` listens to
  `windowStatusChange` and seeds `AppStorage['zenWindowMaximized']` from
  `getWindowStatus()`; the bar reads it with `@StorageProp`.
  `sys.symbol.ohos_ic_public_restore` / `square_on_square` were rejected by the
  ArkTS resource compiler as unknown, so the maximize/restore glyph is drawn
  with ArkUI rectangles instead of a system symbol.
- **Verification:** clean build `BUILD SUCCESSFUL in 34 s 286 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.17 / 117. Source contains `setWindowDecorVisible(false)` in
  EntryAbility and the F11 paths, `windowBar`, `windowMaximizeButton`,
  `windowControlButton`, `startMoving`, `terminateSelf`, `windowStatusChange`
  and `zenWindowMaximized`; compiled `ets/modules.abc` contains these markers.
  Source now has 9 dynamic `.backdropBlur` calls (window bar 24 plus the
  previous eight). No new permission or native code.
- **Not device-verified:** that the native frame/title bar is completely gone
  and the app background really reaches the rounded window edges; that
  `startMoving()` drags from both the label strip and the blank region and
  `onTouch` mouse/touch routing behaves; that the maximize/restore drawn glyph
  and window status stay in sync (including F11 exit and maximize); that
  minimize/close work with `terminateSelf()` and that session state is flushed;
  that window-edge resize handles remain usable under a hidden decor; and that
  no window shadow/title gap appears around the custom chrome.

### Removed the added window navigation; fixed duplicate native controls (0.1.18)

- **User feedback:** the supplied 0.1.17 crop showed six control glyphs (a corner
  icon plus a drawn square, two minuses, two crosses) and the user asked to fix
  this and remove the added window framework navigation they did not request.
- **Cause:** Huawei's window docs/FAQ state that `setWindowDecorVisible(false)`
  hides the title bar's icon/name/background but the native maximize/minimize/
  close buttons sink into the page area; they must be controlled separately by
  `setWindowTitleButtonVisible(...)`. 0.1.17 drew its own three buttons while
  those native three stayed visible, producing the two control sets.
- **Fix:** all custom window chrome added in 0.1.17 is deleted:
  `windowBar`, `windowControlButton`, `windowMaximizeButton`,
  `beginWindowDrag`, `minimizeWindow`, `toggleMaximizedWindow`,
  `applyToggleMaximize`, `closeWindow`, the cached `mainWindowRef`/bootstrap
  lookup, and the `zenWindowMaximized` state plus `windowStatusChange` listener.
  The extra outer Column + nested Stack used only to place the bar were removed
  too, restoring the 0.1.16 root layout. There is no in-app title bar, app-title
  label, drag hit area or added window buttons.
- **Native controls also hidden:** borderless mode is retained:
  `setWindowDecorVisible(false)` and transparent window container/background
  remain. `EntryAbility.applyImmersiveWindowLayout` also calls
  `setWindowTitleButtonVisible(false, false, false)` (own try/catch) after
  `loadContent`; a new `BrowserPage.hideNativeWindowChrome(win)` helper repeats
  both calls for F11 enter/exit and after recover/maximize. Window minimize,
  maximize and close are now left to the system window manager/taskbar or
  keyboard shortcuts; the app adds no custom controls.
- **Blur count:** the 0.1.17 window-bar blur call was removed, so source has 8
  dynamic `.backdropBlur` calls again (sidebar 30, toolbar 24, compact handle
  20, suggestions 26, context menu 32, find 20, status 18, zoom 22).
- **Verification:** clean build `BUILD SUCCESSFUL in 27 s 548 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.18 / 118. Source/HAP markers: no `windowBar`,
  `windowMaximizeButton`, `windowControlButton`, `zenWindowMaximized`,
  `windowStatusChange` or `startMoving`; `setWindowTitleButtonVisible` appears
  in EntryAbility and in the BrowserPage F11 helper, and `backdropBlur` is still
  present. No new permission or native code.
- **Not device-verified:** that the native three-button overlay is fully hidden
  on the target and no duplicate/glyph remnants remain, that the app background
  fills the entire window with no native frame, and that F11/resizing/taskbar
  window actions remain usable with no in-app drag strip or window buttons.

### Native title buttons only on the right (0.1.19)

- **User clarification:** the user supplied a screenshot of the three native
  window buttons and instructed: "Strictly include the native windows buttons on
  the right hand side, that's it." 0.1.18 had hidden both the native title bar
  and the native three-button overlay. This release restores only those native
  buttons; no custom window bar/navigation returns.
- **Native setup:** `EntryAbility.applyImmersiveWindowLayout` keeps
  `setWindowDecorVisible(false)` and transparent window container/background,
  and changes the title-button call after `loadContent` to
  `setWindowTitleButtonVisible(true, true, true)`. The borderless content
  background still fills the full window. F11 enter/exit paths now use
  `BrowserPage.applyBorderlessWindowChrome(win, showTitleButtons)` (renamed
  from the 0.1.18 helper): `false` hides the three buttons for immersive F11;
  `true` restores them on exit and after `recover()` / `maximize(EXIT_IMMERSIVE)`.
- **Avoiding overlap:** the native title-button area sinks into page content
  after hiding the decor. `EntryAbility.persistTitleButtonRect()` calls
  `mainWin.getTitleButtonRect()` and publishes its `top` and `height` to
  `AppStorage('zenTitleButtonTop')` and `AppStorage('zenTitleButtonHeight')`.
  It is called immediately after showing the buttons, again after 250 ms, and
  from both `windowSizeChange` and `windowStatusChange` listeners.
  `BrowserPage` reads both with `@StorageProp` and sets its main content
  column's top padding (non-fullscreen) to
  `Math.max(10, titleButtonTop + titleButtonHeight + 8)`; the sidebar stays
  full-height and buttons only take space on the right side. In F11 fullscreen
  top padding returns to 0. No `windowBar`, app label, drag handler, custom
  button or blur layer was added back; the blur count stays 8.
- **Verification:** clean build `BUILD SUCCESSFUL in 32 s 937 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.19 / 119. Compiled HAP/source contain
  `setWindowTitleButtonVisible(true)` in EntryAbility and the F11 helper,
  `getTitleButtonRect`, `zenTitleButtonTop`, `zenTitleButtonHeight`, and
  `setWindowDecorVisible(false)`, with no `windowBar`/`windowControlButton`/
  `windowMaximizeButton`/`startMoving`/`zenWindowMaximized`. No new permission.
- **Not device-verified:** whether the native three buttons appear exactly at the
  right and are the only visible window controls; whether their reported rect is
  valid before/after maximize, resize, and F11; whether the reserved top padding
  is visually correct (toolbar not hidden/clipped and no excess empty band);
  button contrast over the glass; and whether window-edge resizing/system taskbar
  actions still work with the decor hidden.

### Compact-mode webview left/right gutter symmetry (0.1.20)

- **User screenshot and diagnosis:** the supplied compact-mode screenshot (no
  sidebar/toolbar, top-left compact handle) shows the white webview reaching to
  x≈1 in the 2508px-wide source image while ending at x≈2490, i.e. no left
  gutter but ~18px right gutter (10vp). In `BrowserPage`'s main-column
  `.padding`, left was `(!compactMode && !fullscreenUi) ? ZEN_SIDEBAR_WIDTH + 8 : 0`
  while right was `fullscreenUi ? 0 : 10`, so compact mode had left 0 / right
  10. Normal mode intentionally offsets the page for the 252vp sidebar plus 8vp
  gap; F11 is full-bleed.
- **Fix:** the left padding is now
  `fullscreenUi ? 0 : (compactMode ? 10 : ZEN_SIDEBAR_WIDTH + 8)`. Compact mode
  (including the transient sidebar overlay) uses symmetric 10vp left/right
  gutters; normal and F11 behaviors are unchanged. No other layout code changed.
- **Verification:** clean build `BUILD SUCCESSFUL in 50 s 834 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.20 / 120. Not device-verified: compact screenshot after installing
  0.1.20, sidebar overlay open/close layout, and that rounded corner/gutter
  rendering looks symmetric on the target DPI.

### Frosted window-border gutters (0.1.21)

- **User request and references:** the user supplied the compact sidebar/menu
  screenshot showing its frosted blur and the main compact-mode screenshot
  showing the 10vp gutters and top title-button band as unblurred desktop
  wallpaper/gradient, then asked to apply the same frosted glass there too.
- **Implementation:** in `BrowserPage.build`, after the fallback image and
  before the main content Column, a full-window transparent `Row` is rendered
  when `!fullscreenUi`:
  `.width('100%').height('100%').backgroundColor(Color.Transparent)
  .backdropBlur(this.appForeground && this.windowActive ? 30 : 0)
  .hitTestBehavior(HitTestMode.None)
  .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])`.
  It sits beneath the opaque webview and the other glass surfaces, so only the
  transparent window-border/gutter area (and the backdrop behind the chrome) is
  affected. It is absent in F11 fullscreen and drops to radius 0 when the app is
  backgrounded or the window inactive. No tint is added: the user asked for the
  wallpaper gradient to remain visible through the frost.
- **Tradeoff:** this re-introduces a full-window blur pass that was removed in
  0.1.16 for battery. It follows the same foreground/window-active gate and
  fullscreen omission as the eight existing surface blurs; source now has 9
  `.backdropBlur` calls (gutter pass 30 + sidebar 30, toolbar 24, handle 20,
  suggestions 26, menu 32, find 20, status 18, zoom 22). GPU cost needs a device
  check.
- **Cross-window limit:** ArkUI `backdropBlur` samples the visual content behind
  the component within the current window. The sidebar/menu screenshot blurs
  in-window page content; whether this new root pass samples the OS desktop
  wallpaper visible through the transparent main window is renderer/compositor
  dependent and remains unverified. If the target compositor does not expose the
  desktop to ArkUI backdrop sampling, the border stays the original wallpaper
  gradient instead of becoming visibly blurred; there is no public window-level
  blur API in the installed SDK.
- **Verification:** clean build `BUILD SUCCESSFUL in 38 s 541 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.21 / 121. Source has the new guarded full-window backdropBlur Row
  (9 calls total); compiled HAP contains `backdropBlur`, still 0
  `backgroundBlurStyle`/`backgroundEffect`, and retains the borderless native
  title-button markers. Not device-verified: actual wallpaper blur in the
  gutters, F11 hide and inactive radius-0 gating, tint/no-tint readability and
  the extra GPU cost.

### Removed the ambient gradient covering transparent gutters (0.1.22)

- **User feedback:** after 0.1.21 the user said the gradient is covering the
  frosted transparent gutters and asked to remove the gradient.
- **Cause:** the gradient seen in the border was the baked 1600×1000
  `zen_ambient.jpg` fallback, not the desktop wallpaper. Sampling the previous
  screenshot's border pixels matches the ambient image (e.g. top-left
  `(109,64,47)` vs ambient `(113,66,48)`; top-centre `(51,57,82)` vs
  `(52,58,84)`). The fallback rendered whenever `@StorageProp zenWindowTransparent`
  was false. `onWindowStageCreate` initialised it false, and
  `applyWindowTransparency` set it true only after both
  `setWindowBackgroundColor('#00000000')` and `setWindowContainerColor('#00000000',
  '#00000000')`; if the optional container-colour call threw, the shared catch set
  the state to false and the opaque ambient image covered the live transparent
  window (and its blur). Device logs would be needed to confirm which optional
  call threw; the image/state relationship is clear from source and screenshot.
- **Fix:** removed the `if (!this.windowTransparent) Image(zen_ambient.jpg)...`
  fallback and the `@StorageProp('zenWindowTransparent')` field from
  `BrowserPage`, changed the root Column's background to always
  `Color.Transparent`, and deleted `entry/src/main/resources/base/media/zen_ambient.jpg`.
  Removed the `zenWindowTransparent` initialisation/assignments from
  `EntryAbility`. `applyWindowTransparency` now clears the window background
  first, then runs `setWindowContainerColor` in its own nested try/catch; failure
  of the optional container call is logged but can no longer disable live
  transparency or cause a gradient overlay. If the background-clear API itself
  fails, there is now no fallback image (by user request) and the window keeps
  the platform default; that remains to verify.
- **Verification:** clean build `BUILD SUCCESSFUL in 30 s 857 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.22 / 122. HAP contains no `zen_ambient` entry, and compiled
  `ets/modules.abc` has no `zen_ambient`/`windowTransparent`/
  `zenWindowTransparent` string; `setWindowContainerColor` (2),
  `setWindowTitleButtonVisible` (2) and `backdropBlur` remain. Source has 9
  `.backdropBlur` calls and no ambient/windowTransparent references. No new
  permission or native code. Not device-verified: that real desktop wallpaper
  (rather than an opaque platform background) now shows through the gutters,
  that the gutter blur is visible, and whether the container-colour call was
  actually the failing optional call.

### Why the chrome stayed solid: window container colour remains opaque (0.1.23)

- **User report:** after 0.1.22 the chrome is a solid dark grey instead of
  showing frosted desktop wallpaper; the user asked to explore why it is not
  producing frosted glass.
- **Screenshot evidence:** the 2125×1462 screenshot's border pixels are
  essentially uniform grey—(300,45)=(50,50,50), (1000,45)=(51,51,51),
  (30,700)=(51,51,51), (2100,450)=(50,50,50). This is neither the removed
  `zen_ambient` gradient nor a blurred desktop; it is an opaque window
  container behind the transparent ArkUI content. Removing the ambient image
  worked (no ambient entry/marker in HAP), so the remaining solid layer is
  outside ArkUI's root Stack.
- **Root cause in our call:** `EntryAbility.applyWindowTransparency` called
  `setWindowContainerColor('#00000000', '#00000000')`. The official API contract
  says `activeColor` is the container colour while focused and `inactiveColor`
  while unfocused, and **“The opacity is fixed at 'FF'”** for `inactiveColor`.
  The official example uses active `'#00000000'` and inactive `'#FF000000'`.
  Passing transparent for the inactive state is not the supported transparent
  window setup; the container stayed solid. The optional container-colour call's
  exception was caught with `JSON.stringify(error)`, which also loses
  `BusinessError.code`/`message` because those properties are not enumerable.
- **Fix:** call
  `mainWin.setWindowContainerColor('#00000000', '#FF1A1A1A')` after
  `loadContent` (active/focused transparent, inactive opaque dark; opaque-alpha
  requirement satisfied). Both catch blocks now cast to `BusinessError` and log
  `code` and `message` with `%{public}d/%{public}s`, so a remaining failure is
  diagnosable. `setWindowBackgroundColor('#00000000')` still runs first.
  Expected OS behaviour: a focused window has a transparent container; when
  another window is focused it becomes opaque dark, because the platform does
  not allow an unfocused transparent main-window container. A screenshot taken
  while the browser is unfocused will therefore show solid dark even after this
  fix.
- **Secondary finding — real desktop blur:** component-level `.backdropBlur()`
  is the only blur API available to a normal app here. The official "Controlling
  Window Appearance" guide says window-level content/background blur
  (`setBlur`/`setBackdropBlur`) is only for system windows, global floating
  windows and dialog windows. The installed API-26 `@ohos.window` declarations
  expose no public general-app `setBackdropBlur`, `setBackdropBlurStyle` or
  `setWindowBackgroundBlur` (searched the SDK; no matches). ArkUI
  `backdropBlur` is documented as sampling the visual content behind the
  component; whether it can sample through a fully transparent top-level window
  to the desktop is not guaranteed and cannot be confirmed without the device.
  Once the focused container is actually transparent, the device will show
  whether the retained root `backdropBlur(30)` layer blurs the wallpaper or only
  in-window content. If it only samples in-window content, a real frosted
  desktop border is not achievable through the public APIs; a translucent tint
  would be an imitation, not blur, and was deliberately not added.
- **Verification:** clean build `BUILD SUCCESSFUL in 36 s 663 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.23 / 123; compiled HAP contains `FF1A1A1A`, both `00000000` and
  `setWindowContainerColor` (2 occurrences). No new permission/native code.
  Not device-verified: that the focused container is now transparent and
  desktop visible, that the root backdropBlur samples it, whether the screenshot
  was taken while unfocused, and any remaining BusinessError code in logs.

### Web `window.open` sign-in popups with real opener (0.1.24)

- **User report / screenshot:** SoundCloud's "Create an account or sign in"
  dialog showed red "Please enable popup windows and try again." after the
  user asked to add a popup window for web account sign-in.
- **Cause in the port:** `ohosInstallNewTabHooks()` in geckoview.js replaced
  every page's `window.open` with a chrome-exported function that called
  `ohosOpenNewTab(url)` and **returned `null`**. SoundCloud's popup detector
  correctly treated that as popup-blocked. Merely opening a normal tab would
  also lose the WindowProxy/opener that OAuth callback pages use for
  `window.opener.postMessage()` and `window.close()`.
- **Native path used instead:** unmodified content `window.open` reaches
  `nsWindowWatcher` → `nsContentTreeOwner::ProvideWindow` →
  `GeckoViewNavigation.createContentWindow(aUri, aOpenWindowInfo, aWhere, ...)`.
  GeckoView's normal path sends `GeckoView:OnNewSession`; the port's C++ hook
  answers this by opening a second top-level Gecko window, which has no EGL
  surface in the single-surface OHOS port. It therefore cannot be shown.
- **Chrome JS patch (packed into omni.ja):**
  - Removed the `const openImpl ... ww.open = Cu.exportFunction(...)` override
    from `ohosInstallNewTabHooks`. The target=_blank anchor click interceptor
    and its `__opentab__` ordinary-new-tab path are unchanged.
  - Extended `TabManager.createBrowserForSession(aSessionId, aInitialUrl, aOpenWindowInfo)`
    to assign `browser.openWindowInfo = aOpenWindowInfo` before
    `ModuleManager.init` appends the `<browser>` (the opener must be known at
    browsing-context creation).
  - Added `TabManager.createPopupForContentWindow(aOpenWindowInfo, aUri)`: it
    allocates a popup engine id from 1,000,000 upward (outside the ArkTS
    `nextEngineIndex` range), creates a background tab browser with the opener
    info, marks `browser.__ohosPopupId`, and publishes
    `airweb-tab-state` `{session:"__popup__", url:JSON({id,url})}`.
  - `GeckoViewNavigation.createContentWindow` checks for an
    `aOpenWindowInfo` + new-tab `where` + `this.window.TabManager` and returns
    that browser's `browsingContext` directly. `nsWindowWatcher` then performs
    its normal opener checks, sets the name/opener and loads the URI, so the
    requesting page receives a real WindowProxy with `opener` instead of null.
  - `ohosInstallNewTabHooks` installs a popup-only `window.close()` shim that
    publishes `{session:"__popupclose__", url:JSON({id})}` rather than allowing
    an untracked tab context to close itself.
- **ArkTS integration (BrowserPage):** added `WebPopupInfo`, a
  `popupOpenerByEngine` map, and `__popup__`/`__popupclose__` branches in
  `onGeckoTitleChanged`. `adoptWebPopup` creates a tab model, binds the existing
  popup engine id (does not call `createSession` again), switches to it, marks
  it navigating and starts the watchdog. `closeWebPopup` selects the opener tab
  if still alive, then closes the popup tab and its Gecko session. The opener is
  the active tab at the moment the `__popup__` event is received.
- **Architecture limit:** this port has one EGL surface, so the popup is a new
  tab inside the same Gecko/ArkUI window, not a separate floating OS window. It
  has a real WindowProxy/opener relationship and participates in the tab strip
  and session persistence. A separate top-level OS popup window remains
  unsupported by the port's single-surface design.
- **Verification:** clean build `BUILD SUCCESSFUL in 24 s 337 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.24 / 124. Both modified JS files pass `node --check`. The built
  HSP's single `resources/rawfile/omni.ja` is 65,454,896 bytes, SHA-256
  `39807588610b8f68fa7bc5aa747686ed0b0a6e39a5c6a6eda9d53ad2645099ca`, and was
  extracted from the HAP/HSP to confirm it contains
  `createPopupForContentWindow`, the `GeckoViewNavigation` hook, the
  `__popup__`/`__popupclose__` events, and no `const openImpl` override.
  `engine/patches/zen-ohos-web-popup-0.1.24.patch` records this exact omni.ja
  change. No new permissions or native binaries were changed.
- **Not device-verified:** SoundCloud OAuth (Google/Facebook/Apple) opening and
  rendering the provider in the popup tab; `nsWindowWatcher` accepting the
  same-window tab's BC/opener without the second-window path; actual
  `opener.postMessage` delivery; `window.close()` returning to the opener;
  multi-step redirects/COOP interplay; and that ordinary target=_blank/new-tab
  flows are unaffected.

### Why 0.1.24 stayed stuck on Gecko: popup-location and blocker prefs (0.1.25)

- **User report:** the SoundCloud sign-in dialog still showed "Please enable
  popup windows and try again." and the attempt was stuck in Gecko.
- **Primary cause:** the packaged GeckoView defaults set
  `browser.link.open_newwindow` to **1** (`defaults/pref/00-geckoview-prefs.js:40`),
  i.e. `nsIBrowserDOMWindow.OPEN_CURRENTWINDOW`. The 0.1.24 JS branch in
  `GeckoViewNavigation.createContentWindow` is gated on `#isNewTab(aWhere)`
  (OPEN_NEWTAB/BACKGROUND/FOREGROUND/NEWWINDOW); it does not handle
  OPEN_CURRENTWINDOW. With the pref at 1, `window.open` therefore bypassed the
  new-tab popup path and fell through to the old GeckoView OnNewSession /
  second-window logic, which cannot display on this single-surface port and can
  stall. `nsContentTreeOwner::ProvideWindow` only sets `windowIsNew=true` for a
  where other than OPEN_CURRENTWINDOW, so this path also did not match the
  same-window tab expected at 0.1.24.
- **Secondary blocker:** GeckoView also defaults
  `dom.disable_open_during_load` to **true**. Native `window.open` is subject to
  that popup blocker; if the synthetic XComponent click is not recognised as
  user activation, `window.open` returns null before the new-tab branch too.
- **Fix:** write `user_pref("browser.link.open_newwindow", 3);` to the profile
  user.js before Gecko starts (3 = OPEN_NEWTAB), and apply the same integer at
  runtime in the delayed prefs block. The shipped `libgeckoview.so` already
  exported `setIntPref` but the repo's `index.d.ts` and GeckoViewBoot facade
  lacked it; both now expose `setIntPref(name, value)`.
- **Settings toggle:** added SettingsRepository key
  `browser.content.popupWindows` (default **true**) with
  `isPopupWindowsEnabled()`/`setPopupWindowsEnabled()`, included in export
  snapshot. SettingsView adds a `Content` section toggle "Allow pop-up windows"
  (`popupWindowsEnabled`, callback `onTogglePopupWindows`). BrowserPage loads it
  during bootstrap, calls `applyPopupPrefs()` after engine start and on toggle:
  `dom.disable_open_during_load = !popupWindowsEnabled` and
  `browser.link.open_newwindow = 3` (setIntPref). EntryAbility reads the same
  SettingsRepository before writing user.js and writes
  `dom.disable_open_during_load` true/false according to the persisted setting.
  With the default on, OAuth popups should pass the blocker; off restores
  blocking.
- **UI semantics:** the popup still opens as a new tab inside the single Gecko
  surface (the 0.1.24 `GeckoViewNavigation` + ArkTS `__popup__` flow). The
  settings row describes it as "windowed tab" because a separate floating OS
  window is unsupported by this port's one-surface architecture.
- **Verification:** clean build `BUILD SUCCESSFUL in 20 s 921 ms`; 71/71 tasks
  after one transient hvigor mutex crash on the previous attempt. CodeLinter
  exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP metadata
  0.1.25 / 125. HAP strings include `POPUP_WINDOWS`, `popupWindowsEnabled`,
  `applyPopupPrefs`, `link.open_newwindow`, `disable_open_during_load` and
  `setIntPref`. HSP omni.ja hash unchanged from 0.1.24
  (`39807588610b8f68fa7bc5aa747686ed0b0a6e39a5c6a6eda9d53ad2645099ca`), still
  contains the popup-tab hook and no null window.open override. The previous
  C++ compile run had rebuilt libgeckoview; HSP size changed to 295,634,138.
  No JS file was changed in this version.
- **Not device-verified:** the default pref being read before the first
  window.open; setIntPref working on device; the toggle persisting and taking
  effect without restart; OAuth completing; whether user activation would have
  allowed the popup even with the blocker on; and whether any other GeckoView
  pref still blocks the OPEN_NEWTAB path.

### Real floating OS sign-in subwindow (0.1.26)

- **User request:** after the single-surface limitation was explained, the user
  explicitly asked to implement a separate floating OS window for account
  sign-in.
- **Mechanism without a second Gecko engine:** the port has one EGL renderer,
  but the OHOS native window pointer is process-global
  (`OHOS_GetNativeWindow()` / `GeckoBridge_SetNativeWindow()`) and v243 of the
  port invalidates the cached EGLSurface whenever that pointer changes so
  `RenderCompositorEGL::BeginFrame` destroys and lazily recreates it on the new
  window. A second XComponent using `libraryname: 'geckoxcomp'` in a real OS
  subwindow calls the same `OnSurfaceCreated` path, so the renderer can be
  rebound to the popup window without a second Gecko engine.
- **New page and route:** added `entry/src/main/ets/pages/GeckoPopupPage.ets`
  (`@Entry`), registered as `pages/GeckoPopupPage` in `main_pages.json`. It
  renders `GeckoSurface` with `surfaceElementId: 'gecko-popup-surface'` and
  `showPlaceholder: false`. `GeckoSurface` gained `@Prop surfaceElementId`
  (default `'gecko-surface'`) and passes it to the XComponent id.
- **Opening the real OS window (BrowserPage):**
  - `adoptWebPopup` now creates the hidden tab with `activate=false`, adds its
    id to `popupTabIds`, records the opener tab/engine, binds the Gecko popup
    session, and calls `openFloatingPopupWindow(engineIndex)`. It does **not**
    switch the main surface to the popup or set it active.
  - `openFloatingPopupWindow` obtains the main `Window` with
    `getLastWindow(context)`, reads `getWindowProperties().windowRect`, clamps
    the size to 360–640 × 440–820 px within that rect, centers it, and calls
    `mainWin.createSubWindowWithOptions('zen-web-popup', options)` with
    `title: 'Sign in'`, `decorEnabled: true`, `isModal: false`, and the
    computed `windowRect`. It subscribes to
    `windowEvent == WindowEventType.WINDOW_DESTROYED`, calls
    `setUIContent('pages/GeckoPopupPage')`, then `showWindow()`.
  - After a 250 ms delay (letting the popup XComponent run OnSurfaceCreated and
    take the process-global native window pointer), it calls
    `GeckoViewBoot.switchToSession(popupEngine)` and `forceRepaint()`. Errors
    destroy the subwindow and finalize.
  - The settings text is updated to “Open account sign-in pop-ups in a separate
    floating window”.
- **Closing/restoring:** popup `window.close()` still hits the 0.1.24 hook and
  emits `__popupclose__`; `closeWebPopup` now calls the subwindow's
  `destroyWindow()` and finalizes after 80 ms. The native OS close button
  triggers `WINDOW_DESTROYED`, which also calls
  `finalizeWebPopupWindow()` (guarded by `popupFinalizeInProgress`). Finalize
  switches Gecko back to the recorded opener engine, closes the popup Gecko
  session and its hidden tab, removes popup maps, and increments
  `popupSurfaceGeneration`. The main build conditionally selects one of two
  GeckoSurface branches (`gecko-main-surface-a` / `-b`) on that parity, so the
  old XComponent is destroyed and a new main XComponent OnSurfaceCreated
  re-arms the global native window pointer to the main window. A repaint is
  forced after 180 ms. The hidden popup tab is skipped in `syncTabs` and
  persistence is paused while `popupWindowOpen`.
- **Still one Gecko engine:** the popup is a separate real decorated OS window
  and a separate Gecko session, but it shares the process-global EGL renderer
  and native window pointer (rebound between two XComponents). It is not a
  second independent Gecko instance.
- **Verification:** clean build `BUILD SUCCESSFUL in 30 s 167 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.26 / 126; HAP contains `GeckoPopupPage` markers,
  `createSubWindowWithOptions`, `popupSurfaceGeneration`,
  `finalizeWebPopupWindow` and the profile's page route. HSP is unchanged from
  0.1.25 (same omni.ja popup JS, 295,634,138 bytes). No new native code,
  permission or binary. 
- **Not device-verified (critical):** whether the second XComponent's
  OnSurfaceCreated actually rebinds the running renderer to the floating window
  and EGLSurface recreation paints there without a blank/crash; whether the
  main window stays alive while its surface is replaced and rebinds correctly
  after remount; WindowEvent ordering vs XComponent OnSurfaceDestroyed; input/
  IME/wheel routing from the popup XComponent; subwindow show position/decor
  behavior; OAuth postMessage/window.close across the hidden tab; and whether
  the subwindow closes cleanly without leaving a blank main window.

### Chrome frost lost when Control Panel takes focus (0.1.27)

- **User report/video:** on HarmonyOS PC, opening the out-of-app Control Panel
  while the browser is unfocused makes the chrome frosted glass turn into plain
  transparency, producing a messy UI. This is a focus/visibility-gating bug.
- **Cause:** all nine `.backdropBlur(...)` gates were conditioned on
  `this.appForeground && this.windowActive ? radius : 0`. Opening Control Panel
  or focusing another window sends `windowEvent = WINDOW_INACTIVE`, making
  `zenWindowActive=false`; if the ability also backgrounds, `zenAppForeground`
  becomes false. Either way every radius became 0 while the translucent RGBA
  tints remained, so the sidebar, toolbar, compact handle, suggestions,
  context menu, find bar, status pill, zoom strip and full-window gutter looked
  transparent rather than frosted.
- **Fix:** EntryAbility now maintains `AppStorage('zenWindowVisible')`:
  initialised true in `onCreate`; set true on `WINDOW_SHOWN` / `WINDOW_ACTIVE`
  and in `onForeground`; set false on `WINDOW_HIDDEN` / `WINDOW_DESTROYED` and
  in `onWindowStageDestroy`. `WINDOW_INACTIVE` and `onBackground` do not clear
  it. `zenWindowActive` and `zenAppForeground` remain for other state but no
  longer gate blur.
- **UI changes:** `BrowserPage`, `ZenToolbar` and `ZenSidebar` now declare
  `@StorageProp('zenWindowVisible') private windowVisible` and every blur gate
  uses `this.windowVisible ? radius : 0` (sidebar 30, toolbar 24, handle 20,
  suggestions 26, menu 32, find 20, status 18, zoom 22, full-window gutter 30).
  Opening Control Panel or clicking another window leaves the nine blurs
  active. Minimising/hiding/destroying the window turns them off; returning via
  `WINDOW_SHOWN`/`onForeground` turns them back on.
- **Remaining visual note:** the inactive main-window container is still opaque
  `#FF1A1A1A` because the OS fixes inactive alpha at FF (0.1.23); chrome frost
  now remains readable over it. Background page-animation pause/storage-guard
  stop still follow `zenAppForeground`; while a visible window is unfocused the
  blur remains active, which is a small deliberate battery trade-off.
- **Verification:** clean build `BUILD SUCCESSFUL in 24 s 982 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.27 / 127. HAP contains `zenWindowVisible` and `windowVisible`;
  source has no remaining `this.appForeground && this.windowActive ?` blur
  gates and all nine use `this.windowVisible ?`. HSP unchanged from 0.1.26
  (same omni.ja/engine; 295,634,138 bytes).
- **Not device-verified:** whether HarmonyOS PC's Control Panel delivery is
  indeed `WINDOW_INACTIVE` (not `WINDOW_HIDDEN`) and the new state keeps all
  chrome frosted while it is open; whether opening Control Panel also fires
  `onBackground` without changing visibility; whether returning/minimising
  toggles correctly; and the battery impact of blur while a visible window is
  unfocused.

### ArkWeb login popup dialog and OAuth handoff (0.1.28)

- **Request:** the user asked for a Chromium/ArkWeb-style pop-up dialog WebView
  for account login after choosing a provider such as Google, because the
  Gecko-based Zen Browser lacks one. This replaces the 0.1.26 attempt to render
  a second Gecko surface in the subwindow: the dialog now uses ArkWeb's `Web`
  component.
- **Gecko content shim (`geckoview.js` in omni.ja):** on page load,
  `ohosInstallNewTabHooks` installs a content-visible `window.open` override
  (`__ohosArkOpenHooked`). It allocates an `ark_<time>_<seq>` id, publishes
  `airweb-tab-state` session `__arkpopup__` with `{id,url}` and returns a
  WindowProxy-like stub created with `Cu.cloneInto({...}, wwo,
  {cloneFunctions:true})` (`closed:false`, `focus`, `blur`, `close`,
  `postMessage`). A module-level `ohosArkPopups` Map keeps the opener window
  and stub per id.
- **Chrome bridge additions:** `OHOSChromeBridge.call` handles
  `deliverArkPopupMessage` (`{id,data}` parsed as JSON and forwarded with
  `entry.win.postMessage(data, '*')`) and `markArkPopupClosed` (sets
  `entry.stub.closed = true` and removes the map entry).
- **ArkTS handler (BrowserPage):** a new `__arkpopup__` branch calls
  `openArkPopup`: parses `ArkPopupInfo {id:string,url:string}`, stores
  `zenPopupId` / `zenPopupUrl` in AppStorage, and calls
  `openArkLoginWindow`. That uses `createSubWindowWithOptions('zen-ark-login',
  options)` with title "Sign in", `decorEnabled:true`, `isModal:false`, and
  centered size 420–760 × 500–900 px clamped to the main window. It calls
  `setUIContent('pages/WebLoginPopupPage')` and `showWindow()`. The main Gecko
  tab/session/surface is not switched or remounted. WINDOW_DESTROYED calls
  `finalizeArkLoginWindow` (clears state and calls `markArkPopupClosed`).
  There is no hidden popup tab and no Gecko surface generation increment for
  this path.
- **New ArkWeb page (WebLoginPopupPage.ets):** registered in `main_pages.json`.
  It renders `Web({src: popupUrl, controller})` with `javaScriptAccess(true)`,
  `domStorageAccess(true)`, the `.javaScriptProxy({object: bridge,
  name:'zenPopupBridge', methodList:['postMessage','close']})` attribute and
  `.javaScriptOnDocumentStart([{script: OPENER_SHIM, scriptRules:['*']}])`.
  It also re-runs the shim in `onPageBegin`. The shim defines a fake
  `window.opener` whose `postMessage(data,targetOrigin)` calls
  `zenPopupBridge.postMessage(JSON.stringify(data), targetOrigin, origin)`,
  overrides `window.close` to call `bridge.close()` and replaces
  `window.open(url)` with same-window navigation. Bridge `postMessage` calls
  `GeckoViewBoot.chromeJSCall('deliverArkPopupMessage', ...)`; bridge `close`
  destroys the subwindow via `window.findWindow('zen-ark-login')`, which then
  fires WINDOW_DESTROYED and finalization.
- **Prior paths:** `__popup__`/`adoptWebPopup` + the GeckoPopupPage XComponent
  rebinding code from 0.1.24/0.1.26, and the 0.1.25 popup prefs/settings, are
  still present but normal content `window.open` is now intercepted by the
  ArkWeb shim before GeckoViewNavigation. target=_blank anchor interception is
  unchanged.
- **Verification:** clean build `BUILD SUCCESSFUL in 34 s 988 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.28 / 128; HAP strings include `WebLoginPopupPage`,
  `zenPopupBridge`, `deliverArkPopupMessage`, `markArkPopupClosed`,
  `__arkpopup__`; route `pages/WebLoginPopupPage` registered. HSP grew to
  295,636,778 bytes; its rawfile omni.ja is 65,457,536 bytes, SHA-256
  `4847923735ff1ded5d6a049ee935d1d16f7d86bdf100e800d6c71e405dcd2f85`; contains
  `ohosArkPopupSeq`, `deliverArkPopupMessage` and the wwo.open override.
  Patch delta recorded in `engine/patches/zen-ohos-arkpopup-0.1.28.patch`.
- **Not device-verified (critical):** whether ArkWeb loads in the subwindow on
  this device/API image; whether `Cu.cloneInto` returns an acceptable
  WindowProxy stub to SoundCloud and other OAuth pages; whether provider
  captcha/session inputs work in ArkWeb; whether the callback page's
  `opener.postMessage` is accepted by the Gecko opener (origin is now the
  opener origin through `window.postMessage`, and `event.source` is not the
  stub); whether window.close findWindow finds only the login window; whether
  cookies/session set in ArkWeb need syncing back to Gecko; whether Google
  rejects Embedded WebView sign-in; and whether other sites calling
  window.open (about:blank, print, share) regress. No device test was possible
  (hdc shell ECONNREFUSED, Computer Use denied).

### Why the ArkWeb login dialog still did not open (0.1.29)

- **User report:** "Still not doing it here, why, investigate" with a new
  screen recording. In the recording the SoundCloud sign-in modal remains
  after clicking "Continue with Google"; no separate Sign in window or ArkWeb
  content appears. The earlier explanation (single Gecko surface) was not the
  blocker for this new path.
- **Root cause found in source (not an ArkWeb load failure):**
  `EntryAbility.ets` registered `onTitle(title, url, session)` and only
  relayed an event into `geckoTitleEvent` when
  `title.length > 0 || session === '__opentab__' || session === '__scroll__'`.
  The new `window.open` shim notifies
  `airweb-tab-state` with
  `{session: "__arkpopup__", title: "", url: JSON.stringify({id,url})}` — its
  title is empty. It was therefore dropped in EntryAbility. BrowserPage's
  `__arkpopup__` branch (`openArkPopup` → create `zen-ark-login` subwindow →
  `WebLoginPopupPage`) never ran. The same zero-title filter also dropped the
  0.1.24 `__popup__` / `__popupclose__` events, explaining why that path never
  worked either; those events also have `title: ""`.
- **Fix:** the onTitle filter now also forwards
  `session === '__arkpopup__' || session === '__popup__' || session === '__popupclose__'`
  (with an explanatory comment). No JavaScript or ArkWeb page changes were
  needed. All zero-title popup control events now reach the BrowserPage
  watcher; the ArkWeb dialog path is unchanged from 0.1.28.
- **Verification:** clean build `BUILD SUCCESSFUL in 33 s 15 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.29 / 129. HAP is 5,074,119 bytes and contains `__arkpopup__`
  plus the other control-session strings; EntryAbility source is synced to the
  sanitized build. HSP is 295,636,778 bytes, unchanged size from 0.1.28 (same
  omni.ja popup JS, hash
  `4847923735ff1ded5d6a049ee935d1d16f7d86bdf100e800d6c71e405dcd2f85`,
  rebuilt archive hash differs).
- **Still to device-verify after the relay is fixed:** whether the subwindow
  now opens, ArkWeb loads the provider page, OAuth callbacks reach the Gecko
  opener and login completes; and the previous 0.1.28 unknowns (Cu.cloneInto
  stub, postMessage source/origin, cookies, embedded-WebView policy). This
  relay filter is the first proven blocker; no claim is made that ArkWeb login
  is fully working until a device run confirms it.

### ArkWeb login dialog never loaded: sign-in modal is in an iframe (0.1.30)

- **New user recording:** after 0.1.29, clicking Continue with Google now makes a
  decorated "Sign in" window appear, but its content is a plain white pane.
  The user asks for the Google button to reach the Sign in dialog with the
  mobile account UI.
- **Root cause traced in the video + SoundCloud page:** SoundCloud renders its
  "Create an account or sign in" modal inside a cross-origin iframe at
  `https://secure.soundcloud.com/web-auth?...&embedded_in_iframe=true`.
  The 0.1.28 ArkWeb `window.open` shim (`ohosArkOpenHookForWindow`, then inline
  in `ohosInstallNewTabHooks`) was installed only on the *top-level*
  `browser.contentWindow`. The iframe's own `window.open` was untouched, so
  the Google click took GeckoViewNavigation's native path and emitted
  `__popup__`. After 0.1.29's relay filter was fixed, that path opened the old
  GeckoPopupPage subwindow (Gecko surface) — not WebLoginPopupPage/ArkWeb.
  That blank Gecko surface is consistent with the white Sign in window in the
  0.1.30 recording.
- **Fix in Gecko chrome JS (omni.ja):**
  - Extract the inline hook into `ohosArkOpenHookForWindow(aWindow)`; it
    creates the Cu.cloneInto WindowProxy stub, stores `{win,stub}` in
    `ohosArkPopups` (now `win` can be an iframe window), and emits the same
    `__arkpopup__ {id,url}`.
  - `ohosArkInstallFrameHooks(topWindow)` enumerates `topWindow.frames` and
    calls the helper for each. `ohosInstallNewTabHooks` calls it after
    installing the top-level hook.
  - An observer registered at startup via
    `Services.obs.addObserver(..., "document-element-inserted")` installs the
    hook on every newly created content document (including late-created auth
    iframes). A 400 ms chrome-window poll over `TabManager._tabs` frames is a
    fallback; the per-window `__ohosArkOpenHooked` guard makes it idempotent.
  - `deliverArkPopupMessage`/`markArkPopupClosed` are unchanged; since the Map
    entry now stores the iframe window, postMessage is delivered back to the
    iframe that called window.open. Patch record:
    `engine/patches/zen-ohos-arkpopup-frames-0.1.30.patch`.
- **ArkWeb dialog changes (WebLoginPopupPage.ets):**
  - `.userAgent(LOGIN_MOBILE_CHROME_UA)` with
    `Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36`
    (no WebView "wv" token) so Google serves its mobile account chooser/sign-in
    UI rather than a desktop page.
  - `webview.WebviewController.initializeWebEngine()` is called once at startup
    in EntryAbility.onCreate (and again defensively in aboutToAppear) to avoid
    the white pane while ArkWeb's native engine initialises on first use.
  - Page-begin/page-end host logging plus `onErrorReceive` error code/info
    logging under tag `ZenLogin`; URL is not printed (only host).
- **Verification:** clean build `BUILD SUCCESSFUL in 34 s 361 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.30 / 130; contains `LOGIN_MOBILE_CHROME_UA`, `initializeWebEngine`,
  `onErrorReceive`. HSP 295,638,686 bytes; rawfile omni.ja 65,459,444 bytes,
  SHA-256 `722bd45516ba0a041878f164b9447a15110ccbae0834b24237344080b6bd9c47`,
  with `ohosArkOpenHookForWindow`, `document-element-inserted` and
  `ohosArkStartFramePoll` markers.
- **Still device-verify:** the observer/poll must actually reach the
  secure.soundcloud.com iframe and replace its `window.open` before the Google
  click; the ArkWeb dialog must now render the mobile Google account page;
  Google may still reject an embedded ArkWeb user agent ("browser or app may
  not be secure"); OAuth callback postMessage source/origin and cookie/session
  transfer remain unverified. If white persists, use `ZenLogin` logs
  (`login page url length`, `page begin host`, `page end host`, load error
  code/info) to see whether WebLoginPopupPage ran and what URL failed.

### Still white after the iframe hook: popup.location.assign was missing (0.1.31)

- **User report:** after 0.1.30, clicking Continue with Google on SoundCloud
  still leaves a white Sign in dialog. The user linked `https://myaccount.google.com/`
  and asks about Google/Facebook/Apple on SoundCloud.
- **Proven cause in SoundCloud's auth bundle:** fetched the live
  `https://secure.sndcdn.com/web_auth-155c8dd7226e933816d4.js` while the auth
  iframe was open and found its provider flow:
  `o=window.open("about:blank","_blank","width=450px,height=600px")`, wait for
  `Promise.all([providerAuth, getAuthSessionValues()])`, then execute
  `o && o.location.assign(d)` where `d` is the generated Google/Facebook/Apple
  OAuth URL. The 0.1.30 WindowProxy stub had only `closed`, `focus`, `blur`,
  `close`, `postMessage`; `o.location` was undefined, so the assign threw
  before any navigation. WebLoginPopupPage therefore stayed on about:blank —
  the white pane. This also explains why the iframe-level hook worked in
  0.1.30 yet showed nothing.
  This manual Chrome check also confirmed the Google button's direct call
  arguments are `about:blank`, `_blank`, `width=450px,height=600px`; the URL
  is assigned only in the async continuation.
- **Fix (0.1.31):**
  - geckoview.js `baseStub` now exposes `location.assign(url)`,
    `location.replace(url)`, and a no-op `reload()`. `assign`/`replace` call
    `sendNavigation`, which resolves relative URLs with
    `new URL(target, wwo.location.href).href` and emits
    `airweb-tab-state {session:"__arkpopupnav__", title:"", url:"{id,url}"}`.
  - EntryAbility's zero-title relay allow-list now also contains
    `__arkpopupnav__`.
  - BrowserPage handles `__arkpopupnav__` in `navigateArkPopup`: validates the
    id, updates AppStorage `zenPopupUrl`, and recovers by opening the dialog
    with the provider URL if the initial `__arkpopup__` was coalesced/lost.
  - WebLoginPopupPage's `@StorageProp('zenPopupUrl')` now has
    `@Watch('onPopupUrlChanged')`; the watcher calls
    `WebviewController.loadUrl(next)` with the provider URL (guarded against
    about:blank and last URL). The dialog also still uses the mobile Chrome UA
    from 0.1.30.
  - Patch: `engine/patches/zen-ohos-arkpopup-nav-0.1.31.patch` (34 lines).
- **What URL is loaded:** not a hard-coded `myaccount.google.com`; it is the
  provider authorization URL SoundCloud builds asynchronously (for Google it
  is the accounts.google.com OAuth endpoint with SoundCloud's client_id,
  redirect_uri and PKCE/state). ArkWeb now loads that URL with a mobile Chrome
  UA so Google should show its mobile account chooser/sign-in UI.
- **Verification:** clean build `BUILD SUCCESSFUL in 39 s 980 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  metadata 0.1.31 / 131, size 5,081,798 bytes, SHA-256
  `c8d27ded14b6d786d7dc0c0be388da8f337b803fcb7a0b8126031ea5d3138ee9`; contains
  `__arkpopupnav__`, `navigateArkPopup`, `onPopupUrlChanged`. HSP 295,639,435
  bytes, SHA-256
  `f820718a285572a1fedbda489f8cae50601284fee49498a5cb81bdd0552cb70a`;
  rawfile omni.ja 65,460,193 bytes, SHA-256
  `5996289de1cb2f79a2dba1064ed01b101eab4146ebec3f2ab85b2621eadec101`, contains
  `__arkpopupnav__`, `sendNavigation`, `location.assign`.
- **Still device-unverified:** ArkWeb must actually load the provider URL and
  show Google's mobile account page (the loadUrl watcher is new); Google may
  reject an embedded ArkWeb user agent; OAuth callback
  `window.opener.postMessage` source/origin and cookie/session completion are
  still unverified. If it is still not showing the provider, hilog tag
  `ZenLogin` reports login page URL length, `login navigation url length`,
  hosts, and load errors.

### Google sign-in still white while Facebook/Apple work (0.1.32)

- **User report:** on 0.1.31 Facebook and Apple account signing works; Google
  still shows a white blank Sign in dialog. The user asks whether an engine-like
  ("Gecko/Blink programming") solution is needed, and asks for faster loading.
- **Investigation:** the 0.1.31 location.assign relay is proven by Facebook and
  Apple working. The Google target URL was fetched live from SoundCloud's auth
  bundle (`accounts.google.com/o/oauth2/v2/auth?...response_type=id_token...
  display=popup...`) and returns a normal 200 `Sign in - Google Accounts` mobile
  page with our Chrome-132 Android UA. In Chrome (including a fresh incognito
  profile with mobile UA plus the fake opener/window.open shim) the same URL
  renders the Google account chooser/sign-in form; so the URL and redirect,
  PKCE/state generation, and relay are sound. The difference is the ArkWeb
  runtime's identity/client hints, not a missing Gecko-style engine.
- **Likely ArkWeb cause fixed:** the dialog set only the `Web` attribute
  `.userAgent(LOGIN_MOBILE_CHROME_UA)`. ArkWeb's SDK states that
  `setUserAgentMetadata(userAgent, metaData)` populates User-Agent Client Hints
  and that the UA must be set with `setCustomUserAgent`,
  `setAppCustomUserAgent`, or `setUserAgentForHosts`. The HTTP UA said Android
  Chrome while the default Sec-CH-UA/platform/mobile/model metadata still
  described ArkWeb. 0.1.32 now calls
  `webview.WebviewController.setUserAgentClientHintsEnabled(true)` at startup
  and, for the login controller, `setCustomUserAgent` +
  `setUserAgentMetadata` with matching Android Chrome 132 mobile metadata:
  Google Chrome 132 / Chromium 132 / Not_A Brand 24 brand list, Pixel 8,
  Android 14.0.0, mobile=true, arm/64, full version 132.0.0.0, wow64=false.
  The UA string also moves from Chrome 131 to 132 to match HarmonyOS 6's
  ArkWeb M132. `onControllerAttached` re-applies the identity before load.
- **Additional Google compatibility:** the injected fake `window.opener` /
  `window.open` / `window.close` shim now returns early for `google.com`,
  `*.google.com`, `youtube.com`, `*.youtube.com`. Google's sign-in page gets a
  normal Web document without our custom opener properties; the SoundCloud
  callback pages are not Google hosts and still receive the opener bridge.
- **Faster load:** on the initial `about:blank` popup from SoundCloud's
  `initiateProviderAuthFlow`, BrowserPage now sets the popup id pending and
  waits for `__arkpopupnav__` provider URL instead of creating/loading a blank
  dialog. It opens the window only once the real URL exists (2.5s fallback),
  so the first visible content is the provider page and there is no
  about:blank Web load or second navigation. `openArkPopup`/`navigateArkPopup`
  handle pending ids. JS `sendNavigation` now ignores navigation if
  `ohosArkPopups` no longer contains the id (dialog closed), fixing a race
  where a late location.assign could reopen a dialog after the user exited.
  Patch: `engine/patches/zen-ohos-arkpopup-close-0.1.32.patch`.
- **Verification:** clean build `BUILD SUCCESSFUL in 34 s 150 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  0.1.32 / 132; `setUserAgentMetadata`, `UserAgentClientHintsEnabled`,
  `isGoogleHost`, `arkLoginPendingTimer` present. HAP 5,089,020 bytes, SHA-256
  `fa5a7f3d6f34a39e2ec5d8428a25f3964747b6f662ee797c94ac1e3a8899282a`. HSP
  295,639,513 bytes, SHA-256
  `aab39977723d4010d8151fe0e78833042de641a4244c56f5a34cd7012c23b973`; omni.ja
  65,460,271 bytes, SHA-256
  `98377c0238734f9ac4d588082880a5122666b73dec10d70a2cc8be8933dc85c7`.
- **Still device-unverified:** whether matching client hints makes ArkWeb render
  Google's account page (ArkWeb may still reject Google's embedded-browser
  policy); whether skipping the shim is enough. If Google still refuses after
  this, no new engine is the right answer: the standard supported fallback is
  system-browser OAuth with an app-owned callback (loopback/deep link) or a
  native Google sign-in SDK; SoundCloud's fixed `secure.soundcloud.com`
  redirect makes the system-browser handoff non-trivial. Check `ZenLogin` hilog
  (`page begin host`, `page end host`, load error) to see whether ArkWeb reached
  Google's document and what HTTP/JS error occurred.

### Google sign-in completes but SoundCloud callback did not hook (0.1.33)

- **User report:** "Signed in with Google, the sign in dialogue doesn't hook to
  webview page of a specific page login target e.g. Soundcloud and other
  websites and when you use the sign in dialogue to sign in again, the page is
  blank and goes off quickly." This is post-authentication handoff, not page
  loading: 0.1.32's client-hint fix got Google to show and sign in.
- **Exact SoundCloud callback code (fetched the live
  `https://secure.soundcloud.com/web-auth-callback-google` page):**
  `handleOAuthProviderReturn` requires `window.opener`,
  compares `window.opener.location?.origin` with
  `getAuthUiHost()` (`https://secure.soundcloud.com`), then requires
  `window.opener.webOAuthCallback`, and calls
  `window.opener.webOAuthCallback({provider, idToken, state})`. Regardless, the
  page then calls `window.close()`. The auth UI registered its receiver as
  `window.webOAuthCallback = handleProviderOAuthCallback` (not a message
  listener).
- **Why it failed:** our fake `window.opener` (OPENER_SHIM) only had `closed`,
  `postMessage`, `close`, `focus`, `blur`. `opener.location` was undefined, so
  the origin check failed (`Window opener is not of the expected origin`) and
  the receiver was missing (`Expected callback not set on the opener`). Then
  the callback page still called `window.close()`, destroying our dialog without
  signing in. Returning to Sign in re-ran the same callback with no hook, so the
  page looked blank and vanished — exactly the reported behavior. It also
  explains why calls that used `opener.postMessage` were not the path SoundCloud
  consumes.
- **Fix in 0.1.33:**
  - OPENER_SHIM's fake opener adds
    `location: { origin: String(window.location.origin || "") }` and
    `webOAuthCallback(payload) → bridge.webOAuthCallback(JSON.stringify(payload))`.
  - ZenPopupBridge gets an `onOAuthCallback` callback and a `webOAuthCallback`
    method registered in `methodList`.
  - Gecko `deliverArkPopupMessage` now checks the stored opener iframe window:
    if `entry.win.webOAuthCallback` is a function (SoundCloud's
    `handleProviderOAuthCallback`), it does `Cu.cloneInto(data, entry.win)` and
    calls `entry.win.webOAuthCallback(payload)` directly. Only if no such
    function exists does it dispatch a MessageEvent; that event now carries
    `origin` from the callback page and `source: entry.stub` (the popup
    WindowProxy stub), with `postMessage` fallback. This covers SoundCloud's
    custom hook and common `opener.postMessage` sites that check source/origin.
  - Patch: `engine/patches/zen-ohos-oauth-callback-0.1.33.patch` (36 lines).
- **Expected new behavior:** provider callback calls the iframe's registered
  OAuth callback with the id_token/state. SoundCloud's async `OAuthSignIn`
  continues in the Gecko iframe after window.close() destroys the ArkWeb
  dialog; the main SoundCloud tab should become signed in. A second login with
  an existing Google session can legitimately show the account page briefly
  and close immediately on success.
- **Verification:** clean build `BUILD SUCCESSFUL in 21 s 754 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. HAP
  0.1.33 / 133; contains `webOAuthCallback` (4 hits), `onOAuthCallback`.
  HAP 5,090,431 bytes, SHA-256
  `567ed62e772f88b1d5d9217428613defffc6db448df7a747226a2a26a15e55a9`. HSP
  295,640,613 bytes, SHA-256
  `ae69668cf232f9ab5e6e397fb6e2982b8cdd37be5d109130478f5298489045cc`; omni.ja
  65,461,371 bytes, SHA-256
  `3939d2934513ebfb068b4b253671b58eac6a22872e40656cf172e692c9761e22`.
- **Still device-unverified:** whether calling the cross-origin iframe's
  `webOAuthCallback` from Gecko chrome succeeds and completes the SoundCloud
  login (this is the exact missing hook); whether `window.opener.location.origin`
  passes on the real callback; whether other review sites use a nonstandard
  callback; and whether post-callback async sign-in completes after the dialog
  is closed. For other websites, standard `opener.postMessage` now receives
  `source` as the stub and the real origin; sites with a different custom
  opener API would need their own handler.

### Settings: clear history, cache and cookies (0.1.34)

- **User request:** add clean history, clean cache, and clear cookies
  functionality to Settings.
- **UI:** SettingsView adds a **Browsing data** section under Privacy with
  Clear rows for **History** ("Remove all recorded browsing history"), **Cache**
  ("Remove cached pages, images and files") and **Cookies** ("Sign out of sites
  and remove their cookies"). It receives new `onClearHistory` /
  `onClearCache` / `onClearCookies` callbacks and a `dataActionStatus` prop;
  BrowserPage supplies the callbacks and shows a "Clearing..." then result line.
- **History action:** BrowserPage `clearBrowsingData('history')` clears the
  ArkTS `BrowserDatabase.clearHistory(PROFILE_ID)` table, resets
  `lastHistoryUrl`, calls the Gecko chrome bridge
  `clearData {"history":true}`, and refreshes bookmarks/history/download lists
  so history suggestions and the History view update. The existing HistoryView
  Clear button now delegates to the same function and therefore also clears
  Gecko history (previously it only cleared BrowserDatabase).
- **Cache action:** calls Gecko `clearData {"cache":true}` and ArkWeb's static
  `WebviewController.removeAllCache(true)`; logs a warning if the ArkWeb call
  fails (for example when no Web component has been loaded).
- **Cookies action:** calls Gecko `clearData {"cookies":true}` and
  `webview.WebCookieManager.clearAllCookiesSync()`, sets "Cookies cleared.",
  and reloads the active Gecko page after 500 ms so the logged-out state is
  visible.
- **Gecko bridge:** geckoview.js `OHOSChromeBridge.call` now handles
  `method === 'clearData'`: it imports
  `resource://gre/modules/Sanitizer.sys.mjs`, builds items from the requested
  `arg.history/cache/cookies` flags, calls
  `Sanitizer.sanitize(items, { ignoreTimespan: true })` (asynchronous; result
  is only logged via dump), and immediately returns `{"ok":true}`. BrowserPage
  logs the bridge reply if it is not ok. Patch:
  `engine/patches/zen-ohos-clear-data-0.1.34.patch`.
- **Verification:** clean build `BUILD SUCCESSFUL in 37 s 250 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0` (five
  new performance warnings for direct state assignments in
  clearBrowsingData; no errors). HAP 0.1.34 / 134; contains
  `clearBrowsingData`, `onClearCache`, `onClearCookies`, `removeAllCache`,
  `clearAllCookiesSync`, `clearData`. HAP 5,106,347 bytes, SHA-256
  `d369f40b3a1f0ee7de9c33f5b478bfe7dce3c27f0a7d11509e884edd659ad1ad`. HSP
  295,641,529 bytes, SHA-256
  `dde5d710765ae802d60bfb3e0097d38637e361b364a525e837296607c8bc30f5`; omni.ja
  65,462,287 bytes, SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.
- **Not device-verified:** whether `Sanitizer.sanitize({history/cache/cookies})`
  is available and effective in this GeckoView chrome context; whether
  clearing cookies while private windows/tabs exist behaves as expected;
  whether ArkWeb `removeAllCache(true)` succeeds before a login Web component
  exists; whether the 500 ms reload races the asynchronous Gecko cookie clear.
  Clear history intentionally does not clear bookmarks, downloads, or the
  current tab back/forward stacks (`tabHistory`). The new Settings controls
  were only build/lint checked.

### Bing search still showing Chinese menus (0.1.35)

- **User report:** the Bing results page opened with Chinese menus (`国内版 / 国际版`,
  Chinese navigation) and asked to switch Bing search to English (UK).
- **Cause in source:** `TabViewModel.searchUrlFor` returned
  `https://cn.bing.com/search?q=…` for Bing (and for the default/unknown
  fallback), so the China Bing frontend and its Chinese chrome were always used.
  In addition, `zen-newtab.html` submitted its search form to
  `https://www.bing.com/search` with only `q`, no market/language fields, so the
  locale/GeoIP could still choose a Chinese interface.
- **Fix:** the Bing URL is now
  `https://www.bing.com/search?q=${encoded}&mkt=en-GB&setlang=en-GB&cc=gb`.
  `mkt` selects the UK market, `setlang` selects English (UK) UI, and `cc=gb`
  reinforces the country. `zen-newtab.html` adds hidden fields
  `mkt=en-GB`, `setlang=en-GB`, `cc=gb` to the same `www.bing.com/search` form.
  Saved default `Bing` values still match the Bing branch, so no settings
  migration is needed. Custom user-entered search URL templates are untouched.
- **Verification:** opened
  `https://www.bing.com/search?q=netflix&mkt=en-GB&setlang=en-GB&cc=gb` in the
  local Chrome: the document language is `en`, the title is `netflix - Search`,
  the header is English (no 国内版/国际版 menu), and the top result is the UK
  Netflix page (`www.netflix.com › gb`). Clean build
  `BUILD SUCCESSFUL in 25 s 251 ms`; 71/71 tasks. CodeLinter exit 0,
  `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0` (unchanged warnings).
  HAP 0.1.35 / 135; compiled ArkTS has no `cn.bing.com`, contains `www.bing.com`
  and `mkt=en-GB`; HAP `zen-newtab.html` contains the three hidden fields.
  HAP 5,106,574 bytes, SHA-256
  `38ee65a7d79f381cdfb781013ab211e1fab406ab17560f3fd65a449e0e394a21`. HSP
  295,641,529 bytes, SHA-256
  `c47c4edf598d44ea84b3ce1d24be08708a2922469bf8161d8306a1b9504ebd74`; omni.ja
  unchanged at 65,462,287 bytes, SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.
- **Not device-verified:** that Bing confirms the UK market on the HarmonyOS
  device despite existing Bing cookies/GeoIP; the query parameters are the
  standard Bing UI-language/market controls and worked in Chrome. Bing may
  still show its own popularity/consent prompts or use local results depending
  on IP. Custom `Bing` URL templates are intentionally not rewritten.

### macOS-Zen desktop sidebar/toolbar layout (0.1.36)

- **User request:** match the macOS Zen Browser layout (full-height sidebar with
  navigation + address bar at its top, tabs below, new tab at the end), using
  HarmonyOS design language and its SymbolGlyph icons. The previous ArkUI
  layout put a separate wide toolbar over the page plus two utility bars below
  it and a large New tab button/label above tabs, which did not match desktop
  Zen on Windows/macOS.
- **Sidebar owns the toolbar:** `ZenSidebar` now imports and renders
  `ZenToolbar` inside its top section. The toolbar is rewritten from one wide
  row to two compact rows: (1) Back, Forward, Reload/Stop, Bookmark, Compact,
  Private icon buttons with a trailing flexible gap; (2) a full-sidebar-width
  rounded address field with search/private glyph and TextInput. The old
  `Go` button is removed (Enter on the address field still calls `submit()`).
  BrowserPage's `ZenToolbar` import and its separate top toolbar block are
  gone. Sidebar width is now 280 (was 252); the main-column left gutter uses
  `ZEN_SIDEBAR_WIDTH + 8`, so the web content begins directly beneath the
  native title bar with no horizontal toolbar/footer in its column.
- **Header:** the large two-line workspace brand block is reduced to one 46-high
  row (ring mark, current workspace name, chevron); clicking it still opens the
  full workspace switcher. Private workspaces tint the name pink.
- **Tabs:** removed the "Tabs" label/count and the large top New tab button.
  Tabs are listed directly. The active tab is an ivory `#F2ECDF` pill with dark
  title/glyph (matching the macOS reference's selected-tab treatment) and an
  xmark close action; inactive rows use subtle glass hover. The `+ New Tab` row
  is placed at the end of the tab scroll list (after all tabs), like the macOS
  reference. The workspace switcher and its existing actions are unchanged.
- **Footer dock:** now icon-only using HarmonyOS SymbolGlyphs with
  accessibility labels: bookmark, clock/history, download, gearshape/settings
  (active panel highlighted), magnifyingglass/find, keyboard/webpage input,
  and a compact zoom row (minus / percentage / plus). This replaces the old
  text-labelled panel dock, the text-labelled Compact/Private buttons, and the
  persistent main-area Find/Input/zoom + Compact/Private rows. Those functions
  still work through the new sidebar icon controls and their BrowserPage state
  callbacks (`onToggleFind`, `onOpenInput`, `onZoomOut`, `onZoomIn`).
- **HarmonyOS design boundary:** the UI keeps the dark translucent glass,
  ivory accent and SymbolGlyph iconography. Native HarmonyOS window buttons
  remain the real top-right controls; the macOS traffic-light dots are not
  imitated. The macOS screenshot's pinned-tab cards and folders are not Zen
  features in this port and were not fabricated. Compact mode still hides the
  sidebar and edge-hover opens the same redesigned sidebar as an overlay.
- **Verification:** clean build `BUILD SUCCESSFUL in 35 s 945 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`.
  HAP 0.1.36 / 136; compiled ArkTS contains the new callback names and no
  `ZenToolbar(` call in BrowserPage; ZenSidebar embeds ZenToolbar, width 280,
  and the New Tab row follows the ForEach. HAP 5,107,478 bytes, SHA-256
  `50041340c37695b3bdf400e4b834efd891d76fb3ab80166cb7bdc8bb8624f704`. HSP
  295,641,529 bytes, SHA-256
  `04e79e48810a673739c8e693fa764151a9d8538026542da91550c8c540fb3edb`; omni.ja
  unchanged at 65,462,287 bytes, SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.
- **Not device-verified:** no usable hdc/Computer Use was available, so this
  is compile/content-verified only. The exact 1:1 pixel spacing, sidebar
  typography and row heights, interaction with native title controls, wrapping
  of the icon dock/zoom row at narrow window widths, the full-height sidebar
  overlay in compact mode, and how the address-field focus/keyboard behaves
  after moving the TextInput into the sidebar all need a real screenshot check.
  The layout does not implement the reference's pinned tabs/folders/traffic
  lights by design; if those are required, that is a separate feature port.

## Multi-touch input routing, scrolling, and pinch-to-zoom

### Multi-pointer activation on any TouchEvent (0.1.39)

- **Issue:** 0.1.37 only left the single-pointer native path until a TouchEvent
  arrived with `event.type === TouchType.Down` **and** `event.touches.length >= 2`.
  If ArkUI reports the second finger's arrival as a `Move` event (or if the
  Down event is coalesced), that condition never becomes true and the whole
  multi-pointer path is skipped. This is a plausible reason touchscreen
  gesture pages still saw only one pointer.
- **Fix:** `handleScreenTouchForward` now checks the pointer count first on
  every non-cancel event. As soon as `event.touches.length >= 2` and the
  forwarder is inactive, it calls `captureScreenTouches`, sets
  `multiForwardActive`, and sends the initial batch (action 0). While active,
  Down sends action 0, Move sends action 2, Up calls the existing partial-lift
  finish logic, and Cancel sends action 3. The old `Down`-only gate was removed.
  All per-pointer types/pressed values, dedupe-via-untracked-id behavior and
  partial-lift restart from 0.1.37 are unchanged.
- **Verification:** clean build `BUILD SUCCESSFUL in 28 s 800 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`.
  HAP 0.1.39 / 139; compiled ArkTS contains the `any event with 2+ touches`
  guard in `handleScreenTouchForward`. HAP 5,124,185 bytes, SHA-256
  `82df5ed116488741be1c404590bfef9fba8de2a025d2363712da76b4b7579a52`. HSP
  295,641,529 bytes, SHA-256
  `f47c0317a78bea1788738b967c3ef6a25ec30f82acef036aa8b89e882006bbfc`; omni.ja
  unchanged at 65,462,287 bytes, SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.
- **Not device-verified:** whether the second-finger event really arrived as a
  Move (the reason for this change), whether the overlay receives all touches
  at all, possible native C multi-touch overlap, and whether APZ accepts the
  resulting batches. No hdc/Computer Use session was available.

### Pinch zoom gesture Pointer Events prefs (0.1.38)

- **User request:** implement MDN's **Pinch zoom gestures** example (two pointer
  tracks with `touch-action:none`; the target turns pink when the span grows and
  lightblue when it shrinks) on top of the 0.1.37 multi-pointer touch input.
- **What the page needs:** independent `pointerdown` events for two touch
  pointers, `pointermove` updates on the target, pointer ids that stay stable
  per finger, and implicit touch pointer capture. 0.1.37 supplies the raw
  multi-pointer stream through the overlay -> `GeckoEngine.dispatchMultiTouch`
  -> Gecko APZ path; `touch-action:none` is honored by Gecko (the
  `browser.ui.zoom.force-user-scalable` pref explicitly does not override
  `touch-action:none`, so this demo's JS receives the gesture instead of browser
  page zoom).
- **Explicit pointer prefs (new in 0.1.38):** `EntryAbility` writes
  `user_pref("dom.w3c_pointer_events.enabled", true)` and
  `user_pref("dom.w3c_pointer_events.implicit_capture", true)` into startup
  `user.js`, and calls the corresponding `GeckoViewBoot.setBoolPref` after
  XPCOM is ready. This removes dependence on the build-time
  `@IS_NOT_ANDROID@` default and makes the touch pointer-capture behavior
  explicit for OHOS.
- **No new input code:** the actual per-pointer batch construction, duplicate
  start guard and partial-lift workaround remain exactly as described in the
  0.1.37 section below. No Gecko C++/libxul/omni change is included.
- **Verification:** clean build `BUILD SUCCESSFUL in 29 s 648 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`.
  HAP 0.1.38 / 138; compiled ArkTS contains both pointer-event pref names twice
  and the 0.1.37 multi-pointer handler. HAP 5,124,055 bytes, SHA-256
  `31c04207df3358ccd211116d93f32d265390376d27ea23d7ccabd34bc1eeae31`. HSP
  295,641,529 bytes, SHA-256
  `5d29cd3eb79d13bd67214607af48eb2373c4b09eb756de01220550e91041b271`; omni.ja
  unchanged at 65,462,287 bytes, SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.
- **Not device-verified:** the MDN example itself was not run on the HarmonyOS
  device (no hdc shell/Computer Use). It depends on the 0.1.37 caveats:
  whether the overlay sees every touch point with the assumed ids/types,
  possible native C multi-touch overlap, and the re-`pointerdown` of remaining
  fingers after a partial lift. The pinch example sets `touch-action:none`, so
  pointer events must be delivered to content rather than handled as browser
  zoom; this is the main runtime check.

### Touchscreen multi-pointer forwarding (0.1.37)

- **User report:** multi-touch is missing on a touchscreen; the request links
  MDN Pointer Events "Multi-touch interaction" (independent `pointerdown` /
  `pointermove` / `pointerup` for each finger). The old path only forwarded
  single-pointer touch via the XComponent C callback and the overlay only used
  two fingers to synthesize an APZ pinch.
- **New path:** `GeckoSurface` now forwards the complete ArkUI `TouchEvent`
  pointer set once two or more contacts are down. New methods
  `handleScreenTouchForward`, `captureScreenTouches`,
  `sendScreenTouchMoveLike`, `finishScreenTouchForward` and
  `resetScreenTouchForward` keep per-pointer ids/coordinates and call the
  existing `GeckoEngine.dispatchMultiTouch` NAPI bridge (action ids 0/1/2/3,
  OHOS per-pointer type values, pressed flags, surface-pixel coordinates).
  Single-finger gestures deliberately remain on the XComponent C path.
- **Avoiding duplicate starts:** DOWN/MOVE pointer sets are sent with
  per-pointer type `MOVE` (2) and pressed=1. The native bridge derives TouchStart
  only from ids it has not tracked yet. Thus, if the native path already adopted
  the gesture, the overlay batch becomes a harmless move; if not, the untracked
  ids are adopted and get TouchStart. After the first two fingers, new contacts
  are adopted the same way and existing pointers are kept in the batch.
- **Partial lift workaround:** the bundled `OHOS_ForwardMultiBatch` emits one
  TouchEnd containing every tracked pointer when any finger lifts, which would
  end the remaining pointer too. After that end batch, the new handler sends a
  fresh batch for remaining pointers with per-pointer type DOWN so Gecko emits
  TouchStart for them again. Pages therefore receive pointerup for all pointers
  and a new pointerdown for the finger still on the glass. This preserves
  movement after a lift but is not a perfect DOM event sequence.
- **Synthetic screen pinch replaced:** the overlay `.onTouch` now calls
  `handleScreenTouchForward`, not the old `handleScreenTouch` synthetic-pinch
  recognizer. Real multi-pointer batches now drive Gecko/APZ pinch and DOM
  pointer events. Touchpad pinch/scroll via `AxisEvent` and the synthetic
  touchpad `pinchTouchOwner` path remain. The old screen-pinch methods and
  fields are retained but unused.
- **Touch-events pref:** `EntryAbility` writes
  `user_pref("dom.w3c_touch_events.enabled", 1)` in the startup `user.js` and
  calls `setIntPref('dom.w3c_touch_events.enabled', 1)` after XPCOM is ready.
  OHOS `nsLookAndFeel::NativeGetInt` returns NS_ERROR_FAILURE for all IDs and
  Gecko's autodetect (value 2) checks LookAndFeel touch-device support; the
  explicit 1 enables the W3C touch APIs on this real touch device (and is
  needed for touch-TouchEvents sites; pointer events still come through the
  multi-touch bridge).
- **Verification:** clean build `BUILD SUCCESSFUL in 36 s 574 ms`; 71/71 tasks.
  CodeLinter exit 0, `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`.
  HAP 0.1.37 / 137; compiled ArkTS contains the new handler names and
  `dom.w3c_touch_events.enabled`; old screen-pinch call is no longer wired.
  HAP 5,123,553 bytes, SHA-256
  `c6f950f761f7aea2b58195465ff263d0ea936c67844da5609c005ae912dd062c`. HSP
  295,641,529 bytes, SHA-256
  `b0651d1fd0dbd9aaa0104647c9d050ed06590f7a442db710106fadec4d9c429f`; omni.ja
  unchanged at 65,462,287 bytes, SHA-256
  `cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.
- **Not device-verified:** whether ArkUI `event.touches`/`changedTouches`
  provide every pointer with the ids/types assumed here; whether the C native
  multi-touch path also fires and duplicates the overlay batches (the type=MOVE
  trick is intended to make that non-fatal, but APZ's touch counter has not
  been observed); whether the partial-lift restart sequence is accepted by
  sites; whether the old XComponent single-touch path still correctly hands the
  first pointer to the multi-touch bridge when the second finger arrives; and
  whether real touchscreen pinch now works without the old synthetic pinch.
  With no hdc/Computer Use access this is compile/content verification only.

### Axis delivery fix (0.1.4)

- **Why the handler moved:** Huawei's XComponent FAQ states that when the
  `XComponent(value: {id, type, libraryname, controller})` form is configured with
  `libraryname`, click, touch, key, and mouse general events go only to the C-API side.
  The 0.1.3 axis handler was attached directly to that XComponent; 0.1.4 removes that
  binding and mounts the same gesture logic on a normal ArkUI node instead.
- **Transparent axis overlay:** `GeckoSurface.build` now inserts an empty `Stack` with
  id `gecko-axis-overlay` directly above the XComponent. It fills the surface, has a
  fully transparent background, `.hitTestBehavior(HitTestMode.Transparent)`, and
  `.onAxisEvent(event => this.handleAxisEvent(event))`. It sits below the hidden IME
  `TextInput`. Because it is an ordinary ArkUI component, its JS axis callback is not
  subject to the `libraryname` restriction.
- **Pointer pass-through:** `HitTestMode.Transparent` lets the overlay itself respond
  without blocking the sibling XComponent's hit test, so the XComponent's C-level touch
  and mouse callbacks can continue to receive pointer input. In the 0.1.4 state the
  overlay has no `onTouch`, `onMouse`, `onClick`, or gesture handlers; 0.1.6 adds the
  touchscreen-pinch `onTouch` handler described below.
- **Touchscreen multi-touch stays native (0.1.4 state):** the XComponent's C-API touch callback remains
  the entry point for real touch, including multiple simultaneous touch points. The
  bundled engine's `libgeckoxcomp.so` forwards those point batches through its native
  multi-touch bridge. At 0.1.4 no JS multi-touch handler was placed above it, and no Gecko
  source/engine file was changed. Starting with 0.1.6 the overlay also observes raw
  two-finger touch for synthetic APZ pinch; the C multi-touch path remains in place.
- **Scope:** this change adds input routing, not new browser-chrome gesture mappings.
  The multi-touch surface is the webview content: touchscreen pinch/pan and DOM touch
  events via Gecko's native touch path, plus touchpad two-finger scroll/pinch via the
  axis overlay.

### Native pinch zoom (0.1.5)

- **Touchpad pinch no longer uses full-page zoom:** `GeckoSurface.handlePinchAxis`
  previously forwarded `axisPinch` deltas to `BrowserPage.zoomByFactor`, which called
  `GeckoViewBoot.setFullZoom` and reflowed the page. That callback and method are
  removed from the pinch path. The bottom-strip −/+ controls continue to use
  `setFullZoom` (50–300%) as explicit full-page zoom controls.
- **Synthetic two-pointer batches:** on pinch BEGIN (or the first pinch sample),
  `GeckoSurface` sends `Start[f0]` then `Start[f0,f1]` through
  `GeckoEngine.dispatchMultiTouch`. UPDATE sends two-finger MOVE batches, END sends a
  final MOVE then UP, and CANCEL sends a global CANCEL. The two fingers are separated
  horizontally around the pointer by a span derived from the cumulative
  `AxisEvent.axisPinch` ratio, so APZ's normal pinch recognizer performs the zoom. The
  batches use ids 0 and 1, the same shape as the engine's validated synthetic pinch.
- **Geometry/lifecycle:** the span starts at min(surfaceWidth, surfaceHeight) × 0.25
  (capped at 320 px, minimum 24), is scaled by the ratio, and is limited to 0.25×–4×.
  The center follows the axis event's pointer position (converted to surface pixels)
  and is clamped so both synthetic fingers stay on the surface. Batches carry
  `AxisEvent.timestamp` (ns) and are cancelled when the component disappears. Missing
  END is closed after `TOUCHPAD_PINCH_IDLE_MS` (500 ms); a non-pinch scroll event while
  a synthetic pinch is active closes it before scrolling.
- **New native bridge export:** `gecko/src/main/cpp/src/gecko_module.cpp` exports
  NAPI `dispatchMultiTouchEvent(action, ids, xs, ys, types, pressed, timestampMs)`.
  It validates the arrays and lazily resolves
  `GeckoBridge_DispatchMultiTouchEvent` from the already-loaded `libxul.so` with
  `dlopen`/`dlsym`, then forwards the batch on Gecko's main thread. `GeckoEngine`
  imports it and exposes a typed `dispatchMultiTouch` wrapper; the declaration was
  added to `libgecko_napi/index.d.ts`. `libgecko_napi.so` is rebuilt into the HSP
  (103,024 bytes). No Gecko source or prebuilt Gecko engine library was changed.
- **Zoom permission prefs:** `EntryAbility` writes
  `user_pref("apz.allow_zooming", true)` and
  `user_pref("browser.ui.zoom.force-user-scalable", true)` to the profile's
  `user.js` before engine start, and sets the same prefs through
  `GeckoViewBoot.setBoolPref` once XPCOM is ready. The second pref is Gecko's
  documented switch for allowing pinch zoom on pages that use `user-scalable=no` or
  `touch-action` to suppress it. These prefs apply to both real touchscreen pinch
  (native C batch path) and the synthetic touchpad pinch path.
- **Touchscreen path:** the XComponent's C-level multi-touch batch forwarding remains
  the primary real-touch path; the synthetic bridge is **not** used for touchscreen
  fingers. The 0.1.5 prefs allow that native path to zoom pages that previously
  refused pinch zoom.

### Touchscreen pinch via overlay (0.1.6)

- **Why:** the user reported after 0.1.5 that touchscreen pinch still did not zoom.
  The prefs alone did not produce a working pinch, so 0.1.6 adds an overlay-driven
  path that does not depend on the XComponent C multi-touch batch.
- **Overlay touch handler:** the same transparent overlay above the XComponent (which
  receives wheel/touchpad axis events) now has
  `.onTouch(event => this.handleScreenTouch(event))`.
- **Recognition:** only exactly two active touches are considered. On a two-finger
  Down the initial span and midpoint are recorded. A two-finger pan that keeps the
  span within 2% does not start synthetic pinch. Once the span changes by more than
  `TOUCH_PINCH_START_THRESHOLD` (0.02), the initial span/centre and the current
  span/centre start the synthetic two-pointer batches and immediately move to the
  current ratio. If a C-native pinch also happens, the two could both zoom; this
  duplicate risk is unverified.
- **Updates and cleanup:** touch coordinates are converted from vp to surface pixels.
  Each Move updates the synthetic span and centre (clamped to the surface); Up,
  Cancel, a third finger, or fewer than two touches ends/cancels the synthetic pinch.
  The 500 ms idle timer ends a missing END. A single owner flag (`pinchTouchOwner`)
  prevents touchscreen and touchpad synthetic pinch sessions from colliding.
- **Touchpad unchanged:** `AxisEvent.axisPinch` continues to drive the same synthetic
  bridge; the axis overlay remains in place. The original XComponent C-level
  multi-touch forwarding and the 0.1.5 zoom-permission prefs are retained.

Source-level implementation:

- **Touchpad scrolling:** `GeckoSurface.handleAxisEvent` detects `SourceTool.TOUCHPAD`
  two-finger swipe events. `axisHorizontal`/`axisVertical` are vp displacement
  (`AxisEvent` API); they are converted to the line units expected by Gecko's wheel
  bridge. The conversion uses the bundled GeckoView wheel preferences
  (`mousewheel.default.delta_multiplier_x` 1.0 and `delta_multiplier_y` 0.7) with the
  default content font metrics (~8vp average character width, ~19px line height), giving
  about 8vp per horizontal wheel line and 13.4vp per vertical wheel line.
- Incoming touchpad deltas and the cursor position are accumulated and flushed as one
  Gecko wheel event every 16 ms. This limits a 60-120Hz touchpad stream to roughly one
  engine input per frame. The bundled Gecko enables `general.smoothScroll` and dispatches
  wheel input through its APZ path when `mAPZC` is available; the app relies on that
  engine-side smooth-scroll animation rather than adding a second animation layer.
- Mouse-wheel input keeps the existing direct forwarding path (no unit conversion or
  coalescing), so its behavior is unchanged.
- **Pinch gestures:** `GeckoSurface` reads `AxisEvent.axisPinch` (cumulative ratio of
  the current two-finger distance to the initial contact distance, API 21+) and feeds
  the synthetic two-pointer APZ sequence described above. `AxisAction.BEGIN` / `END` /
  `CANCEL` are handled; the 500 ms idle timer ends a missing END. A pinch CANCEL sends
  a CANCEL batch instead of the final delta. APZ performs the zoom animation.
- Pinch and scroll are recognized only while the pointer is over the transparent axis
  overlay, which covers the Gecko webview but not the sidebar/toolbar. The touchpad
  sentinel and axis actions are available on the project's API 26 target. No new
  permission is required.
- Official API references used:
  - <https://developer.huawei.com/consumer/en/doc/harmonyOS-references/ts-universal-events-axis>
  - <https://developer.huawei.com/consumer/en/doc/harmonyOS-GUIDES/arkts-interaction-development-guide-touchpad>
  - <https://developer.huawei.com/consumer/cn/doc/harmonyOS-faqs/faqs-arkui-909>
  - <https://developer.huawei.com/consumer/en/doc/doccenter-references/api/ts-universal-attributes-hit-test-behavior?docScope=all>

Compiled-artifact checks:

- The HAP `ets/modules.abc` contains the overlay marker `gecko-axis-overlay`, the new
  `dispatchMultiTouch` bridge call, and the preference strings `apz.allow_zooming` and
  `browser.ui.zoom.force-user-scalable`. It also retains the touchpad/pinch compiled
  names, including `TOUCHPAD_VP_PER_LINE_X`, `TOUCHPAD_VP_PER_LINE_Y`,
  `TOUCHPAD_PINCH_IDLE_MS`, `SourceTool`, and `axisPinch`. The old `onPinchZoom` and
  `zoomByFactor` symbols are gone.
- The 0.1.6 HAP additionally contains the overlay touchscreen-pinch names
  `handleScreenTouch`, `beginScreenPinch`, `updateScreenPinch`, and
  `touchPinchCandidate`.
- The HSP `libs/arm64-v8a/libgecko_napi.so` contains the new
  `dispatchMultiTouchEvent` export name and the
  `GeckoBridge_DispatchMultiTouchEvent` symbol dependency. The exported name can be
  reached only after the NAPI property is resolved at runtime.

Not device-verified:

- Actual scroll speed/feel on the target hardware. The vp-to-wheel-line constants are
  calibrated from the bundled Gecko prefs and default font metrics; they may need tuning
  once real touchpad values are observed.
- Whether Gecko's APZ smooth-scroll animation and the 16 ms coalescer interact smoothly
  for both slow and fast swipes, including horizontal scrolling.
- **Touchscreen pinch is still unverified:** the user reported that 0.1.5 still did not
  zoom by pinch. 0.1.6 adds the overlay's raw touch pinch path. Whether that path sees
  two-finger touch events on the device, starts after the 2% span threshold, and drives
  APZ correctly remains the highest-priority device check.
- **Synthetic touchpad pinch is unverified:** whether `dlsym` resolves
  `GeckoBridge_DispatchMultiTouchEvent` at runtime, whether APZ accepts the synthetic
  0/1 batch sequence and zooms/anchors at the pointer, whether END/CANCEL/500 ms idle
  settlement and re-pinch are clean, and whether rapid pinch-to-scroll transitions
  leave no stuck touch state.
- **Zoom-permission prefs are unverified:** whether pinching works on a page that
  declares `user-scalable=no` or restricts `touch-action`, and whether the pref
  changes layout/viewport behavior on ordinary pages.
- **Source-level zoom behavior changed:** touchpad pinch is now APZ visual zoom at the
  pointer, not the previous 50–300% full-page reflow; the bottom zoom buttons still do
  50–300% full-page zoom. The boundary between these two zoom models needs a device
  look.
- Touchpad gestures are only recognized with the pointer over the webview; gestures over
  the sidebar/toolbar are not redirected to page scrolling/zooming.
- **Overlay delivery and pass-through are unverified:** that a real device delivers
  axis and raw touch events to the transparent Stack, that the Stack still allows every
  touch, drag, hover, right-click, and click to reach the C-level XComponent, and that no pointer
  event is double-handled after the overlay was introduced.
- **Duplicate zoom is unverified:** the overlay's synthetic touchscreen pinch and the
  retained XComponent C-API multi-touch path both feed Gecko. If the C path also starts
  zoom, both may apply; the device must confirm there is no double scaling.
- **Touchscreen multi-touch is unverified:** a multi-touch canvas/web app and two-finger
  pan through the native path were not exercised with real fingers.
- **Symbol icon rendering is unverified:** the device has not displayed the new
  `SymbolGlyph` icons. Check that every `sys.symbol.*` reference resolves, that the
  medium-weight glyphs match the intended 12–20vp scale, and that disabled, active, and
  private-mode colors remain legible.

## Downstream decoder instrumentation patch (unbuilt, 0.1.51 candidate)

`engine/patches/zen-ohos-video-decoder-instrumentation-0.1.51.patch` (211 lines,
SHA-256 964776fecc322827e6fbdeb27390d211f524ac47b6545274db0b3b93d6417ebf)
applies after the five prior decoder patches. It adds callback counters and
pending-promise timestamps plus LogStateLocked(): STATE lines include flush
generation, EOS flag, sample-queue/ring/free-input depths, dropped-frame total,
input/output callback counts, pending Decode/Drain flags and ages. OnError
now logs the actual OHOS error code with the snapshot; EOS_PUSH, EOS_OUTPUT,
EOS_RESOLVE, EOS_DRAIN, DRAIN, FLUSH_START, SHUTDOWN and periodic
INPUT/OUTPUT logs include generation/queue context. All logs use the existing
OHOS_HLOG path (enabled by OHOS_DIAG_LOG). Six patches apply sequentially with
patch -p1 --dry-run passed. **Not compiled or device-verified**; no new
HAP/version was produced. Instrumentation still requires captured hilog and
does not itself change decoder behavior.

## Downstream Decode Promise semantics patch (unbuilt, 0.1.51 candidate)

`engine/patches/zen-ohos-video-decoder-decode-promise-0.1.51.patch` (71 lines,
SHA-256 9a5b78c8dc9e5fdb457936879ef084f90d8a1825bc2e8312acd3acc10040c21b)
applies after the four prior decoder patches. It adds
ResolveDecodePromiseIfReady(bool), centralizes OnNeedInputBuffer resolution,
and calls it after FrameRingPush in DecodeFrame so real decoded output wakes a
pending DecodePromise. Per the MediaDataDecoder contract an empty resolved
list is still allowed only after the sample was actually accepted (the "needs
more input" signal); a sample that could not be pushed keeps the promise
pending. Flush/EOS resolution is unchanged. Sequential application of all five
patches to the extracted Gecko 142 decoder files passed patch -p1 --dry-run.
**Not compiled or device-verified**; no new HAP/version was produced.

## Downstream flush-generation + CSD patch (unbuilt, 0.1.51 candidate)

`engine/patches/zen-ohos-video-decoder-flush-generation-0.1.51.patch` (88 lines,
SHA-256 1460fb0b27ad5bfa39e44d8b0eba0486ccfbca54c91a91d759b736fc855b1c19)
applies after the frame-ring, Drain/EOS and frame-timing patches.
OnNewOutputBuffer captures aGeneration before the initial mFlushing check,
registers active callbacks, then re-checks generation (along with
shutdown/flushing) and drops stale output callbacks without touching the old
handle. Flush sets mNeedCodecConfig after a successful flush+start;
TryPushInput sends mInfo.mCodecSpecificConfig via
AVCODEC_BUFFER_FLAGS_CODEC_DATA before the next sample, continuing to the next
free slot. The four patches apply in sequence with patch -p1 --dry-run passed.
Not compiled or device-verified; no new HAP/version was produced.

## Downstream frame-timing patch (unbuilt, 0.1.51 candidate)

`engine/patches/zen-ohos-video-decoder-frame-timing-0.1.51.patch` (58 lines,
SHA-256 92f8adfe30939e0534e8c05f1f18517550b4ee4281940e8e87b9c8496ca2c794)
applies after the frame-ring and Drain/EOS patches. It adds mLastFramePts,
mLastFrameDurationUs and mHasLastFramePts to OHOSVideoDecoder.h. DecodeFrame
now computes duration from pts minus previous output PTS (positive and <=1s),
falls back to the last valid duration for the first frame after Init/Flush, and
uses that duration in VideoData::CreateFromImage. Flush and Shutdown clear the
PTS continuity flag. Sequential dry-run of all three patches on the extracted
Gecko 142 decoder files passed. **Not compiled or device-verified**; no new
HAP/version was built.

## Downstream Drain/EOS patch (unbuilt, 0.1.51 candidate)

`engine/patches/zen-ohos-video-decoder-drain-eos-0.1.51.patch` (90 lines,
SHA-256 96593ddd35a3b7fc5e9ea30aeee624ab5d6c4464e34336cc1383f5cfd09f6694)
applies after the frame-ring patch. It adds `mDrainPromise` (a DecodePromise
holder) to OHOSVideoDecoder.h, makes Drain() enqueue the EOS input via
TryPushInput() and return that pending promise, and resolves it only from
ResolveFrames() after OnNewOutputBuffer sees AVCODEC_BUFFER_FLAGS_EOS. Pending
drain is rejected on codec error, Flush and Shutdown. Duplicate Drain calls
share the pending promise; a no-codec Drain resolves with queued frames.
ResolveFrames can resolve both a pending decode and drain promise. Sequential
`patch -p1 --dry-run` after the frame-ring patch passed. **Not compiled or
device-verified**; no new HAP/version was built.

## Downstream frame-ring patch (unbuilt, 0.1.51 candidate)

`engine/patches/zen-ohos-video-decoder-frame-ring-0.1.51.patch` (192 lines,
SHA-256 46e2cc8a60f13e76208876dbe3a0e4d7d66dffd42d3304513e60e361e48d96f7)
applies after the main 142 OHOS patch to `OHOSVideoDecoder.h/.cpp`. It replaces
`mFrames` with a 12-entry `std::array` FIFO ring, removes the old `while
(mFrames.Length() >= 4) RemoveElementAt(0)` drop loop, and adds
`mFrameRingCount/Head/Peak`, `mFrameDropsTotal`, throttled `frame ring
overflow` logs, FRAME_DROP tags with the cumulative count, and a shutdown
drop/peak summary. All producer/consumer paths use FrameRingPush/Take/Clear
under the existing locks. `patch -p1 --dry-run` passed against files extracted
from the baseline patch. **Not compiled**: no Gecko source/build host in this
workspace; no new HAP or version was built. This is a bounded-ring mitigation,
not true backpressure and not a proven fix for the YouTube stall.

## DonatePage reload placement (0.1.55)

The user reported the refresh button on DonatePage sat at the far-right edge next
to the Windows framework title-bar controls. In the header Row, the title/URL
Column's `.layoutWeight(1)` was removed so the Row no longer pushes the reload
button to the right edge, and the reload button gained `.margin({ left: 10 })`
to sit just after the AppFactory title/URL block. No behavior, URL, or page
logic changed. Build: `BUILD SUCCESSFUL in 23 s 122 ms`, 43 tasks, 0 failed.
HAP 0.1.55/155, 303,191,978 bytes, SHA-256
`a08dfba72ab86cab5e590d3a32ac0e180e99b415703dd0abd29e2c64879bc25b`;
module deps [], deviceTypes ["2in1"]. CodeLinter rerun was blocked by a local
`nodecli` libnode resolution error after build, so only the build is verified
for this layout-only revision. Not device-verified: actual button placement
next to title and distance from title-bar controls.

## AppFactory donation icon and webview (0.1.54)

A heart action was added to the ZenSidebar footer dock (after Settings). Its warm
orange symbol opens `pages/DonatePage`, a dedicated ArkWeb `Web` page at
https://buymeacoffee.com/appfactorystudio. The page has an in-app back control
(web history first, then router back), Reload, a loading progress bar, main-frame
error state with Retry, JavaScript/DOM storage enabled, file access off, and a
desktop Chrome UA. The footer action is localized (`Donate to AppFactory` /
`支持 AppFactory`); the new page is registered in main_pages.json and its app
icon resource is `appfactory_donate.png`. The footer Row gap was reduced from 2
to 1 so the extra 32-wide button fits the 280-wide sidebar. Build:
`BUILD SUCCESSFUL in 32 s 96 ms`; 43 tasks; CodeLinter exit 0, 30 warnings.
HAP 0.1.54/154, 303,191,933 bytes, SHA-256
`71d67a786f74a9e18f5c7dd5d82a3f3384f041eb82182abca403381df0fab95c`;
module deps [], deviceTypes ["2in1"]; HAP contains DonatePage URL strings and
appfactory_donate.png. Not device-verified: heart placement, ArkWeb page load,
back/reload/error states, localization. No hdc/Computer Use.

## Single-HAP install for Qmart (0.1.53)

Qmart installed the 0.1.52 entry HAP alone and failed with code 9568305
("entry's dependent module: gecko does not exist"). The separate HSP is not
submitted by Qmart, so gecko changed from hspTasks/shared to harTasks/type har
in gecko/hvigorfile.ts and gecko/src/main/module.json5. The entry HAP now
contains libxul, the gecko native libraries and omni.ja directly; its module.json
has dependencies [] and still deviceTypes ["2in1"]. EntryAbility first tries
createModuleContext('gecko') then falls back to the entry resourceManager for
omni.ja. Build with `assembleHap` only (no assembly of an HSP). Validation:
BUILD SUCCESSFUL in 27 s 812 ms; CodeLinter exit 0, 30 warnings; HAP 0.1.53/153,
303,136,493 bytes, SHA-256
`4816b4736646c118930a0c8195f4d084189142547ac60c563fac89d282903fd7`; entries
48, includes libs/arm64-v8a/libxul.so, libgeckoview.so, libgecko_napi.so and
resources/rawfile/omni.ja, dependencies []. Not device-verified: signing and
installing this single HAP on Qmart (gecko boot from merged HAR). No hdc or
Computer Use.

## PC / 2-in-1 only manifests (0.1.52)

entry/src/main/module.json5, entry/src/ohosTest/module.json5 and
gecko/src/main/module.json5 now contain deviceTypes ["2in1"] only; the tablet
entries were removed. A project-wide scan found no phone deviceTypes. Built
HAP pack.info reports modules[0].deviceType == ["2in1"] and HSP pack.info
reports the gecko module's deviceType == ["2in1"]. Validation: BUILD
SUCCESSFUL in 25 s 680 ms; 71/71; CodeLinter exit 0, 30 warnings. HAP
0.1.52/152, 6,032,963 bytes, SHA-256
`4c5f81d034640c29b75f687d64e785b2aba91a28187fb0682d0a00ee459eaa0d`; HSP
295,641,553 bytes, SHA-256
`8de2ed8c922dd2e2526712e033b649fe1b8b737bfd9631abff14fb51d3352163`. Not
device-verified; no phone/tablet install test possible. No hdc/Computer Use.

## Crash mitigation: disable Glean/FOG (0.1.51)

The reported FaultLog was a cppcrash in libxul and showed a thread named
`glean.dispatche`. The existing OHOS profile disabled unified telemetry and
policy submission but not `datareporting.healthreport.uploadEnabled`, which
gates the Glean SDK. Both startup user.js and runtime prefs now set
`toolkit.telemetry.unified=false`, `datareporting.healthreport.uploadEnabled=false`,
`datareporting.policy.dataSubmissionEnabled=false`, and
`telemetry.fog.init_on_shutdown=false`. This prevents Glean database dispatch
in the unsupported embedder. The 0.1.50 global media.av1/media.webm disables
were removed because the follow-up recording still stalled and they were not
proven fixes. Validation: BUILD SUCCESSFUL in 27 s 812 ms; 71/71; CodeLinter
exit 0, 30 warnings. HAP 0.1.51/151, 6,032,990 bytes, SHA-256
`b6f4dda9e2b6618c76391b0f1d68099b11d68599d65838d26069dca4218a2f4d`; HSP
SHA-256 `7721d3f0efbaaa09782cfa72e07caa148d3d82cfa7b22e1b9e16bc4aadb2068e`.
HAP abc has all four telemetry prefs and no media.av1/webm pref. The full crash
header was not readable in the screenshot, so this is targeted mitigation, not
proven root-cause confirmation. Not compiled/device-tested on the actual crash.
No hdc/Computer Use.

## YouTube stability + fullscreen cursor fade (0.1.50)

- Recording review: the YouTube settings menu opened around 3.5 s; playback later failed at ~7.65 s with "Something went wrong. Refresh or try again later." OHOSDecoderModule supports only H.264/HEVC hardware decode; VP9/AV1 are software.
- Startup user.js and runtime prefs disable media.av1.enabled and media.webm.enabled, preferring YouTube's H.264/AAC MP4 path. Tradeoff: WebM/VP9/AV1 video on other sites loses those codecs. This is a workaround, not a decoder fix.
- Entering fullscreen schedules cursor and Exit-hint hide after 2600 ms through the existing fullscreenNoticeTimer. A transparent 16x16 image.PixelMap is applied with UIContext.getCursorController().setCustomCursor; mouse movement restores default cursor and re-arms the hint. Timer/branch cleanup restores the cursor on exit/disappear. If PixelMap creation fails only the notice fades.
- Validation: BUILD SUCCESSFUL in 27 s 812 ms; 71/71; CodeLinter exit 0, 30 warnings. HAP 0.1.50/150, 6,032,476 bytes, SHA-256 6a699d57bef55093c84ce325cd62bab37ff9e6b3f233e808bf93805f345c9573; HSP SHA-256 2bbaf1afc278d7c8f3eaea090a6d5c7a170b29f447b06d5bf8ecdb183e0c56a7. Not device-verified: YouTube H.264 negotiation after prefs, settings stability, cursor hide/restoration over XComponent. No hdc/Computer Use.

## Native Widevine player multimedia integration (0.1.49)

App-level only (AVSession/AudioKit/HDR/AVCodec diagnostics), scoped to the
external Widevine player page:

- Creates and activates a video AVSession (`zen-widevine-player`) with metadata;
  listens for play/pause/stop/seek and pushes state/position/duration/video
  dimensions through setAVPlaybackState, throttled by a per-second state key.
- Activates the AudioKit session manager with
  AUDIO_SESSION_SCENE_MEDIA / CONCURRENCY_PAUSE_OTHERS, reports current output
  devices, and deactivates/destroys on page exit.
- Capability line reports display hdrFormats (including VIDEO_HDR_VIVID),
  GeckoEngine.codecProbe() (the existing AVCodec decoder probe), and AudioKit
  outputs. This is diagnostics, not HDR video rendering.
- Validation: BUILD SUCCESSFUL in 27 s 812 ms; 71/71; CodeLinter exit 0,
  30 warnings. HAP 0.1.49/149, 6,027,834 bytes, SHA-256
  `ac6e1ab4a8e236e1cb94039ba33542715aef78949ef7c5fc6b34fb4840e21773`; HSP
  SHA-256 `842763d176a9887f555c14f5152725d6e8a1e368802fc21c4f8d2dae0d95171c`.
  HAP abc contains zen-widevine-player, AVSession/AudioKit/HDR Vivid strings.
  Browser-wide HDR Vivid, AVCodec, AudioKit, AVSession and DRM Kit for Gecko
  pages remain blocked on a Gecko source/build host and downstream patches.
  Not device-verified: AVSession controls, AudioKit activation, actual HDR
  Vivid support, decoder probe result, cleanup. No hdc/Computer Use.

## Fullscreen notice auto-fade (0.1.48)

- `syncFullscreenState` calls `showFullscreenNotice()` on entry and clears the
  timer on exit. The notice lives 2600 ms; root `onMouse` during fullscreen
  calls `showFullscreenNotice()` to re-arm it. The notice row is conditionally
  removed with a 380 ms opacity transition. `aboutToDisappear` clears the timer.
- The previous Exit hint had no timer/fade at all; this fixes the always-on
  overlay. Removing it also stops unnecessary UI compositing over Gecko video.
- Video lag is separate: the port is single-process/single-EGL-surface with
  software video/WebRender limitations and a `gfx.display.max-frame-rate=60`
  cap. No decoder/frame-rate policy changed without device telemetry.
- Verification: BUILD SUCCESSFUL in 27 s 812 ms; 71/71; CodeLinter exit 0,
  30 warnings. HAP 0.1.48/148, 6,007,064 bytes, SHA-256
  `84681dcdf7888a5c78751907799c3c693cca22fc026450c43031844d6aeea7a6`; HSP
  SHA-256 `e9f852cfb9428323cd65d3a935bc841edecabd2f979dc096bd066e415c0d99ea`.
  Not device-verified: mouse reveal over Gecko, fade during video playback,
  actual video lag cause. No hdc/Computer Use.

## Tab loading indicator (0.1.47)

TabChip gains a loading boolean populated in `syncTabs()` when the backing
TabModel has LoadingState.LOADING. ZenSidebar displays a 16 vp LoadingProgress
spinner next to the title for loading tabs and includes `tab.loading` in the
ForEach key. Address-bar and home-page search/URL submissions already mark the
tab loading through `TabViewModel.navigate`/Gecko page-load events; the tabs
now reflect those transitions, including background tab loads that keep their
model state. Validation: BUILD SUCCESSFUL in 27 s 812 ms; 71/71; CodeLinter
exit 0, 30 warnings. HAP 0.1.47/147, 6,003,360 bytes, SHA-256
`69c1e5ce6561d69787e732a3b2443742b939dc714cc7b3c8fda173a71c66a6fd`; HSP
SHA-256 `aef5a2294c4f881d3743b78c47deb09f83de987f9294a704713d9ecada139c46`.
Not device-verified: actual spinner visibility during Bing load and whether
all Gecko load events set/clear loadingState promptly. No hdc/Computer Use.

## Native Widevine external player (0.1.46)

- Vendored llnode/widevine-hmos (26 files) under engine/widevine-hmos and
  built libwvs.so / libwidevine_player.so with the OHOS SDK CMake toolchain;
  the .so files are in entry/libs/arm64-v8a and packaged in the HAP.
- Added pages/WidevinePlayerPage: a separate ArkUI XComponent player accepting a
  JSON CENC/fMP4 description (licenseUrl, psshB64, videoUrl, optional audioUrl
  and SIDX offsets, dimensions, UA/custom header). A raw license exchange POSTs
  the base64-decoded challenge to the given URL and uses the raw ArrayBuffer
  response. Zen features has an Open native Widevine player button; DRM-site
  domains add a status hint pointing there.
- This is not Gecko EME, does not scrape or drive Netflix/Spotify/Disney+/Prime/
  HBO/Apple playback, and no libwidevinecdm.so is included. A user-supplied
  patched linux_arm64 CDM (4.10.3112.0 expected by the native engine's
  patch_cdm.py metadata) is required. No libwidevinecdm.so was present to test.
- Verification: clean build BUILD SUCCESSFUL in 27 s 812 ms; 71/71 tasks;
  CodeLinter exit 0, 30 warnings. HAP 0.1.46 / 146, 6,001,324 bytes, SHA-256
  9576d1104f956baa8cf868cfcd5388d7dbac9d210d6e26d73cca7e2242d05ef7. HAP
  contains libs/arm64-v8a/libwvs.so and libwidevine_player.so and the
  WidevinePlayerPage route. HSP 295,641,580 bytes, SHA-256
  00438b4e401463c1990ab3f9c835dd7aa3d2bc905d2afc743225e7a173372eb5; omni.ja
  unchanged.
- **Not device-verified:** native player surface/audio, CDM init, license fetch,
  codec support, and actual site integration. No hdc/Computer Use.

## Frosted-glass gating fix (0.1.45)

`BrowserPage.glassActive()` is `windowVisible && appForeground && windowActive`
and replaces the old `windowVisible`-only test on all six BrowserPage
`backdropBlur` surfaces. ZenSidebar uses the same three-state guard for its
main frosted surface. Both AppStorage keys `zenAppForeground` and
`zenWindowActive` are now actually consumed, so blur drops to 0 on
backgrounding and window blur as documented, in both Dark and Light themes.
Light theme and custom accent from 0.1.42 are unchanged.

Validation: `BUILD SUCCESSFUL in 27 s 812 ms`; 71/71 tasks; CodeLinter exit 0,
19 warnings. HAP 0.1.45/145 contains `glassActive`, `zenAppForeground` and
`zenWindowActive`. HAP 5,272,781 bytes, SHA-256
`c6b52f632fa671527232da88206a634925646f2ba46d2a2f46785805b2aba723`; HSP
SHA-256 `8ee928906e5cc1822ffc6a15931f38c85c3bbe4ea57a08249d5ad0d3daa718ac`.
Not device-verified: actual foreground/background and focus event delivery for
the gate, and light-theme glass appearance. No hdc/Computer Use.

## System-language i18n baseline (0.1.44)

- Removed the forced `i18n.System.setAppPreferredLanguage('en-Latn-US')`.
  `common/I18n.ets` initializes from `i18n.System.getSystemLanguage()`:
  `zh*` => Simplified Chinese; all other system languages fall back to English.
  `uiText(en, zh)` is used for sidebar/workspace labels, toolbar labels and
  placeholders, Settings headings/controls and Zen features panel labels.
  Added `AppScope/resources/zh_CN` and `entry/src/main/resources/zh_CN`
  app name/description string resources.
- This is a baseline: long descriptions, status messages and diagnostics remain
  English, and a system-language change requires an app restart.
- Validation: `BUILD SUCCESSFUL in 27 s 812 ms`; 71/71 tasks; CodeLinter exit 0,
  19 warnings. HAP 0.1.44/144; `initUiLanguage`/`getSystemLanguage` compiled.
  HAP 5,268,799 bytes, SHA-256
  `8b7fb006dce86f84353d8323e6ac7049d49d224536e614f3f68b47e2ffb4d186`; HSP
  295,641,580 bytes, SHA-256
  `d391f87f19dd7dccfdcfc3e6f78871767e78fdb5a7b31399086ecd99ef0200ed`;
  omni.ja SHA-256 unchanged `cd88551c...`.
- **Not device-verified:** actual Chinese selection on a Chinese HarmonyOS PC,
  packaged zh_CN resources, runtime language changes, and coverage of every
  remaining English string. No hdc/Computer Use connection.

## Keyboard shortcuts (0.1.43)

Window-level `.keyboardShortcut` bindings on the BrowserPage root: Ctrl+T new
tab, Ctrl+L focus address, Ctrl+W close active tab, Ctrl+R / Ctrl+Shift+R
reload, Ctrl+F find bar, Ctrl+D bookmark, Ctrl+H history panel, Ctrl+J
downloads panel, F5 reload, F11 fullscreen. The root key-event fallback
(`handleGlobalKeyEvent`) also reads Ctrl/Shift through
`getModifierKeyState` and supports Ctrl+Tab / Ctrl+Shift+Tab workspace tab
cycling. Ctrl+L opens the compact sidebar if necessary and increments
`addressFocusNonce`; ZenToolbar watches it and calls
`getFocusController().requestFocus('zen-address-input')` on the address
TextInput. All shortcuts are synchronous, idempotent state actions; F11 still
uses the existing fullscreen state machine.

Verification: `BUILD SUCCESSFUL in 27 s 812 ms`; 71/71 tasks; CodeLinter exit 0
with 19 warnings. HAP 0.1.43/143 contains runShortcut, cycleTab,
zen-address-input and addressFocusNonce. HAP 5,260,743 bytes, SHA-256
`3dd1819ddf441135454474c35d710b61eae19fa32a0326e2fd84a19247234020`; HSP
SHA-256 `5890335b35e98307b32a038c9d2836d8e6b5ac1cb897d3e0a542d5da8913f774`.
Not device-verified: delivery of keyboardShortcut while a Gecko XComponent has
focus, address focus after Ctrl+L with compact sidebar animation, and whether
platform/listeners consume keys first. No hdc/Computer Use connection.

## Light theme and custom accent (0.1.42)

- **Settings → Appearance:** Dark/Light buttons and a custom hex accent field
  with presets (#E7C59A, #8AB4F8, #F4A6C6, #9AD6B2). The accent is normalized
  to `#RRGGBB`; invalid input is rejected with a status message. Settings use
  the existing `browser.appearance.theme` key (now consumed) and a new
  `browser.appearance.accent` key (default #E7C59A), included in snapshots.
- **Light rendering:** this is an initial implementation, not a full palette
  rewrite. The sidebar/toolbar wrapper is inverse-rendered (`invert(1)`) over
  a light backing, so the existing dark component palette becomes light while
  its workspace/switcher interactions remain unchanged. The five data panels
  are likewise inverted, and the main content surface switches to #EEEAE0.
  Transient menus and popup dialogs stay dark.
- **Accent:** BrowserPage passes a computed accent into ZenSidebar/ZenToolbar.
  In light mode the complement is passed so inversion displays the requested
  color. It colors active-tab glyphs, address-field focus border, main content
  border and the selected Light button. Workspaces otherwise retain their
  palette colors when no accent override is supplied.
- **Verification:** clean build `BUILD SUCCESSFUL in 27 s 812 ms`; 71/71 tasks;
  CodeLinter exit 0 with 18 existing warnings. HAP 0.1.42 / 142; compiled ArkTS
  contains `Appearance`, `Theme accent color`, `Light theme enabled`,
  `sidebarAccentColor` and `browser.appearance.accent`. HAP 5,245,301 bytes,
  SHA-256 `9b38e55d71055eddcb5f22aaeb022c15ea559921b35c15f733e9a962db93c523`.
  HSP SHA-256
  `12871c050ab26b8686bb4ed3efffa3045faf45a9c0ef6e99b4b5a77b7f4e0ca6`; omni.ja
  unchanged.
- **Not device-verified:** inversion rendering quality/contrast, accent
  visibility with arbitrary colors, panel readability, and whether the
  remaining dark overlays are acceptable. No hdc/Computer Use connection.

## Zen features frontend MVP (0.1.41)

The sidebar footer now has a star **Zen features** item (panel `zen`). Its
`ZenFeaturesView` contains four functional front-end slices; they do not claim
desktop Zen parity.

- **Split View / Glance:** `ZenPreviewPane.ets` is an ArkWeb `Web` preview
  pane (with its own `WebviewController`) placed over the right 48% of the
  active content Stack while the left Gecko XComponent stays live. The panel
  takes a URL (defaults to the active URL), opens it as `split` or `glance`,
  and tracks `zenPaneMode`, `zenPaneUrl`. The pane has **Open in tab** (closes
  the pane, opens a Gecko workspace tab, navigates it) and close controls.
  Single-process Gecko still has one surface; this is a side-by-side browser
  pane using ArkWeb, not two Gecko browsers.
- **Zen Mods:** a custom CSS editor persists `browser.zen.modsCss` in
  `SettingsRepository` (also included in the settings export snapshot). Apply
  injects a `<style id="zen-user-mods">` into the active Gecko page through
  `GeckoViewBoot.chromeJSCall('evalContent', ...)`. Page-load completion
  re-applies the saved CSS after 250 ms; Remove deletes the style node.
  The CSS applies to Gecko content, not the ArkWeb preview pane.
- **Sync:** the panel exposes the existing local account snapshot
  export/import (`accountService.buildExport/importFromFile`) with a feedback
  line. This is a local file backup of settings/bookmarks/history/workspaces,
  not Firefox Account cloud sync and not cross-device replication.
- **Extension store:** the button navigates the active Gecko tab to
  `https://addons.mozilla.org/firefox/`. The OHOS embedder does not expose a
  desktop WebExtension installer, so the store page is reachable but actual
  WebExtension installation remains unverified/unsupported.

Verification: clean build `BUILD SUCCESSFUL in 23 s 119 ms`; 71/71 tasks;
CodeLinter exit 0 with `Defects: 18; Errors: 0; Warns: 18; Suggestions: 0`.
HAP 0.1.41 / 141; compiled ArkTS contains `ZenFeaturesView`,
`ZenPreviewPane`, `Open Split View`, `zen-user-mods`, `Zen Sync` and the AMO
address. HAP 5,214,003 bytes, SHA-256
`39b6da88817716e31790f5b76363f7ca4d26130cfc25312b67eda25a8260232e`. HSP
295,641,529 bytes, SHA-256
`9c5658eb03e6d23a0a2af8ed4010095645ac690aa27d34e43e9f41a41282281b`; omni.ja
unchanged.

**Not device-verified:** ArkWeb child Web view rendering/input inside the
content Stack, the right-hand pane layering over the Gecko surface, reapplying
custom CSS on page navigation, `evalContent` behavior while a split pane is
open, snapshot picker round-trip of the new key, and AMO compatibility. Data
format/schema reset was not exercised. No hdc/Computer Use connection exists.

## DRM capability probe (0.1.40)

This is a diagnostic-only release made before any Gecko/DRM Kit bridge work.
The app now exposes a **Run DRM capability probe** button at the bottom of
Settings (below **Open Gecko diagnostics**). Results are shown inline as a
multi-line status block.

The probe runs two independent checks:

1. **HarmonyOS DRM Kit** — imports `drm` from `@kit.DrmKit` and calls
   `drm.getMediaKeySystems()`, showing every plugin name and UUID reported by
   the device. It then calls
   `drm.isMediaKeySystemSupported('com.widevine.alpha')` and
   `drm.isMediaKeySystemSupported('com.wiseplay.drm')` separately, so a
   missing Widevine provider is visible even if another DRM plugin exists.
   Exceptions are shown as `DRM Kit error: ...` / `... query error: ...`.
2. **Gecko EME** — executes this in the current Gecko content page through
   `GeckoViewBoot.chromeJSCall('evalContent', ...)`:

   ```js
   navigator.requestMediaKeySystemAccess('com.widevine.alpha', [{ initDataTypes: ['cenc'] }])
   ```

   The resolved key system or rejection name is stored on
   `window.__zenWidevineEme` and read back with a second `evalContent` call
   after 1.5 s. The raw reply is shown after `Gecko EME:`. This is separate
   from the HarmonyOS result: system plugin availability does not mean Gecko
   has a CDM backend for it.

Interpretation:

- DRM Kit lists Widevine **and** Gecko EME rejects it → the device has a
  provider; Gecko needs the EME/CDM bridge described in the design discussion.
- DRM Kit does not list `com.widevine.alpha` → a Gecko bridge to DRM Kit would
  have no Widevine provider to call. ArkWeb playback is still a separate test.
- Gecko EME resolves/completes `requestMediaKeySystemAccess` → re-check whether
  a CDM was unexpectedly auto-provisioned before building anything.

Implementation files: `BrowserPage.ets` (`runDrmCapabilityProbe`, state
`drmProbeStatus`, Settings callback wiring) and `SettingsView.ets` (button and
inline result). The **Open Gecko diagnostics** page is unchanged.

Validation for 0.1.40: clean build `BUILD SUCCESSFUL in 31 s 147 ms`; 71/71
tasks; CodeLinter exit 0 with `Defects: 18; Errors: 0; Warns: 18;
Suggestions: 0`. HAP metadata 0.1.40 / 140; compiled ArkTS contains
`runDrmCapabilityProbe`, `getMediaKeySystems`, `com.widevine.alpha` and
`__zenWidevineEme`. HAP 5,135,960 bytes, SHA-256
`7ba15606917e65ba90fb4f086944d200c7a2035424729d524c790cedadc1d2eb`. HSP
295,641,529 bytes, SHA-256
`050b5ff2ddac8dcb7a499d8bc787f6e79bfc7760de34dcc3abea3b7c8f6af426`; omni.ja
unchanged at 65,462,287 bytes, SHA-256
`cd88551c23782e6eeaf906b88fa3e0e733ed6774e8572472b7b7200d08809f35`.

**Not device-run:** no hdc shell (`ECONNREFUSED`) or Computer Use session was
available, so this release adds the probe but does not contain an observed
plugin list or Gecko EME result. Running the Settings button on the target and
reporting the displayed block is the next step.

## F11 fullscreen implementation and checks

Source-level implementation:

- `GeckoSurface.handleKey` consumes F11 before forwarding input to Gecko. The hidden IME
  `TextInput` also intercepts F11 through `onKeyPreIme`, and the GeckoSurface root has an
  `onKeyEvent` fallback for focused descendants.
- The `BrowserPage` root attaches a window-level
  `.keyboardShortcut(FunctionKey.F11, [], ...)`. HarmonyOS documents component shortcuts
  as responding regardless of which child has focus while the window is focused; this is
  the primary F11 path, with the focus-specific handlers above retained as fallbacks. A
  root `onKeyEvent` is also bound.
- `BrowserPage.toggleFullscreenFromKey` merges browser fullscreen with the engine's
  HTML-Fullscreen callback in one `fullscreenUi` state. It throttles repeated F11-down
  events for 300 ms so keyboard auto-repeat and duplicate bubble handlers do not bounce
  in and out.
- Entering fullscreen hides the sidebar, toolbar, find bar, panels, web-input overlay,
  and an open context menu. The shared `exitFullscreen` path is used by F11 and by the
  top-centered `Exit fullscreen` button.
- Window transitions call `Window.maximize(MaximizePresentation.
  ENTER_IMMERSIVE_DISABLE_TITLE_AND_DOCK_HOVER)`, `setWindowDecorVisible(false)`,
  `setWindowLayoutFullScreen(true)`, and the system-bar toggle. Whether the window was
  maximized before entry is captured; exiting calls `recover()` and re-applies
  maximization with `EXIT_IMMERSIVE` when it was maximized beforehand. These APIs are available at
  the project's API 26 level (the immersive maximize presentation is API 14+).

Compiled-artifact checks:

- The HAP `ets/modules.abc` contains F11-related compiled strings, including `KEYCODE_F11`,
  `Exit fullscreen`, `setWindowDecorVisible`, and the fullscreen maximize error message.
- The implementation uses only the existing Gecko fullscreen callback/exitFullscreen
  bridge; the Gecko engine files were not modified.

Not device-verified (carried from 0.1.2):

- Whether HarmonyOS PC delivers F11 through the window-level shortcut in every focus
  state and whether OS-level key assignments pre-empt it.
- Whether the title bar and dock are fully hidden during immersive maximize on the target
  device, and whether hovering the top hot zone stays hidden.
- Whether exiting fullscreen restores the exact prior floating geometry or maximized state
  in all transitions (F11 entered while floating/maximized, page-requested fullscreen,
  both combined).
- Visual placement and hit-testing of the top-centered `Exit fullscreen` button when it is
  over live Gecko content.

## English UI checks

- Source scan of `entry/src/main/ets/**/*.ets`: no Chinese user-visible UI strings
  remain. The remaining Chinese literals are deliberate lookup keys that are not shown:
  migration keys (`个人`, `本地用户`), legacy `新标签页`/`Zen 起始页` title mapping,
  search-engine name aliases (`百度`, `谷歌`, `搜狗`, `360搜索`), and the engine
  context-menu label cases in `BrowserPage.localizedMenuLabel` (all 11 labels emitted by
  `geckoview.js` are matched and replaced before display).
- `entry/src/main/resources/rawfile/zen-newtab.html` is English-only (`lang="en"`, title
  `Zen Start Page`), including its JS greeting/date formatting.
- English strings cover the browser chrome, workspace switcher, bookmarks, history,
  downloads, settings, find bar, diagnostics pages, private/recovery messaging,
  unsupported/error messages, start page, and the F11 `Exit fullscreen` control.
- The OHOS Gecko embedder's hard-coded Chinese page-context-menu labels (in
  `chrome/geckoview/content/geckoview.js` inside the HSP) are translated at render time
  in `BrowserPage.localizeMenuItems`; menu commands still resolve by engine item id.
  This covers open/copy link, save/copy image, copy selection, reload, back/forward, the
  "More" submenu, and copy page address/title.
- `EntryAbility.onCreate` sets the app-preferred language to `en-Latn-US` so HarmonyOS
  resources and system-provided pickers follow the English app language (this takes effect
  according to HarmonyOS's per-app language rules; the app's own UI strings are hardcoded
  English and need no restart).
- Stored defaults migrate for existing installs: workspace `个人` → `Personal`, legacy
  default tab titles display as `New Tab`, and default local account name `本地用户` maps to
  `Local User`.
- Not app-controlled: website-provided titles/text (for example a localized Netflix page
  title) and anything served by the site itself.
- The tab list was also fixed to top-align inside its `Scroll` (ArkUI's default `align`
  centers short content); this addresses the tabs sitting halfway down the sidebar in the
  0.1.0 screenshot.

## Artifact content checks

HAP (`entry-default-unsigned.hap`) contains:

- `module.json` with version 0.1.42 (versionCode 142);
- `ets/modules.abc` (compiled ArkTS), including the English UI, F11 handling, the
  transparent overlay's axis and touchscreen-pinch handlers, touchpad scroll handling,
  the native pinch bridge call, the zoom-permission prefs, and the `SymbolGlyph`
  resource references for the chrome icons, `setWindowLayoutFullScreen`,
  `setWindowSystemBarProperties`, `expandSafeArea`, `.backdropBlur` chrome blur,
  `animateTo` and transition code; the compiled module contains `backdropBlur`,
  0 `backgroundBlurStyle` and 0 `backgroundEffect` strings, with no ArkGraphics3D
  `ZenGlassDepth` layer left; it also contains the `GECKO_HARMONYOS_SANS_PREFS`
  startup `user.js` string with `font.name.sans-serif.*` and
  `font.name-list.sans-serif.*` entries, plus the battery lifecycle markers
  `zenAppForeground`, `zenWindowActive`, `windowEvent`,
  `gfx.display.max-frame-rate`, `browser.sessionstore.interval`,
  `WEB_BACKGROUND_PAUSE_JS` and `__zenBgPaused`;
  it also contains `setWindowDecorVisible(false)`,
  `setWindowTitleButtonVisible(true, true, true)` in EntryAbility / the F11
  helper, `getTitleButtonRect`, `zenTitleButtonTop` and
  `zenTitleButtonHeight`; no `windowBar`, `windowControlButton`,
  `windowMaximizeButton`, `zenWindowMaximized` or `startMoving` is present
  (`windowStatusChange` is used only to refresh the title-button rectangle);
  no `zen_ambient`, `windowTransparent` or `zenWindowTransparent` marker or
  ambient resource remains;
- `resources/rawfile/zen-newtab.html` (English Zen start page, 9,825 bytes);
- the launcher art (`background.png`, `foreground.png`, `startIcon.png`);
- source-offer/notice/license text files.

HSP (`gecko-default-unsigned.hsp`) contains:

- `libs/arm64-v8a/libxul.so` (184,293,544 bytes);
- `libs/arm64-v8a/libgeckoview.so` (97,160 bytes);
- `libs/arm64-v8a/libgecko_napi.so` (103,024 bytes, rebuilt with
  `dispatchMultiTouchEvent`);
- `resources/rawfile/omni.ja` (65,454,896 bytes; includes the 0.1.24
  `createPopupForContentWindow` and `__popup__`/`__popupclose__` chrome JS;
  SHA-256 `39807588610b8f68fa7bc5aa747686ed0b0a6e39a5c6a6eda9d53ad2645099ca`);
- the remaining Gecko runtime libraries (NSS, NSPR, mozjs, etc.).

The HAP `module.json` declares `ohos.permission.INTERNET`,
`ohos.permission.SET_WINDOW_TRANSPARENT` (open system-granted permission for a
transparent main-window container), `ohos.permission.kernel.ALLOW_WRITABLE_CODE_MEMORY`, and
`ohos.permission.kernel.DISABLE_CODE_MEMORY_PROTECTION`. The latter two are JIT-related
ACL permissions that must be granted by the signing profile. No additional permissions
were introduced for F11, touchpad gestures, or the axis overlay. Sign the HAP with a
profile that includes its requested permissions; the transparency permission is
system-granted and does not need a runtime prompt.

## Static lint

`CodeLinter` (run on the sanitized copy, where it produces a complete report):
exit 0, `Defects: 13; Errors: 0; Warns: 13; Suggestions: 0`. The warnings are
performance/style suggestions in Fenwing-derived code and the Zen sidebar
(state reads inside loops and similar); there are no lint errors.

## Not verified, and why

1. **Install/launch of 0.1.42:** no usable hdc shell is available from this environment
   (`hdc shell` returned `ECONNREFUSED`), Computer Use permissions were denied, and the
   user's signing material is outside the readable path scope. The 0.1.42 build has
   therefore not been signed, installed, or visually rechecked.
2. **Live window transparency and `backdropBlur` glass:** whether the transparent main
   window actually shows the desktop through the gutters and chrome after
   `setWindowBackgroundColor('#00000000')` and `setWindowContainerColor`; whether the
   `.backdropBlur` pass sees any cross-window desktop content (the public API
   contract samples within the window), and whether the 45–90% translucent tints
   stay legible over bright/dark wallpapers and other windows; whether the translucent title bar keeps its caption
   legible; and whether text on the 45–60% glass tints remains readable on bright and
   dark wallpapers. The fallback path (baked image visible) must be checked by
   temporarily denying the permission. Reduced-motion behavior and low-end GPU
   fallbacks are not tuned.
3. **Immersive system bars and safe areas:** whether `setWindowLayoutFullScreen(true)`
   and transparent bar colors take effect on the target (PC freeform may not show
   system bars; Tablet/2in1 is the main check); whether `expandSafeArea` bleeds only
   the background and keeps the toolbar/sidebar clear of the status/navigation
   areas; whether white bar content remains legible over the wallpaper; and whether
   exiting F11 restores the edge-to-edge layout and transparent bars.
4. **Ambient glass and motion runtime:** whether the rounded webview clipping and the
   160–280 ms transitions feel smooth rather than abrupt, and whether suggestion/menu
   popovers retain enough contrast on both fallback and live backdrops.
5. **Symbol icon runtime:** whether the HarmonyOS Symbol resources render correctly
   from the installed HAP, whether the sizes/medium weight look optically balanced on
   the target display, and whether the new accessibility labels are announced.
6. **Pinch runtime:** whether the overlay receives raw two-finger touchscreen input and
   its synthetic APZ pinch works with the 2% start threshold, up/cancel/idle cleanup,
   and without double zoom from the C path. Also, whether `dispatchMultiTouchEvent`
   resolves its libxul symbol and whether touchpad batches produce smooth,
   pointer-anchored zoom without stuck state.
7. **Overlay runtime:** whether the transparent overlay receives axis events on a real
   device, whether its `HitTestMode.Transparent` setting still delivers every touch,
   drag, hover, click, and right-click to the underlying XComponent, and whether any
   input is processed twice.
8. **Touchpad runtime:** axis units/magnitudes, smooth-scroll feel, horizontal scrolling,
   pinch scale event cadence, and the 500 ms idle/END/CANCEL handling.
9. **Touchscreen multi-touch runtime:** real multi-finger pinch/pan and web-app
   multi-touch DOM events through the engine's native C touch path.
10. **F11 runtime:** focus-dependent key delivery, immersive fullscreen and title-bar/dock
   hiding, and window-state restoration on exit need a real-device run.
11. **Existing device-run items:** the tab-list top-alignment fix, the system-language
   effect of `setAppPreferredLanguage`, the English copy, and the migrated stored
   defaults still need a real-device check. The original 0.1.0 screenshot confirms the
   underlying browser shell, engine rendering, and start page were working.
12. **Automated tests:** ohosTest was not run and no new device tests were added.

## Suggested device acceptance checklist (after signing the 0.1.42 packages)

- [ ] Install the signed 0.1.42 HAP + HSP with the same signature. After clicking
      Continue with Google in the SoundCloud sign-in iframe, the Sign in dialog
      must now show the **mobile Google account UI** (not a blank white pane). The
      about:blank first popup must get navigated by __arkpopupnav__ to the
      accounts.google.com OAuth URL generated by SoundCloud.
      Also check Facebook/Apple still work after the client-hints change, and that
      the Sign in window now appears already showing the provider page (no blank
      about:blank stage). Check hilog tag ZenLogin for page begin/end host and any
      load error.
- [ ] Complete Google sign-in. The callback page
      `secure.soundcloud.com/web-auth-callback-google` should call the iframe's
      `webOAuthCallback`, the Sign in dialog should close via the callback's
      window.close, and the original SoundCloud tab should become signed in
      (async OAuthSignIn continues in the Gecko iframe). Retrying with an existing
      Google session may close quickly after handing back the token; it should no
      longer stay white or lose the login. Confirm Facebook/Apple callbacks also
      still complete.
- [ ] Settings → Privacy → Browsing data: click Clear History and confirm the
      History panel and address suggestions empty while bookmarks/downloads stay;
      click Clear Cache and confirm it reports Cache cleared and pages still work
      (reload should fetch fresh resources); click Clear Cookies and confirm the
      active tab reloads signed out and sites lose login cookies. Check both Gecko
      browsing and the ArkWeb login popup (Google/Facebook/Apple cookies should be
      cleared too). Test with no login popup ever opened (ArkWeb cache clear path)
      and with private/secondary content present. If Gecko sanitize fails, check
      hilog for the `Gecko clearData(...) reply=` warning.
- [ ] Search Netflix from the address bar and from the New tab search box. Both
      Bing results pages must show English (UK) navigation and UK results (no
      国内版/国际版 menu), regardless of device locale or existing Bing cookies.
- [ ] Desktop layout: sidebar is 280 wide, its header one line; back/forward/
      reload + bookmark/compact/private and the rounded address field all sit
      inside the sidebar; the webview has no top toolbar and no Find/Input/zoom
      or Compact/Private footer below it. Tabs begin immediately after the
      address area, active tab is ivory, and `+ New Tab` is after the tabs.
      Check the icon-only bottom dock and active-panel highlight, sidebar
      overlay in compact mode, focus/Enter in the moved address field, and
      window widths down to roughly 900 px. Native title buttons stay top-right.
- [ ] Open MDN's Pointer Events Multi-touch interaction demo (touch-action:none):
      two/three fingers must each show an independent pointerdown/pointermove,
      not a single pointer; lift one of two fingers and the remaining one should
      keep moving (our workaround re-sends pointerdown for it). Verify the two
      finger synthetic pinch is no longer needed and that actual touchscreen
      pinch still zooms. Check C path vs overlay duplicate moves, pointerup
      order, APZ scroll/pinch after partial lift, and single-finger tap/scroll
      unchanged. Also verify `TouchEvent` exists and `navigator.maxTouchPoints`
      on a touch page after the pref change.
- [ ] Load MDN Pinch_zoom_gestures.html (touch-action:none) on the touchscreen:
      two fingers on #target must both fire pointerdown; moving them apart must
      turn the target pink and moving together lightblue, with pointermove
      delivered for both pointerIds. Confirm implicit pointer capture keeps
      moves on #target and browser page zoom does not steal the gesture.
- [ ] Open Settings, press **Run DRM capability probe**, and report the entire
      inline block: DRM Kit plugin names/UUIDs, Widevine and WisePlay support
      booleans, the Widevine query error (if any), and the Gecko EME result.
      This is the input for deciding whether to build the DRM Kit bridge.
- [ ] Open the sidebar star **Zen features**: enter a URL, test Split View and
      Glance in the right-hand pane, verify the left Gecko page still scrolls,
      then use Open in tab. Apply a CSS mod and reload to check re-application;
      export/import a local snapshot; open AMO in the active tab.
      Check hilog tag `ZenLogin`: `login page url length`, `page begin host`,
      `page end host`, and any load error. If it is still white, determine
      whether the iframe hook ran (look for `__arkpopup__` vs `__popup__`) and
      whether the dialog's URL is the Google accounts URL.
- [ ] Click a SoundCloud sign-in provider button (Google/Facebook/Apple): a
      decorated "Sign in" subwindow with ArkWeb content should open, display the
      provider page, accept typing/touch, and allow completing login. Confirm the
      original SoundCloud tab receives the callback postMessage and updates to
      the signed-in state; close the dialog with the X and confirm the opener
      stays usable and a fresh click opens a new dialog. Confirm the subwindow
      does not blank or disturb the main Gecko view (unlike 0.1.26). Test one
      ordinary window.open site and target=_blank. Check whether ArkWeb cookies
      from the opener domain need to be synced to Gecko.
- [ ] Open the HarmonyOS PC Control Panel while the browser is in the
      background/unfocused: sidebar, toolbar, compact handle, suggestions,
      context menu, find bar, status pill, zoom strip and the outer gutter must
      remain frosted/readable rather than losing blur into plain transparent
      tints. Close the panel and check normal focus. Minimise the browser and
      confirm blur stops, then restore and confirm it returns. Check whether
      Control Panel delivery is WINDOW_INACTIVE (expected) or WINDOW_HIDDEN
      (would still drop blur) using logs if it remains broken.
- [ ] Click a Google/Facebook/Apple sign-in button in SoundCloud (or another
      OAuth popup test page): a **separate decorated OS window** titled "Sign in"
      must appear, centered and floating above the main browser window (native
      title bar and close control). Its content must be the provider sign-in
      page, not a duplicate of the opener or a blank surface. Type into the
      provider form, complete login, and confirm the opener tab receives the
      postMessage and the popup window closes/returns to the original page.
      Close another popup with the OS X and confirm the main Gecko view redraws
      at the original tab/size (no black/frozen main surface). Turning Settings
      → Allow pop-up windows off must block the popup again.
- [ ] Open Settings → Content: "Allow pop-up windows" should be on by default.
      Verify the persisted value survives relaunch. Click Google/Facebook/Apple
      in SoundCloud's sign-in dialog: it should no longer stay stuck in Gecko or
      show "Please enable popup windows and try again." (default
      browser.link.open_newwindow=3 and dom.disable_open_during_load=false).
      Then switch the setting off, reload/relaunch, and check window.open is
      blocked again. Also check a generic OAuth popup and normal target=_blank.
- [ ] On SoundCloud's "Create an account or sign in" dialog (or Google OAuth
      test page), click Continue with Google/Facebook/Apple: the
      "Please enable popup windows and try again." error must not appear. A
      new sign-in tab should open and render the provider. Complete sign-in and
      confirm the opener tab receives its result and returns when the popup
      calls `window.close()`. Check ordinary target=_blank/new-tab links still
      open normally and that closing the app with a popup open is stable.
- [ ] Focus the browser window (click its page) and confirm the strip around the
      webview is transparent to the desktop, not solid grey. Click another window
      and confirm it turns opaque dark `#1A1A1A`—expected, because the OS fixes
      inactive alpha to FF. If the focused window is still solid, capture the
      `setWindowContainerColor failed: code=… message=…` log line (201 permission,
      801 capability) and check `setWindowBackgroundColor` failure too. If the
      wallpaper is sharp through the focused transparent gutter, the retained
      component `backdropBlur(30)` is not sampling the desktop; public API-26 has
      no normal-app window-level blur fallback.
- [ ] Confirm the old copper/blue ambient gradient no longer appears in the
      gutters or behind the chrome (HAP has no `zen_ambient.jpg`). The real
      desktop wallpaper should show in the 10vp border and top title-button
      band and look frosted via the radius-30 gutter blur; if the gutter is a
      solid colour instead, `setWindowBackgroundColor('#00000000')` failed on
      the device (no fallback is now drawn by explicit request). Also recheck
      the optional `setWindowContainerColor` failure in logs and F11/inactive
      blur gating.
- [ ] Compare the 10vp window-border/gutter area (and title-button band) with the
      compact sidebar/menu glass: the desktop wallpaper/gradient should look
      frosted/blurred there while remaining visible, not sharp like before. If
      the border stays sharp, the target compositor is not exposing the desktop
      to ArkUI backdrop sampling (the code path matches the sidebar blur, but
      cross-window sampling is OS-dependent). Check F11 removes the gutter blur
      and inactive/app-background backs off to zero, then check extra GPU cost.
- [ ] In compact mode, compare the webview's left and right gutters: both should
      be 10vp (in the screenshot the left was flush while right was inset). Check
      the rounded corners and the page after opening/closing the sidebar overlay;
      normal sidebar mode keeps its sidebar offset and F11 remains full-bleed.
- [ ] Confirm **only the native maximize/minimize/close buttons** are visible at
      the right in normal mode—no in-app window bar, title label, drag strip,
      custom buttons or duplicate glyphs. The toolbar should start below the
      `getTitleButtonRect()` reserved area without overlap or excess blank space;
      the sidebar stays full height; the native title bar/frame text/border is
      gone and the app glass background reaches the window edge. F11 should hide
      the native buttons and restore exactly those three after exit. Resize and
      maximize/restore to verify the rect updates, and use system taskbar/window
      manager shortcuts where needed.
- [ ] Battery loop: open a page with CSS animation, leave the app foreground
      (observe preview and measure), switch to another app briefly and return,
      lock/idle, then compare Power & battery usage over the same workload with
      0.1.15. Confirm the UI returns with blur enabled. While backgrounded the
      active page's rAF/CSS animations should pause; audio/video should continue.
      Verify storage guard restarts after foreground (logs show 120s cadence),
      and scrolling still feels acceptable with the 60fps cap.
- [ ] Open the supplied Bing search page (and an ordinary Latin page with
      `font-family: sans-serif`): text should render in HarmonyOS Sans instead of
      the previous Noto/other sans-serif. Compare glyph shapes (`a`, `g`, `l`) with
      the app chrome. Open a zh-CN page and a zh-TW page to check SC/TC variants;
      verify synthetic bold and italic remain legible. A page with an explicit
      `@font-face` or web font should keep that font (only the generic sans-serif
      default changed).
- [ ] With live window transparency active, compare the sidebar, toolbar, popovers,
      bottom controls and gutters with the reference context menu: dark rounded
      translucent panels with a blurred backdrop, hairline edges and legible text.
      If the wallpaper behind the window is not blurred, note that this build's
      cross-window sampling is not taking effect on that renderer (ArkUI
      `backdropBlur` only samples the current window).
- [ ] Check GPU/battery usage while browsing and idle because a full-window blur
      pass and eight surface blurs were added. Enter/leave F11 and switch tabs to
      check for stale blur or performance drops.
- [ ] On Tablet/2in1 (or a mode with system bars): status and navigation bars are
      transparent with white icons/text, the ambient/fallback background extends
      behind them, and the toolbar/sidebar remain inside the safe layout. Rotate or
      resize if available and confirm the insets remain correct.
- [ ] Press F11 twice: enter fullscreen with bars hidden and chrome removed; after
      exit the translucent bars, edge-to-edge page layout and normal chrome come
      back. Check that exiting fullscreen does not bring back solid bar colors.
- [ ] Move the window over a colorful wallpaper and another app window: the sidebar,
      toolbar and bottom control pills should show **the real desktop/tinted cards
      with a context-menu-like blurred backdrop**. If only the tint changes and the
      wallpaper detail stays sharp, this device's renderer is not sampling the
      desktop via `backdropBlur`; the in-window fallback ambient should still blur.
      Move another window behind the app to see whether the blur follows live.
- [ ] Normal mode: the webview is a rounded inset dark canvas; the 10vp outer gutter and
      8vp sidebar gap show the live desktop; the translucent title bar remains legible.
- [ ] Temporarily deny `SET_WINDOW_TRANSPARENT` or build without it: the app should still
      start with the baked ambient fallback, not a white/blank window.
- [ ] Sidebar/toolbar text and icons remain legible against the translucent tint at typical
      brightness; the active tab and workspace accent tints are distinguishable.
- [ ] Focus the address field: border/glow transitions; type a query to see the rounded
      suggestions card fade/slide in and selectable rows; close it by blur/navigation.
- [ ] Open the context menu: scrim dims behind, the rounded glass card appears, rows
      and accelerators are readable, and choosing an item still reaches Gecko.
- [ ] Toggle compact mode: toolbar fades/slides and the page expands smoothly; move to
      the left edge to show the translucent sidebar with scrim, and click the scrim to close
      it; verify the 18px edge strip still triggers on hover. Repeat while a page is
      loading to confirm no stuck resize/gesture state.
- [ ] Hover tabs and switch workspace: accent pills animate, text doesn't jitter, the
      Workspaces switcher fades in/out, and active workspace/tab state stays correct.
- [ ] F11 fullscreen: no gutters, rounded corners, backdrop or chrome leftovers; the
      page fills the window and returns to the ambient glass layout on exit.
- [ ] Toolbar: back/forward, reload/stop, search/private indicator, bookmark, compact,
      and private mode icons render as HarmonyOS Symbols with consistent visual weight
      and legible disabled/active colors.
- [ ] Sidebar: workspace chevron, new-tab plus, tab close, selected-workspace check,
      and the four footer icons render correctly; copy, hit areas, and accessibility
      labels are unchanged.
- [ ] Context-menu expand/check markers and the bottom zoom minus/plus icons render
      correctly after opening the menu or zooming.
- [ ] Mouse over web content: hover/cursor, left click, drag/select, and right-click
      context menu still work after the transparent overlay was added.
- [ ] Touchscreen tap, one-finger pan, two-finger pinch, and two-finger pan in web
      content: the native multi-touch path is not blocked by the overlay.
- [ ] Multi-touch web app/canvas: two finger touches produce independent pointer/touch
      positions and a pinch does not produce duplicate/stuck events.
- [ ] Touchpad two-finger vertical scroll over a long web page: smooth motion, roughly
      follows finger travel, stops cleanly, no repeated jumps.
- [ ] Touchpad horizontal scroll; compare speed with vertical scrolling.
- [ ] Touchpad pinch out/in: native APZ zoom follows the axis scale around the pointer;
      no full-page reflow; no frozen or stuck zoom after release.
- [ ] Touchscreen pinch out/in on an ordinary page and on a page that declares
      `user-scalable=no` (or restricts `touch-action`): zoom follows the fingers and is
      anchored at the pinch point.
- [ ] Touchscreen two-finger pan with near-constant finger distance does not trigger
      pinch zoom; a pinch starts after a 2% span change and does not double-zoom.
- [ ] Touchpad pinch out/in beyond the initial scale and back; rapid repeated pinch
      gestures; 500 ms idle termination if END is missing; pinch then immediately
      scroll.
- [ ] Pinch while a page input/IME is active; confirm no input loss and no stuck scroll.
- [ ] Rapid two-finger swipe then pinch (and vice versa) to confirm no mixed/stuck gesture
      state.
- [ ] Pinch while F11 browser fullscreen is active.
- [ ] Mouse wheel still scrolls normally (the direct path is unchanged).
- [ ] F11 with web content focused, and from the address bar / a page input: chrome
      hides, the webview fills the screen, and the title bar/dock are hidden; F11 again
      restores the previous window state.
- [ ] Browser chrome is English everywhere: sidebar, workspace switcher, top toolbar,
      start page, find bar, bookmarks/history/downloads/settings panels, diagnostics.
- [ ] Stored workspace `个人` appears as `Personal`; the default tab shows `New Tab`.
- [ ] Tab list starts directly under the `Tabs` label, not vertically centered.
- [ ] Start page title reads `Zen Start Page`; address field is empty.
- [ ] Existing session/workspace data survives the upgrade.
- [ ] System file picker / save dialog follows the app's English language where supported.
- [ ] Create/close tabs; close the last tab and confirm a replacement renders.
- [ ] Workspaces: create/switch/return; tabs stay scoped; restart restores them.
- [ ] Compact mode: enter/exit, edge reveal, Zen-mark reveal, sidebar collapse.
- [ ] Bookmarks, history, downloads, settings; private-mode enter/exit.
- [ ] Context menu, open link in new tab, IME, file picker, download export, fullscreen,
      find-in-page, zoom buttons.
- [ ] JIT/ACL behavior if testing a profile with the two kernel permissions.

## Related documents

- [README](../README.md)
- [Upstream and route](UPSTREAM.md)
- [Source offer](SOURCE-OFFER.md)
- [Engine provenance](../engine/PROVENANCE.md)

中文版：[VERIFICATION.zh-CN.md](VERIFICATION.zh-CN.md)
