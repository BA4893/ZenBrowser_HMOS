# Source Offer (English summary)

This project (Zen Browser for HarmonyOS, community port preview) releases its
own source under **Mozilla Public License 2.0**. It includes MPL-2.0 and
LGPL-2.1-or-later / BSD components, with source availability as follows.

## 1. This project's source

- Location: `entry/` (ArkTS Zen shell), `gecko/src/` (NAPI facade and bridge
  declarations), `scripts/`, `docs/`, and related directories in this
  repository.
- License: MPL-2.0; see `LICENSE` and `docs/LICENSE-MPL-2.0.txt`.
- Important added/modified files: `entry/src/main/ets/pages/BrowserPage.ets`,
  `entry/src/main/ets/components/ZenSidebar.ets`, the staged local start page,
  and related shell changes. Fenwing's original ArkTS shell, database, views,
  and NAPI bridge are also redistributed in this repository under MPL-2.0.

## 2. Gecko engine (MPL-2.0)

The engine binaries in this project (`gecko/libs/arm64-v8a/*.so` and
`gecko/src/main/resources/rawfile/omni.ja`) come from the Fenwing
v1.4.0-dev.24 release asset:

- Asset: `fenwing-engine-1.4.0-dev.24.zip`
- SHA-256: `42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6`
- Release: <https://github.com/qiorz/fenwing/releases/tag/v1.4.0-dev.24>

Upstream and build provenance:

- mozilla-central revision `5836a062726f715fda621338a17b51aff30d0a8c`
  (Gecko 142.0a1, 2025-07-08);
- the complete OHOS port patch used for this build:
  `engine/patches/firefox-ohos-gecko-5836a06272.patch`;
- build configuration and steps: `engine/mozconfig`, `engine/README.md`;
- patch sources and incremental history: `engine/PROVENANCE.md`;
- Fenwing's own source offer: `docs/FENWING-SOURCE-OFFER.md`;
- community basis: <https://gitcode.com/OpenHarmonyPCDeveloper/ohos_gecko-opensource>
  (MPL-2.0).

To obtain the complete Gecko source: check out the mozilla-central revision
above, apply the patch in `engine/`, and build with the OHOS SDK / NDK toolchain
as described in `engine/README.md`; or request the corresponding source from
Fenwing upstream. The baseline commit is public and the patch reproduces the
engine-side modifications.

## 3. Other MPL-2.0 / LGPL / BSD components

| Component | Binary | License | Source |
|---|---|---|---|
| NSS | libnss3.so, libssl3.so, libsmime3.so, libnssutil3.so, etc. | MPL-2.0 | mozilla-central revision above |
| NSPR | libnspr4.so, libplc4.so, libplds4.so | MPL-2.0 | mozilla-central revision above |
| SpiderMonkey | libmozjs-142a1.so / libmozjs.so | MPL-2.0 | mozilla-central revision above |
| gkcodecs | libgkcodecs.so | MPL-2.0 | mozilla-central revision above |
| FFmpeg | libmozavcodec.so, libmozavutil.so | LGPL-2.1-or-later | <https://ffmpeg.org>, built via Gecko `media/ffvpx` |
| libvpx | liblgpllibs.so | BSD-3-Clause | <https://chromium.googlesource.com/webm/libvpx> |
| SQLite | libmozsqlite3.so | Public Domain | mozilla-central revision above |
| zlib | libz.so | zlib License | mozilla-central revision above |

FFmpeg and libvpx are dynamically linked and unmodified; the dynamic libraries
can be replaced and relinked as required by the LGPL. The full third-party list
is in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## 4. Not included

- No Zen Browser desktop source tree (only public product design and theme
  values are referenced).
- No complete mozilla-central tree (only the OHOS port patch and build config).
- No signing certificates, AGC profiles, or HarmonyOS SDK.

## 5. Redistribution notes

If you redistribute this project's HAP/HSP or source, keep this offer, LICENSE,
NOTICE, and `docs/THIRD-PARTY-NOTICES.md`. MPL-2.0 requires source for modified
MPL files; LGPL-2.1+ components require preserved relinking ability and a source
offer.

The primary Chinese version with the same facts is [SOURCE-OFFER.md](SOURCE-OFFER.md).
