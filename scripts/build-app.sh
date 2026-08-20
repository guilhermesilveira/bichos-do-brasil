#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
BUILD_DIR="$PROJECT_DIR/build"
APP_DIR="$BUILD_DIR/Capivara Möbius.app"

cd "$PROJECT_DIR"
swift build -c release

if [[ -e "$APP_DIR" ]]; then
  rm -R "$APP_DIR"
fi

mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$PROJECT_DIR/.build/release/CapivaraMobius" "$APP_DIR/Contents/MacOS/CapivaraMobius"
cp "$PROJECT_DIR/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$PROJECT_DIR/Resources/CapivaraMobius.png" "$APP_DIR/Contents/Resources/CapivaraMobius.png"
codesign --force --deep --sign - "$APP_DIR"
plutil -lint "$APP_DIR/Contents/Info.plist"
codesign --verify --deep --strict "$APP_DIR"

echo "$APP_DIR"
