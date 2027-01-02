#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/ohos-env.sh"
echo "CC=$CC"
echo "CXX=$CXX"
echo "LD=$LD"
"$CC" --version
cat > /tmp/ohos_probe.c <<'PROBE'
int main(void) { return 0; }
PROBE
"$CC" /tmp/ohos_probe.c -o /tmp/ohos_probe
ls -l /tmp/ohos_probe
echo "PROBE_OK"
