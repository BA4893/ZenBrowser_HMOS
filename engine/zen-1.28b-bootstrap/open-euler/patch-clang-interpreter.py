#!/usr/bin/env python3
"""Point copied OHOS clang/clang++ PT_INTERP at the short /tmp/ohos-ld.so loader.

The shared copy only: the original NDK under /data/service is never modified.
Usage: python3 patch-clang-interpreter.py /path/to/ohos-ndk/native
"""
import struct, sys
from pathlib import Path

NEW = b"/tmp/ohos-ld.so\0"
OLD = b"/lib/ld-musl-aarch64.so.1\0"

def patch(path: Path):
    with path.open("r+b") as f:
        hdr = f.read(4096)
        if hdr[:4] != b"\x7fELF" or hdr[4] != 2:
            raise SystemExit(f"not ELF64: {path}")
        phoff = struct.unpack_from("<Q", hdr, 32)[0]
        entsz = struct.unpack_from("<H", hdr, 54)[0]
        nph = struct.unpack_from("<H", hdr, 56)[0]
        for i in range(nph):
            o = phoff + i * entsz
            p_type, _, p_offset, _, _, p_filesz, _, _ = struct.unpack_from("<IIQQQQQQ", hdr, o)
            if p_type != 3:
                continue
            f.seek(p_offset)
            old = f.read(p_filesz)
            if old == NEW + b"\0" * (p_filesz - len(NEW)):
                print(f"already patched: {path}")
                return
            if not old.startswith(OLD) or len(NEW) > p_filesz:
                raise SystemExit(f"unexpected PT_INTERP in {path}: {old!r}")
            f.seek(p_offset)
            f.write(NEW + b"\0" * (p_filesz - len(NEW)))
            print(f"patched interpreter: {path}")
            return
        raise SystemExit(f"no PT_INTERP: {path}")

def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: patch-clang-interpreter.py <native-dir>")
    bindir = Path(sys.argv[1]) / "llvm" / "bin"
    for name in ("clang", "clang++"):
        patch(bindir / name)

if __name__ == "__main__":
    main()
