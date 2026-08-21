#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
BUILD_ROOT="${1:-$PROJECT_DIR/build/release-package}"
OUTPUT_PATH="${2:-$PROJECT_DIR/build/site-downloads/bichos-do-brasil-macos.pkg}"
PACKAGE_ID="br.com.guilhermesilveira.bichos-do-brasil.pkg"
INSTALLER_SCRIPTS="$PROJECT_DIR/scripts/installer"
PAYLOAD_ROOT="$BUILD_ROOT/installer-root"
COMPONENT_PLIST="$BUILD_ROOT/components.plist"

if (( $# > 2 )); then
  print -u2 "Uso: $0 [diretório-de-build] [arquivo.pkg]"
  exit 64
fi

mkdir -p "$BUILD_ROOT" "${OUTPUT_PATH:h}"
app_path=$("$PROJECT_DIR/scripts/build-app.sh" "$BUILD_ROOT" | tail -1)
version=$(plutil -extract CFBundleShortVersionString raw "$app_path/Contents/Info.plist")

if [[ -e "$PAYLOAD_ROOT" ]]; then
  rm -R -- "$PAYLOAD_ROOT"
fi
mkdir -p "$PAYLOAD_ROOT/Applications"
ditto "$app_path" "$PAYLOAD_ROOT/Applications/Bichos do Brasil.app"

pkgbuild --analyze --root "$PAYLOAD_ROOT" "$COMPONENT_PLIST"
plutil -replace 0.BundleIsRelocatable -bool false "$COMPONENT_PLIST"
plutil -replace 0.BundleIsVersionChecked -bool false "$COMPONENT_PLIST"
plutil -replace 0.BundleHasStrictIdentifier -bool true "$COMPONENT_PLIST"
plutil -replace 0.BundleOverwriteAction -string upgrade "$COMPONENT_PLIST"

rm -f -- "$OUTPUT_PATH"
COPYFILE_DISABLE=1 pkgbuild \
  --root "$PAYLOAD_ROOT" \
  --component-plist "$COMPONENT_PLIST" \
  --install-location / \
  --identifier "$PACKAGE_ID" \
  --version "$version" \
  --scripts "$INSTALLER_SCRIPTS" \
  "$OUTPUT_PATH"

[[ -s "$OUTPUT_PATH" ]] || {
  print -u2 "O instalador não foi criado."
  exit 1
}

pkgutil --payload-files "$OUTPUT_PATH" | grep -q '^./Applications/Bichos do Brasil.app/Contents/MacOS/CapivaraMobius$' || {
  print -u2 "O instalador não contém o aplicativo esperado."
  exit 1
}

print "$OUTPUT_PATH"
