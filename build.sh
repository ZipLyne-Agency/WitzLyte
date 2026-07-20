#!/usr/bin/env bash
# Builds Witz Lyte.app (universal: arm64 + x86_64) with Sparkle embedded.
#
#   ./build.sh                  ad-hoc signed local build
#   SIGN_IDENTITY="Developer ID Application: …" ./build.sh   distribution signing
#
# CI stamps CFBundleShortVersionString/CFBundleVersion before calling this.
set -euo pipefail
cd "$(dirname "$0")"

SIGN_IDENTITY="${SIGN_IDENTITY:--}"

echo "→ Building Witz Lyte (release, universal)..."
swift build -c release --arch arm64 --arch x86_64

PRODUCTS=".build/apple/Products/Release"
APP="dist/Witz Lyte.app"
rm -rf dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"

cp "$PRODUCTS/WitzLyte" "$APP/Contents/MacOS/WitzLyte"
cp Resources/Info.plist "$APP/Contents/Info.plist"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

echo "→ Embedding Sparkle.framework..."
cp -R "$PRODUCTS/Sparkle.framework" "$APP/Contents/Frameworks/"
# strip headers/modules — not needed at runtime, and they bloat + complicate signing
rm -rf "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/Headers" \
       "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/PrivateHeaders" \
       "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/Modules" \
       "$APP/Contents/Frameworks/Sparkle.framework/Headers" \
       "$APP/Contents/Frameworks/Sparkle.framework/PrivateHeaders" \
       "$APP/Contents/Frameworks/Sparkle.framework/Modules" 2>/dev/null || true
install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP/Contents/MacOS/WitzLyte"

echo "→ Signing (identity: ${SIGN_IDENTITY})..."
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
if [ "$SIGN_IDENTITY" = "-" ]; then
    codesign --force --deep --sign - "$APP"
else
    # Sparkle's documented signing order: nested services first, then the
    # framework, then the app — all with hardened runtime + timestamp.
    codesign -f -o runtime --timestamp -s "$SIGN_IDENTITY" \
        "$SPARKLE/Versions/B/XPCServices/Installer.xpc"
    codesign -f -o runtime --timestamp --preserve-metadata=entitlements -s "$SIGN_IDENTITY" \
        "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
    codesign -f -o runtime --timestamp -s "$SIGN_IDENTITY" \
        "$SPARKLE/Versions/B/Autoupdate"
    codesign -f -o runtime --timestamp -s "$SIGN_IDENTITY" \
        "$SPARKLE/Versions/B/Updater.app"
    codesign -f -o runtime --timestamp -s "$SIGN_IDENTITY" "$SPARKLE"
    codesign -f -o runtime --timestamp -s "$SIGN_IDENTITY" "$APP"
    codesign --verify --strict --deep "$APP"
fi

echo ""
echo "✅ Built: $APP"
echo "   Run:     open \"$APP\""
echo "   Install: mv \"$APP\" /Applications/"
