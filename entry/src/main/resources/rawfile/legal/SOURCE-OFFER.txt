# 对应源码获取说明（SOURCE OFFER）

本工程（Zen Browser for HarmonyOS，社区移植预览）按 **Mozilla Public License 2.0**
发布自身源码。它包含以下 MPL-2.0 与 LGPL-2.1-or-later / BSD 组件，对应源码获取方式如下。

## 1. 本工程源码

- 位置：本仓库的 `entry/`（ArkTS Zen 外壳）、`gecko/src/`（NAPI 门面与桥声明）、
  `scripts/`、`docs/` 等目录。
- 许可：MPL-2.0，全文见 `LICENSE` / `docs/LICENSE-MPL-2.0.txt`。
- 本工程修改或新增的重要文件：`entry/src/main/ets/pages/BrowserPage.ets`、
  `entry/src/main/ets/components/ZenSidebar.ets`、`gecko` 外壳相关文件、`zen-newtab.html`。
  Fenwing 的原始 ArkTS 外壳、数据库、视图与 NAPI 桥也在本仓库内，按 MPL-2.0 再分发。

## 2. Gecko 引擎（MPL-2.0）

本工程分发的引擎二进制（`gecko/libs/arm64-v8a/*.so`、`gecko/src/main/resources/rawfile/omni.ja`）
来自 **Fenwing v1.4.0-dev.24** 的发布附件：

- 附件：`fenwing-engine-1.4.0-dev.24.zip`
- SHA-256：`42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6`
- 发布页：<https://github.com/qiorz/fenwing/releases/tag/v1.4.0-dev.24>

其上游与构建来源：

- mozilla-central 修订：`5836a062726f715fda621338a17b51aff30d0a8c`（Gecko 142.0a1，2025-07-08）；
- 本工程附带该构建使用的完整 OHOS 移植补丁：
  `engine/patches/firefox-ohos-gecko-5836a06272.patch`；
- 构建参数与步骤：`engine/mozconfig`、`engine/README.md`；
- 补丁来源与增量记录：`engine/PROVENANCE.md`；
- Fenwing 上游的 SOURCE OFFER：`docs/FENWING-SOURCE-OFFER.md`；
- 社区蓝本：<https://gitcode.com/OpenHarmonyPCDeveloper/ohos_gecko-opensource>（MPL-2.0）。

获取完整 Gecko 源码的方法：检出上述 mozilla-central 修订，应用本工程 `engine/` 中的补丁，
按 `engine/README.md` 在 OHOS SDK / NDK 工具链上构建；或者向 Fenwing 上游索取其对应源码。
补丁对应的基线提交公开可得，因此使用本工程补丁即可复现引擎的修改部分。

## 3. 其他 MPL-2.0 / LGPL / BSD 组件

| 组件 | 二进制 | 许可 | 源码 |
|---|---|---|---|
| NSS | libnss3.so、libssl3.so、libsmime3.so、libnssutil3.so 等 | MPL-2.0 | mozilla-central 上述修订 |
| NSPR | libnspr4.so、libplc4.so、libplds4.so | MPL-2.0 | mozilla-central 上述修订 |
| SpiderMonkey | libmozjs-142a1.so / libmozjs.so | MPL-2.0 | mozilla-central 上述修订 |
| gkcodecs | libgkcodecs.so | MPL-2.0 | mozilla-central 上述修订 |
| FFmpeg | libmozavcodec.so、libmozavutil.so | LGPL-2.1-or-later | <https://ffmpeg.org>，随 Gecko `media/ffvpx` 构建 |
| libvpx | liblgpllibs.so | BSD-3-Clause | <https://chromium.googlesource.com/webm/libvpx> |
| SQLite | libmozsqlite3.so | Public Domain | mozilla-central 上述修订 |
| zlib | libz.so | zlib License | mozilla-central 上述修订 |

FFmpeg / libvpx 以动态库方式链接，未修改源码；可替换动态库并按 LGPL 要求重新链接。
完整第三方清单见 [docs/THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。

## 4. 本工程未包含的内容

- 本工程不包含 Zen Browser 桌面版源码树；仅参考其公开产品设计与主题色值。
- 本工程不包含 mozilla-central 完整源码树，只包含 OHOS 移植补丁与构建配置。
- 本工程不包含任何签名证书、AGC profile 或 HarmonyOS SDK。

## 5. 再分发注意

如果你再分发本工程的 HAP/HSP 或源码，请保留本说明、LICENSE、NOTICE 以及
`docs/THIRD-PARTY-NOTICES.md`。MPL-2.0 要求对修改过的 MPL 文件公开源码；
LGPL-2.1+ 组件要求保留可重新链接能力并提供对应源码获取方式。
