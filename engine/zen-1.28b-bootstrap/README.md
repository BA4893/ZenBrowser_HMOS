# Zen 1.28b / Firefox 162.0.2 — OHOS build-host bootstrap

This directory contains the reproducible Linux build-host inputs for the native
HarmonyOS desktop rewrite. It does not yet contain a working OHOS desktop build:
the `widget/ohos` / desktop-chrome port is a separate engine task.

## Source options

**Option A — official pre-patched 1.28b source archive (used here):**

```bash
mkdir -p .build/zen-1.28b-src
gh release download 1.28b --repo zen-browser/desktop \
  --pattern zen.source.tar.zst --dir .build/zen-1.28b-src
# On a host with zstd:
tar --zstd -xf .build/zen-1.28b-src/zen.source.tar.zst -C .build/zen-1.28b-src
```

**Option B — wrapper repository + Firefox source / Zen patches:**

```bash
git clone --branch 1.28b --depth 1 https://github.com/zen-browser/desktop.git zen-1.28b
cd zen-1.28b
npm install
npm run init
```

## Linux build container

Build the image on an **x86_64 Linux host** (not on the HarmonyOS device):

```bash
docker build -t zen-ohos-builder engine/zen-1.28b-bootstrap
```

Run with the Zen source and OpenHarmony NDK mounted. The SDK path must be the
SDK root whose child is `native/` (the local SDK's `.../openharmony/` directory):

```bash
docker run -it --rm \
  -v "$PWD/.build/zen-1.28b-src/<extracted-source>:/workspace/zen" \
  -v "/path/to/ohos-sdk:/opt/ohos-sdk" \
  -v "$PWD/engine/zen-1.28b-bootstrap:/workspace/bootstrap:ro" \
  zen-ohos-builder
```

Inside the container:

```bash
cp /workspace/bootstrap/mozconfig /workspace/zen/mozconfig
cd /workspace/zen

# Check the target toolchain before configuring.
$CC --version
$CXX --version
$AR --version

./mach configure
./mach build
```

The source tree may take 4–6 hours or more to compile. Do not add the OHOS
widget/chrome patches until a clean configuration is verified.

## Known blockers in this workspace

- Docker is not available on the HarmonyOS device (`docker: command not found`).
- No Linux/WSL host is mounted (no `/mnt/wsl`, no Remote Host registered).
- The device has 31 GB RAM (the recommended build host has 64 GB).
- The Zen source archive can be downloaded/extracted for inspection here, but
  `libxul` cannot be cross-compiled on this device without a Linux build host.

## Target decisions

- Target triple: `aarch64-unknown-linux-ohos`
- API: 26, 2-in-1 only
- Graphics path to port first: EGL / OpenGL ES 3
- Desktop frontend: Zen/Firefox 162 `browser` chrome, not the GeckoView mobile shell.

## Bootstrap status (2027-01-02)

- Official asset: `zen-browser/desktop` release **1.28b**, `zen.source.tar.zst`
  (1,089,764,289 bytes, official GitHub digest
  `sha256:6063b21ca6abb3e8ef986ddd30300f9d487be264b5646d0fb24658bebaf89af0`).
- Download verified locally with SHA-256 exactly matching the release digest.
- Archive decompressed to a 4.1 GB tar and extracted to `.build/zen-1.28b-src/tree`
  (≈5.1 GB, Firefox/Zen source root directly — no repo present).
- Confirmed `browser/config/version.txt` and `version_display.txt` are **162.0.2**;
  `zen/` exists with the Zen frontend files (boosts, spaces, tokens, urlbar, share,
  theme etc.), plus `browser/`, `widget/`, `gfx/`, `dom/`, `layout/`, `mobile/`.
- `sourcestamp.txt` names `mozilla-release` revision
  `b9752a64d66f3a56ba7c6ae2811da23650f41a50` (timestamp 20261218144139).
- HarmonyOS NDK probe: `aarch64-unknown-linux-ohos-clang` (clang 15.0.4) compiled a
  trivial sysroot C file to an ELF64 ARM64 relocatable object. This verifies the
  compiler/target, not a Gecko build.

**Not completed here:** Docker is absent on this HarmonyOS device
(`docker: command not found`), no Remote Host is registered
(`REMOTE_DISCOVERY_FAILED`), and no Linux filesystem is mounted at `/mnt`.
Therefore the Docker image and a real Gecko `mach build` were not run. The image,
mozconfig and host instructions above are ready for the x86_64 Linux host.

## Fusion Development Engine (openEuler 24.03, aarch64) — live findings

The HarmonyOS-hosted NDK clang is an **OHOS-musl** ELF (`interpreters:
/lib/ld-musl-aarch64.so.1`, NEEDED libc.so). It is not a glibc Linux-hosted toolchain.
The local SDK's aarch64 clang also cannot run in an x86_64 container. If using the
Fusion Development Engine VM (also aarch64), the VM's older musl loader reports
`mallinfo2` and `arc4random` relocation errors for the NDK binaries.

Workaround used and verified (`clang --version` and `clang++ --version`) in the
Fusion VM: copy the device's HarmonyOS musl loader/libc alongside the shared NDK
and invoke clang through that loader. The shared local copies live at
`.build/ohos-ndk/harmony-musl/`:

- `ld-musl-aarch64.so.1` and `libc.so` (from the device's `/lib` and `/system/lib64`)
- `clang-ohos`, `clang++-ohos`, `ld.lld-ohos`, `llvm-ar-ohos`, `llvm-ranlib-ohos`,
  `llvm-nm-ohos`, `llvm-objcopy-ohos`, `llvm-objdump-ohos`, `llvm-strip-ohos`,
  `llvm-readelf-ohos`, and `ohos-env.sh` (text copies in `open-euler/` here).

Inside the openEuler VM:

```bash
ND=/mnt/linux_share/storage/Users/currentUser/Documents/DevEcoStudioProjects/ZenBrowser/.build/ohos-ndk
. "$ND/harmony-musl/ohos-env.sh"
$CC --version
$CXX --version
```

`ohos-env.sh` exports CC/CXX/AR/RANLIB/LD and tool paths to the wrappers; the clang
wrappers also pass `--ld-path=.../ld.lld-ohos` so sub-invoked linking uses the musl
loader. Do NOT call `native/llvm/bin/aarch64-unknown-linux-ohos-clang` directly in
openEuler.

The Fusion VM at the time of testing reported `uname -m` = `aarch64`, `nproc` = 4,
`free -h` = 3.8GiB total (3.3GiB available), and `command -v docker` empty. Raise
the VM memory in System console before any Gecko build; 3.8GB is not enough.

Vanilla Zen 1.28b / Firefox 162 does not contain an `ohos` target in its build
configuration yet. Once the toolchain configure stage is reached, expect
`--target=aarch64-unknown-linux-ohos` to fail until the OHOS build-system and
widget/ohos patches are ported from Fenwing's Gecko 142 series.
