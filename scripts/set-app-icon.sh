#!/bin/bash
# Fills the AppIcon slot from one square PNG (at least 1024x1024).
# Usage: scripts/set-app-icon.sh path/to/icon.png [path/to/AppIcon.appiconset]
set -euo pipefail

SOURCE="${1:?Usage: $0 path/to/icon-1024.png [appiconset dir]}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SET="${2:-$ROOT/Translator/Resources/Assets.xcassets/AppIcon.appiconset}"

[ -f "$SOURCE" ] || { echo "File not found: $SOURCE" >&2; exit 1; }
[ -d "$SET" ] || { echo "Not a directory: $SET" >&2; exit 1; }

WIDTH="$(sips -g pixelWidth "$SOURCE" | awk '/pixelWidth/ {print $2}')"
HEIGHT="$(sips -g pixelHeight "$SOURCE" | awk '/pixelHeight/ {print $2}')"
if [ "$WIDTH" != "$HEIGHT" ] || [ "$WIDTH" -lt 1024 ]; then
    echo "The icon must be square and at least 1024x1024 (got ${WIDTH}x${HEIGHT})." >&2
    exit 1
fi

IMAGES=""
for SIZE in 16 32 128 256 512; do
    for SCALE in 1 2; do
        PIXELS=$((SIZE * SCALE))
        if [ "$SCALE" = 1 ]; then NAME="icon_${SIZE}x${SIZE}.png"; else NAME="icon_${SIZE}x${SIZE}@2x.png"; fi
        sips -s format png -z "$PIXELS" "$PIXELS" "$SOURCE" --out "$SET/$NAME" >/dev/null
        IMAGES="$IMAGES    { \"filename\" : \"$NAME\", \"idiom\" : \"mac\", \"scale\" : \"${SCALE}x\", \"size\" : \"${SIZE}x${SIZE}\" },
"
    done
done

IMAGES="${IMAGES%,
}"
cat > "$SET/Contents.json" <<JSON
{
  "images" : [
$IMAGES
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
JSON
echo "AppIcon updated in $SET"
