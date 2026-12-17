#!/bin/bash
set -uo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
PROBE="$ROOT/PhotoBooth SDK Probe.app/Contents/MacOS/SDKProbe"

tethering_active() {
    pgrep -f '(^|/)(Remote|Imaging Edge Desktop|PhotoBooth Assistant|PhotoBooth Attract|PhotoBoothAttract)( |$)' >/dev/null
}

if tethering_active; then
    echo "Close Imaging Edge Remote/Desktop and PhotoBooth Assistant before running this experiment."
    read -r -p "Press Return to close."
    exit 3
fi

echo "Sony SDK connection experiment - no shutter, settings or download commands"
echo "Connect only one test camera. Do not press its shutter during this run."
echo "If macOS blocks this ad-hoc test kit, stop and send the warning; do not bypass security."
echo "1: A6600 (ILCE-6600)"
echo "2: RX100 VII (DSC-RX100M7)"
echo "3: Enumerate only; do not connect"
read -r -p "Choose 1, 2 or 3: " choice
case "$choice" in
    1) model="ILCE-6600"; arguments=(--connect --model "$model") ;;
    2) model="DSC-RX100M7"; arguments=(--connect --model "$model") ;;
    3) model="scan"; arguments=(--scan) ;;
    *) echo "Cancelled; no SDK loaded."; exit 3 ;;
esac
read -r -p "Type PROBE to authorize SDK access with tethering apps closed: " confirmation
[ "$confirmation" = PROBE ] || { echo "Cancelled; no SDK loaded."; exit 3; }
[ -x "$PROBE" ] || { echo "Probe executable is missing."; exit 3; }
if tethering_active; then
    echo "A tether/event app started while confirming; no SDK loaded. Close it and retry."
    exit 3
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/pba-sdk-probe-run.XXXXXX")" || exit 3
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/home" "$WORK/tmp" "$ROOT/reports" || exit 3
REPORT="$ROOT/reports/sdk-${model}-$(date +%Y%m%d-%H%M%S).txt"
{
    echo "Hardware: $(sysctl -n hw.model)"
    echo "OS: $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
    echo "Architecture: $(uname -m)"
    echo "Requested model: $model"
} > "$REPORT" || { echo "Cannot write a report; no SDK loaded."; exit 3; }
cd "$WORK" || exit 3
HOME="$WORK/home" CFFIXED_USER_HOME="$WORK/home" TMPDIR="$WORK/tmp/" "$PROBE" "${arguments[@]}" 2>&1 | tee -a "$REPORT"
pipeline_codes=("${PIPESTATUS[@]}")
code=${pipeline_codes[0]}
if [ "${pipeline_codes[1]}" -ne 0 ]; then code=3; echo "Report writing failed."; fi
printf '\nProbe exit code: %s\n' "$code" | tee -a "$REPORT"
echo "Report: $REPORT"
echo "0 = scan/session completed; 1 = SDK failure; 2 = missing/ambiguous model; 3 = not started; 124 = deadline."
echo "Scan success does not establish a camera session or image transfer."
echo "Remove any unexpected serials or personal paths from reports before sharing."
read -r -p "Press Return to close."
exit "$code"