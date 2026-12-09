#!/usr/bin/env bash
# Usage: ./scripts/build.sh [--install | --release]
#   --release builds a universal (Apple silicon + Intel) app and zips it for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."

# With Command Line Tools only, the default SDK can be newer than the Swift compiler:
# fall back to the newest compatible SDK.
if [[ -z "${SDKROOT:-}" ]] && ! echo 'import Foundation' | swiftc -typecheck - >/dev/null 2>&1; then
  for sdk in $(ls -d "$(dirname "$(xcrun --show-sdk-path)")"/MacOSX[0-9]*.sdk 2>/dev/null | sort -rV); do
    if echo 'import Foundation' | SDKROOT="$sdk" swiftc -typecheck - >/dev/null 2>&1; then
      export SDKROOT="$sdk"
      echo "→ Using SDK: $(basename "$sdk")"
      break
    fi
  done
fi

NAME="Quokka"
APP="build/$NAME.app"
APPEX="$APP/Contents/PlugIns/GaugeWidgets.appex"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APPEX/Contents/MacOS"

ARCHS=("$(uname -m)")
[[ "${1:-}" == "--release" ]] && ARCHS=(arm64 x86_64)

# Plain swiftc rather than `swift build`, which breaks on partially updated Command Line Tools.
# Shared is compiled once per architecture as a static module, then linked into the app
# and into the widget extension.
# WidgetKit's interface from the SDK plus a few private declarations (see scripts/WidgetKit-SPI.swiftinterface).
SPI_DIR=build/obj/WidgetKitSPI/WidgetKit.swiftmodule
mkdir -p "$SPI_DIR"
for interface in "${SDKROOT:-$(xcrun --show-sdk-path)}"/System/Library/Frameworks/WidgetKit.framework/Modules/WidgetKit.swiftmodule/*.swiftinterface; do
  cat "$interface" scripts/WidgetKit-SPI.swiftinterface > "$SPI_DIR/$(basename "$interface")"
done

echo "→ Building (${ARCHS[*]})…"
APP_BINARIES=()
WIDGET_BINARIES=()
for arch in "${ARCHS[@]}"; do
  OUT="build/obj/$arch"
  TARGET="$arch-apple-macos14.0"
  mkdir -p "$OUT"
  swiftc -O -parse-as-library -application-extension -target "$TARGET" \
    -module-name Shared -emit-module -emit-module-path "$OUT/Shared.swiftmodule" \
    -emit-library -static Sources/Shared/*.swift -o "$OUT/libShared.a"
  swiftc -O -parse-as-library -target "$TARGET" -I "$OUT" -L "$OUT" -lShared \
    Sources/Quokka/*.swift -o "$OUT/Quokka"
  # Like Xcode: an extension starts in NSExtensionMain, which then calls the WidgetBundle's @main.
  swiftc -O -parse-as-library -application-extension -target "$TARGET" -I "$OUT" -L "$OUT" -lShared \
    -I build/obj/WidgetKitSPI -module-cache-path build/obj/ModuleCache -D QUOKKA_WIDGETKIT_SPI \
    -Xlinker -e -Xlinker _NSExtensionMain \
    Sources/GaugeWidgets/*.swift -o "$OUT/GaugeWidgets"
  APP_BINARIES+=("$OUT/Quokka")
  WIDGET_BINARIES+=("$OUT/GaugeWidgets")
done
lipo -create "${APP_BINARIES[@]}" -output "$APP/Contents/MacOS/Quokka"
lipo -create "${WIDGET_BINARIES[@]}" -output "$APPEX/Contents/MacOS/GaugeWidgets"
rm -rf build/obj
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/Widgets/Info.plist "$APPEX/Contents/Info.plist"
# A new build number for every build: macOS caches the widget list of an extension
# and only reads it again when this number changes.
BUILD_NUMBER=$(date +%Y%m%d%H%M%S)
for plist in "$APP/Contents/Info.plist" "$APPEX/Contents/Info.plist"; do
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$plist"
done

echo "→ Generating icon…"
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET"
swift scripts/make-icon.swift "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Sign the extension (with its sandbox) before the app that contains it.
codesign --force --sign - --entitlements Resources/Widgets/GaugeWidgets.entitlements "$APPEX" >/dev/null
codesign --force --sign - "$APP" >/dev/null
echo "✓ Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x Quokka 2>/dev/null || true
  pkill -x GaugeWidgets 2>/dev/null || true
  while pgrep -x Quokka >/dev/null; do sleep 0.2; done
  rm -rf "/Applications/$NAME.app"
  cp -R "$APP" /Applications/
  # Register the new copy, with its widget extension, so the widget gallery picks it up.
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
    -f -R -trusted "/Applications/$NAME.app"
  open "/Applications/$NAME.app"
  echo "✓ Installed to /Applications and launched"
fi

if [[ "${1:-}" == "--release" ]]; then
  VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
  ZIP="build/quokka-$VERSION.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  echo "✓ $ZIP"
fi
