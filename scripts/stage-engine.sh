#!/usr/bin/env bash
# Stage the Fenwing Gecko 142 engine binaries for this HarmonyOS port.
#
# The engine is intentionally not tracked in source control. This script
# downloads the exact Fenwing v1.4.0-dev.24 release asset (or uses a local copy
# via ZEN_ENGINE_ZIP), verifies its SHA-256, and installs the libraries and
# omni.ja where the gecko HSP and native CMake build expect them.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="v1.4.0-dev.24"
ASSET="fenwing-engine-${VERSION}.zip"
URL="https://github.com/qiorz/fenwing/releases/download/${VERSION}/${ASSET}"
EXPECTED_SHA256="42e6dc57b6e370968948aaa2160f296087b850e3aeb7ec0126270df0c11b4ae6"
CACHE_DIR="${ZEN_ENGINE_CACHE_DIR:-$ROOT/.build/engine}"
ZIP="${ZEN_ENGINE_ZIP:-$CACHE_DIR/$ASSET}"

mkdir -p "$CACHE_DIR"
if [[ ! -f "$ZIP" ]]; then
  echo "downloading $URL"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 2 -o "$ZIP" "$URL"
  elif command -v wget >/dev/null 2>&1; then
    wget -O "$ZIP" "$URL"
  else
    echo "need curl or wget to download the engine asset" >&2
    exit 1
  fi
fi

ACTUAL_SHA256="$(sha256sum "$ZIP" | awk '{print $1}')"
if [[ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]]; then
  echo "engine archive checksum mismatch" >&2
  echo " expected: $EXPECTED_SHA256" >&2
  echo " actual:   $ACTUAL_SHA256" >&2
  exit 1
fi
echo "verified $ASSET ($ACTUAL_SHA256)"

if ! command -v unzip >/dev/null 2>&1; then
  echo "need unzip to extract the engine asset" >&2
  exit 1
fi

EXTRACTED="$CACHE_DIR/extracted-${VERSION}"
rm -rf "$EXTRACTED"
mkdir -p "$EXTRACTED"
unzip -qo "$ZIP" -d "$EXTRACTED"

PKG="$EXTRACTED/gecko"
[[ -d "$PKG/libs/arm64-v8a" && -f "$PKG/src/main/resources/rawfile/omni.ja" ]] || {
  echo "unexpected engine archive layout under $PKG" >&2
  exit 1
}

mkdir -p "$ROOT/gecko/libs/arm64-v8a"
mkdir -p "$ROOT/gecko/src/main/libs/arm64-v8a"
mkdir -p "$ROOT/gecko/src/main/resources/rawfile"
cp -f "$PKG"/libs/arm64-v8a/* "$ROOT/gecko/libs/arm64-v8a/"
cp -Rf "$PKG"/src/main/libs/arm64-v8a/* "$ROOT/gecko/src/main/libs/arm64-v8a/"
cp -f "$ROOT/gecko/libs/arm64-v8a/libxul.so" "$ROOT/gecko/src/main/libs/arm64-v8a/libxul.so"
cp -f "$PKG/src/main/resources/rawfile/omni.ja" "$ROOT/gecko/src/main/resources/rawfile/omni.ja"

echo "engine staged under $ROOT/gecko (libs, link libraries, omni.ja)"
