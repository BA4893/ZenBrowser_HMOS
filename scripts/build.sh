#!/usr/bin/env bash
# Build the Zen Browser HarmonyOS port (HAP + Gecko engine HSP).
#
# Requirements: HarmonyOS command-line tools / DevEco Studio SDK with API 26
# and a writable HOME for hvigor/ohpm caches. On DSHM PC the command-line tools
# live under /data/service/hnp and HOME may be read-only for dotfiles; the
# script then falls back to DSHM_SANDBOX_HOME, which already contains the caches.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVECO_HOME="${DEVECO_HOME:-/data/service/hnp/hmos-clt.org/hmos-clt_1.0.0}"
HVIGOR_JS="$DEVECO_HOME/hvigor/bin/hvigorw.js"
OHPM="$DEVECO_HOME/ohpm/bin/ohpm"

if [[ ! -f "$HVIGOR_JS" || ! -x "$OHPM" ]]; then
  echo "cannot find HarmonyOS command-line tools under $DEVECO_HOME" >&2
  echo "set DEVECO_HOME to the tools directory (or build from DevEco Studio)" >&2
  exit 1
fi

# hvigor/ohpm insist on writing caches under $HOME.  The DSHM user-visible
# Documents directory rejects creating dotfiles, so probe and fall back.
if ! ( : > "$HOME/.zen_hvigor_write_probe_$$" ) 2>/dev/null; then
  if [[ -n "${DSHM_SANDBOX_HOME:-}" && -d "${DSHM_SANDBOX_HOME:-}" ]] &&
    ( : > "$DSHM_SANDBOX_HOME/.zen_hvigor_write_probe_$$" ) 2>/dev/null; then
    rm -f "$DSHM_SANDBOX_HOME/.zen_hvigor_write_probe_$$"
    export HOME="$DSHM_SANDBOX_HOME"
  else
    export HOME="$ROOT/.build-home"
    mkdir -p "$HOME"
  fi
else
  rm -f "$HOME/.zen_hvigor_write_probe_$$"
fi

export USERPROFILE="$HOME"
export DEVECO_SDK_HOME="$DEVECO_HOME/sdk"
export OHOS_BASE_SDK_HOME="$DEVECO_SDK_HOME"
export PATH="$DEVECO_HOME/node/bin:$DEVECO_HOME/hvigor/bin:$DEVECO_HOME/ohpm/bin:$PATH"

if [[ ! -f "$ROOT/gecko/libs/arm64-v8a/libxul.so" ||
  ! -f "$ROOT/gecko/src/main/resources/rawfile/omni.ja" ||
  ! -f "$ROOT/gecko/src/main/libs/arm64-v8a/libmozjs.so" ]]; then
  echo "[1/3] stage Fenwing Gecko engine binaries"
  "$ROOT/scripts/stage-engine.sh"
fi

echo "[2/3] ohpm install --all"
(cd "$ROOT" && "$OHPM" install --all)

echo "[3/3] hvigor assembleHsp assembleHap"
(cd "$ROOT" && node "$HVIGOR_JS" assembleHsp assembleHap --no-daemon)

echo
echo "outputs:"
ls -lh "$ROOT/entry/build/default/outputs/default/"*.hap "$ROOT/gecko/build/default/outputs/default/"*.hsp 2>/dev/null ||
  true
