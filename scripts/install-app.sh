#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
SOURCE_APP="$PROJECT_DIR/build/Bichos do Brasil.app"
USER_APPS="$HOME/Applications"
INSTALLED_APP="$USER_APPS/Bichos do Brasil.app"
LEGACY_INSTALLED_APP="$USER_APPS/Capivara Möbius.app"
LEGACY_BUNDLE_ID="br.com.guilhermesilveira.capivara-mobius"

if (( $# != 0 )); then
  print -u2 "Uso: $0"
  print -u2 "O bichinho é trocado abrindo um arquivo .bichinho; a instalação não recebe um id."
  exit 64
fi

"$PROJECT_DIR/scripts/build-app.sh"
mkdir -p "$USER_APPS"

install_root=$(mktemp -d "$USER_APPS/.bichos-do-brasil-install.XXXXXX")
staged_app="$install_root/Bichos do Brasil.app"
previous_app="$install_root/previous.app"
had_previous=false

cleanup_failed_install() {
  local exit_status=$?
  if (( exit_status != 0 )); then
    if [[ -e "$INSTALLED_APP" ]]; then
      rm -R -- "$INSTALLED_APP"
    fi
    if [[ "$had_previous" == true && -e "$previous_app" ]]; then
      mv "$previous_app" "$INSTALLED_APP"
    fi
  fi
  rm -R -- "$install_root"
  return $exit_status
}
trap cleanup_failed_install EXIT

ditto "$SOURCE_APP" "$staged_app"
codesign --verify --deep --strict "$staged_app"

pkill -x CapivaraMobius 2>/dev/null || true
if [[ -d "$LEGACY_INSTALLED_APP" ]]; then
  legacy_bundle_id=$(plutil -extract CFBundleIdentifier raw "$LEGACY_INSTALLED_APP/Contents/Info.plist" 2>/dev/null || true)
  if [[ "$legacy_bundle_id" == "$LEGACY_BUNDLE_ID" ]]; then
    rm -R -- "$LEGACY_INSTALLED_APP"
  fi
fi
if [[ -e "$INSTALLED_APP" ]]; then
  mv "$INSTALLED_APP" "$previous_app"
  had_previous=true
fi
mv "$staged_app" "$INSTALLED_APP"

codesign --verify --deep --strict "$INSTALLED_APP"
open "$INSTALLED_APP"

print "$INSTALLED_APP"
