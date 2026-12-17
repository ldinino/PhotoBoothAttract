#!/bin/bash
ROOT="$(cd "$(dirname "$0")" && pwd)"
if ! command -v gphoto2 >/dev/null; then
    echo "Install the standalone gphoto2 diagnostic on this Mac before running the test."
    read -r -p "Press Return to close."
    exit 3
fi
if [ -d "$ROOT/../PhotoBoothAttract.xcodeproj" ]; then
    OUTPUT="$ROOT/../dist/GPhotoTransferTests"
else
    OUTPUT="$ROOT/results"
fi
/usr/bin/ruby "$ROOT/gphoto-transfer-test.rb" --output "$OUTPUT" "$@"
code=$?
echo ""
echo "Test exit: $code. PASS_TRANSFER_FILE_CHECKS means file checks passed, not full image decode or SD bypass."
read -r -p "Press Return to close."
exit "$code"