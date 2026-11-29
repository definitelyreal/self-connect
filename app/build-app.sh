#!/bin/bash
# Builds "Mac Self Connect.app" from the readable source next to this script.
#
#   bash app/build-app.sh                 -> build/Mac Self Connect.app (signed for this Mac only)
#   bash app/build-app.sh --install       -> same, then copied into /Applications
#                                            (or ~/Applications if /Applications isn't writable)
#   SIGN_ID="Developer ID Application: ..." bash app/build-app.sh
#                                         -> signed for download (then notarize it)
#
# If app/icon.png exists (square, 1024 x 1024 or larger), it becomes the app icon.

set -euo pipefail
cd "$(dirname "$0")/.."

SRC="app/Mac Self Connect.applescript"
OUT="build/Mac Self Connect.app"
BUNDLE_ID="io.github.mikemorgenstern.selfconnect"
VERSION="1.0"

rm -rf "$OUT"; mkdir -p build

# Optional: a different first port, used only for testing on a Mac that already has 5901 in use.
if [ -n "${FIRST_PORT:-}" ]; then
  sed "s/^property firstPort : 5901/property firstPort : ${FIRST_PORT}/" "$SRC" > build/source.applescript
  SRC=build/source.applescript
fi

osacompile -s -o "$OUT" "$SRC"                      # -s: stays open while Screen Sharing is in use
cp app/relay.plist "$OUT/Contents/Resources/relay.plist"

P="$OUT/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$P"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$P"
plutil -replace CFBundleVersion -string "$VERSION" "$P"

if [ -f app/icon.png ]; then
  SET=build/icon.iconset; rm -rf "$SET"; mkdir -p "$SET"
  for s in 16 32 128 256 512; do
    sips -z $s $s app/icon.png --out "$SET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) app/icon.png --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$SET" -o "$OUT/Contents/Resources/applet.icns"
  rm -rf "$SET"
  # Newer macOS prefers the default icon in Assets.car; drop it so applet.icns is used.
  rm -f "$OUT/Contents/Resources/Assets.car"
  plutil -remove CFBundleIconName "$P" 2>/dev/null || true
fi

if [ -n "${SIGN_ID:-}" ]; then
  # SIGN_KEYCHAIN (optional): sign from a separate keychain that isn't in your keychain list.
  codesign --force --deep --options runtime --timestamp ${SIGN_KEYCHAIN:+--keychain "$SIGN_KEYCHAIN"} --sign "$SIGN_ID" "$OUT"
else
  codesign --force --deep --sign - "$OUT"
fi
codesign --verify --deep --strict "$OUT"
rm -f build/source.applescript
echo "Built: $OUT"

if [ "${1:-}" = "--install" ]; then
  DEST="${DEST:-/Applications}"
  [ -w "$DEST" ] || DEST="$HOME/Applications"
  mkdir -p "$DEST"
  rm -rf "$DEST/Mac Self Connect.app"
  cp -R "$OUT" "$DEST/"
  echo "Installed: $DEST/Mac Self Connect.app"
  echo "Open it from Applications or Spotlight. To remove it, drag it to the Trash."
fi
