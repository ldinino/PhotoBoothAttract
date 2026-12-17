#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVE="${SDK_ARCHIVE:-$HOME/Downloads/CrSDK_v2.02.00_20260610a_Mac/SimpleCli.zip}"
OUT="${SDK_PROBE_OUT:-$ROOT/dist/SDKProbe}"
WORK="$(mktemp -d /tmp/pba-sdk-probe-build.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

[ -f "$ARCHIVE" ] || { echo "Set SDK_ARCHIVE to the Sony 2.02.00 SimpleCli.zip."; exit 3; }
[ ! -e "$OUT" ] || { echo "Output already exists; choose a new SDK_PROBE_OUT to preserve it."; exit 3; }
unzip -q "$ARCHIVE" 'app/CRSDK/*' \
    external/crsdk/libCr_Core.dylib external/crsdk/libmonitor_protocol.dylib \
    external/crsdk/libmonitor_protocol_pf.dylib external/crsdk/CrAdapter/libusb-1.0.0.dylib \
    external/crsdk/CrAdapter/libCr_PTP_USB.dylib -d "$WORK/sdk"

REV="$(git -C "$ROOT" rev-parse --short HEAD)"
if [ -n "$(git -C "$ROOT" status --porcelain -- scripts/sdk-probe scripts/build-sdk-probe.sh)" ]; then
    REV="$REV+local-changes"
fi
for arch in arm64 x86_64; do
    xcrun clang++ -std=c++17 -O2 -target "$arch-apple-macos15.7" -Wall -Wextra -Werror \
        -isystem "$WORK/sdk/app/CRSDK" "-DSDK_PROBE_REVISION=\"$REV\"" \
        "$ROOT/scripts/sdk-probe/main.cpp" -o "$WORK/probe-$arch"
done

KIT="$WORK/SDKProbe"
APP="$KIT/PhotoBooth SDK Probe.app"
FRAMEWORKS="$APP/Contents/Frameworks"
mkdir -p "$APP/Contents/MacOS" "$FRAMEWORKS/CrAdapter"
lipo -create "$WORK/probe-arm64" "$WORK/probe-x86_64" -output "$APP/Contents/MacOS/SDKProbe"
cp "$ROOT/scripts/sdk-probe/Info.plist" "$APP/Contents/Info.plist"
for name in libCr_Core.dylib libmonitor_protocol.dylib libmonitor_protocol_pf.dylib; do
    cp "$WORK/sdk/external/crsdk/$name" "$FRAMEWORKS/"
    codesign --force --sign - "$FRAMEWORKS/$name"
done
for name in libusb-1.0.0.dylib libCr_PTP_USB.dylib; do
    cp "$WORK/sdk/external/crsdk/CrAdapter/$name" "$FRAMEWORKS/CrAdapter/"
    codesign --force --sign - "$FRAMEWORKS/CrAdapter/$name"
done
codesign --force --sign - "$APP"
cp "$ROOT/scripts/sdk-probe/run-probe.command" "$KIT/run-probe.command"
chmod +x "$KIT/run-probe.command"
codesign --verify --deep --strict "$APP"
[ ! -e "$OUT" ] || { echo "Output appeared during build; refusing to replace it."; exit 3; }
mkdir -p "$(dirname "$OUT")"
mv "$KIT" "$OUT"
echo "Built experimental, ad-hoc-signed SDK probe: $OUT"
lipo -archs "$OUT/PhotoBooth SDK Probe.app/Contents/MacOS/SDKProbe"