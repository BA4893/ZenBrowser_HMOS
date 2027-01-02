#!/bin/sh
# Run: . /path/to/.build/ohos-ndk/harmony-musl/ohos-env.sh
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=$(CDPATH= cd -- "$HERE/../native" && pwd)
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
