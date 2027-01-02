#!/bin/sh
# Run: . /path/to/.build/ohos-ndk/harmony-musl/ohos-env.sh
# When sourced, $0 is the shell (bash), so resolve the script's own path.
if [ -n "${BASH_SOURCE:-}" ]; then
  _ohos_env_src="${BASH_SOURCE[0]}"
else
  _ohos_env_src="$0"
fi
HERE=$(CDPATH= cd -- "$(dirname -- "$_ohos_env_src")" && pwd)
BASE=$(CDPATH= cd -- "$HERE/../native" && pwd)
unset _ohos_env_src
export OHOS_NDK_HOME="$BASE"
export CC="$HERE/clang-ohos"
export CXX="$HERE/clang++-ohos"
export AR="$HERE/llvm-ar-ohos"
export RANLIB="$HERE/llvm-ranlib-ohos"
export LD="$HERE/ld.lld-ohos"
export NM="$HERE/llvm-nm-ohos"
export OBJCOPY="$HERE/llvm-objcopy-ohos"
export OBJDUMP="$HERE/llvm-objdump-ohos"
export STRIP="$HERE/llvm-strip-ohos"
export READELF="$HERE/llvm-readelf-ohos"
export CFLAGS="--sysroot=$BASE/sysroot"
export CXXFLAGS="--sysroot=$BASE/sysroot"
export LDFLAGS="--sysroot=$BASE/sysroot"

export LD_LIBRARY_PATH="$HERE:$BASE/llvm/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
