#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KIT="${SDK_PROBE_OUT:-$ROOT/dist/SDKProbe}"
PROBE="$KIT/PhotoBooth SDK Probe.app/Contents/MacOS/SDKProbe"
[ -x "$PROBE" ] || { echo "Build first: bash scripts/build-sdk-probe.sh"; exit 3; }
WORK="$(mktemp -d /tmp/pba-sdk-probe-tests.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/Probe.app/Contents/MacOS"
cp "$PROBE" "$WORK/Probe.app/Contents/MacOS/SDKProbe"
BARE="$WORK/Probe.app/Contents/MacOS/SDKProbe"

expect_exit() {
    local expected="$1" label="$2"; shift 2
    local code=0
    "$BARE" "$@" > "$WORK/output.txt" 2>&1 || code=$?
    if [ "$code" -ne "$expected" ]; then
        echo "FAIL $label (exit $code, expected $expected)"
        cat "$WORK/output.txt"
        exit 1
    fi
    echo "PASS $label"
}

expect_exit 0 "offline selection, arguments and callbacks" --self-test
expect_exit 3 "no implicit SDK access"
expect_exit 3 "unknown argument refuses SDK access" --unknown
expect_exit 3 "connect requires model" --connect
expect_exit 3 "empty model refuses SDK access" --connect --model ""
expect_exit 3 "option-as-model refuses SDK access" --connect --model --scan
expect_exit 3 "scan cannot accept a connection target" --scan --model ILCE-6600
expect_exit 1 "explicit scan checks missing libraries before SDK load" --scan
expect_exit 1 "A6600 accepted without a supported-model allow-list" --connect --model ILCE-6600
expect_exit 1 "RX100 accepted without a supported-model allow-list" --connect --model DSC-RX100M7
if otool -L "$BARE" | grep -q 'libCr_\|libmonitor\|libusb'; then
    echo "FAIL probe links Sony libraries before opt-in"
    exit 1
fi
echo "PASS no linked Sony library dependency"
echo "ALL PASSED (offline; no SDK initialized and no camera touched)"