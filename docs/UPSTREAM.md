# Upstream analysis and porting route

This document explains why the project takes the "OHOS Gecko engine + ArkTS Zen shell" route and how it relates to Zen Browser upstream.

## 1. Target and upstreams

- Goal: bring Zen Browser's core browsing experience to HarmonyOS PC (`2in1`, API 26, arm64).
- Zen Browser: <https://github.com/zen-browser/desktop>, <https://zen-browser.app/>.
  - It is a desktop Firefox fork. At the time of writing its latest GitHub release is `1.28b` (built 2026-12-22, published 2026-12-23); its release notes state it is based on Firefox 162.0.2.
  - Zen's own code lives mainly in `src/zen/` and patches Firefox's `browser.xhtml` and browser chrome. It builds with Firefox / mozilla-central's desktop build system.
  - Official code-structure documentation: <https://docs.zen-browser.app/contribute/desktop/code-structure-and-prefs>.
- Reusable HarmonyOS Gecko engine: Fenwing, <https://github.com/qiorz/fenwing>.
  - v1.4.0-dev.24 (2026-12-15) ships `fenwing-engine-1.4.0-dev.24.zip`: Gecko 142.0a1 cross-compiled to `aarch64-linux-ohos`, including `libxul.so`, `libgeckoview.so`, and `omni.ja`.
  - Its architecture is a single OHOS `nsWindow` / EGL surface with multiple `<browser>` elements in a GeckoView-style embedder, exposed to ArkTS through NAPI. The ArkTS shell implements tabs, address bar, downloads, and settings itself.
  - Its engine-level OHOS adaptation derives from the community project `ohos_gecko-opensource` (MPL-2.0).

## 2. Obstacles to compiling Zen Desktop directly

1. **Version gap:** current Zen is based on Firefox 162; the reusable OHOS patch set targets Gecko 142.0a1 (commit `5836a062726f715fda621338a17b51aff30d0a8c`). Rebasing a patch series covering more than a thousand files onto 162 is an independent, long-running engine porting effort.
2. **Desktop chrome host difference:** Zen's UI is XUL chrome inside a Firefox desktop window and depends on desktop browser window, tab-management, and preference infrastructure. Fenwing's OHOS embedder loads `chrome/geckoview/content/geckoview.xhtml` and drives web `<browser>` elements through a custom `TabManager`; it is not the Firefox desktop chrome host that Zen targets.
3. **Build and validation cost:** a full Gecko cross-build is on the order of 4–6 hours according to Fenwing's documentation and needs a dedicated toolchain. Its result is itself a single-process development preview. In an environment without a device or signing profile, such a rebuild could not be runtime-validated.
4. **Security baseline:** Gecko 142 is not the security baseline current Zen targets. Using 142 as a long-lived browser engine is not advisable; this preview is explicitly a runnable port prototype.

The project therefore does not compile Zen Desktop source directly. It builds on a real Gecko engine and Fenwing's already tested shell, recreates the Zen-identifying interactions in ArkTS, and keeps a clear upgrade path.

## 3. How this port maps features

| Zen capability | Zen upstream | This port |
|---|---|---|
| Vertical tab bar | Firefox chrome + `src/zen/tabs` | `ZenSidebar.ets`, a native ArkTS tab list |
| Workspaces | Zen workspace/session logic | `WorkspaceModel` + `WorkspaceStore` + `TabModel.workspaceId`; switching a workspace switches the Gecko browser session |
| Compact mode | Hide desktop chrome, reveal on hover | Hide sidebar and toolbar, reveal the sidebar from a left-edge hot zone or the Zen mark; simplified |
| New tab | Firefox newtab / Zen start page | Local `file://.../zen-newtab.html`, staged into the sandbox by EntryAbility |
| Address bar / toolbar | Firefox urlbar and browser toolbar | `ZenToolbar.ets`; reuses the Gecko navigation, download, and find bridges |
| Bookmarks/history/downloads/settings | Firefox / Zen panels | Reuse Fenwing's `BrowserDatabase`, `SettingsRepository`, and views |
| Split View / Glance / Zen Mods / Sync | Zen frontend + Firefox infrastructure | Not implemented; see README |

At the ArkTS layer, `about:newtab` remains the URL in the session model; it is mapped to the sandbox path only when sent to Gecko, and a local start-page URL reported by Gecko is mapped back to `about:newtab`. Session persistence and the address field therefore never expose the volatile sandbox path.

## 4. Possible paths to upstream parity

Short term (keeping the current engine):

1. Validate workspaces, session restore, compact mode, input methods, downloads, and media playback on a signed device.
2. Add core Zen interactions: pinned/essential tabs, tab groups, Split View, Glance thumbnails, workspace rename/delete, light theme, and accent colors.
3. Align `ZenToolbar` further with upstream tokens; add a floating toolbar in compact mode.
4. Move the interface state that can be driven by Gecko chrome into the engine, reducing ArkTS-side session tracking.

Long term (engine and upstream alignment):

1. Rebase `ohos_gecko-opensource` / Fenwing's OHOS patches onto Zen's current Firefox baseline; this requires solving `browser.xhtml` / desktop chrome hosting on OHOS windows.
2. Evaluate two routes: load Zen's frontend inside the engine, or keep the ArkTS shell and implement more Zen features natively. The latter suits HarmonyOS input, window, and system integration better but will fork from Zen's JS/CSS mod ecosystem.
3. Establish a security-update and Gecko-upgrade cadence, multi-process isolation, crash reporting, and a signed release pipeline.

## 5. References

- Zen Browser repository: <https://github.com/zen-browser/desktop>
- Zen 1.28b release: <https://github.com/zen-browser/desktop/releases/tag/1.28b>
- Zen docs, "Code Structure": <https://docs.zen-browser.app/contribute/desktop/code-structure-and-prefs>
- Fenwing repository and release: <https://github.com/qiorz/fenwing>, <https://github.com/qiorz/fenwing/releases/tag/v1.4.0-dev.24>
- ohos_gecko-opensource: <https://gitcode.com/OpenHarmonyPCDeveloper/ohos_gecko-opensource>
- Mozilla trademark policy: <https://www.mozilla.org/foundation/trademarks/policy/>

中文版：[UPSTREAM.zh-CN.md](UPSTREAM.zh-CN.md)
