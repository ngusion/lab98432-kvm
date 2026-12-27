#!/bin/bash
# CVE-2026-98432 lab driver — KVM variant (needs /dev/kvm)
# Usage: run.sh <ver> <phase> <tag> [timeout_sec]
set -uo pipefail
VER="${1:?ver}"; PHASE="${2:-all}"; TAG="${3:-run}"; TIMEOUT="${4:-900}"
HERE="$(cd "$(dirname "$0")" && pwd)"
KERN="$HERE/out/bzImage-$VER"
[ -f "$KERN" ] || { echo "missing $KERN"; exit 1; }
[ -f "$HERE/out/rootfs.cpio.gz" ] || { echo "missing rootfs"; exit 1; }
mkdir -p "$HERE/evidence"
LOG="$HERE/evidence/${TAG}-$(date +%Y%m%d-%H%M%S).log"

echo "[run] kernel=$KERN phase=$PHASE log=$LOG"
set +e
timeout "$TIMEOUT" qemu-system-x86_64 \
    -enable-kvm -cpu host -smp 4 -m 2G \
    -kernel "$KERN" -initrd "$HERE/out/rootfs.cpio.gz" \
    -append "console=ttyS0 lab_phase=$PHASE kasan_multi_shot panic_on_oops=0" \
    -nographic -monitor none -no-reboot -net none 2>&1 | tee "$LOG"
rc=$?
set -e
echo "[run] qemu rc=$rc"
if grep -q 'BUG: KASAN:' "$LOG"; then
    echo "RESULT[$TAG]: UAF REPRODUCED (KASAN report in $LOG)"
    exit 0
fi
echo "RESULT[$TAG]: no KASAN report (see $LOG)"
exit 1
