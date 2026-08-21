#!/bin/zsh
set -euo pipefail

ROOT_DIR="${0:A:h:h}"
APP_PATH="$HOME/Applications/Bichos do Brasil.app"
EXECUTABLE="$APP_PATH/Contents/MacOS/CapivaraMobius"
EMBEDDED_ATLAS="$APP_PATH/Contents/Resources/Pet.png"
SOURCE_MOBIVARA="$ROOT_DIR/Resources/CapivaraMobius.png"
ACTIVE_DIR="$HOME/Library/Application Support/Bichos do Brasil"
ACTIVE_PET="$ACTIVE_DIR/ActivePet.bichinho"

if (( $# != 0 )); then
  print -u2 "Uso: $0"
  exit 64
fi

[[ -x "$EXECUTABLE" ]] || {
  print -u2 "Aplicativo instalado não encontrado: $APP_PATH"
  exit 1
}

[[ "$(plutil -extract CFBundleIdentifier raw "$APP_PATH/Contents/Info.plist")" == "br.com.guilhermesilveira.bichos-do-brasil" ]] || {
  print -u2 "Bundle id inesperado."
  exit 1
}
[[ "$(plutil -extract PetID raw "$APP_PATH/Contents/Info.plist")" == "mobivara" ]] || {
  print -u2 "O aplicativo único deve trazer a Mobivara como bichinho principal."
  exit 1
}
[[ "$(plutil -extract CFBundleURLTypes.0.CFBundleURLSchemes.0 raw "$APP_PATH/Contents/Info.plist")" == "bichosdobrasil" ]] || {
  print -u2 "O aplicativo instalado não está registrado para links bichosdobrasil://."
  exit 1
}

png_count=$(find "$APP_PATH/Contents/Resources" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')
[[ "$png_count" == "1" && -f "$EMBEDDED_ATLAS" ]] || {
  print -u2 "O aplicativo deve conter somente Contents/Resources/Pet.png."
  exit 1
}
cmp -s "$SOURCE_MOBIVARA" "$EMBEDDED_ATLAS" || {
  print -u2 "O Pet.png embutido não é a Mobivara original."
  exit 1
}

pixel_width=$(sips -g pixelWidth "$EMBEDDED_ATLAS" 2>/dev/null | awk '/pixelWidth/{print $2}')
pixel_height=$(sips -g pixelHeight "$EMBEDDED_ATLAS" 2>/dev/null | awk '/pixelHeight/{print $2}')
[[ "$pixel_width" == "1536" && "$pixel_height" == "2288" ]] || {
  print -u2 "O atlas embutido tem geometria inválida."
  exit 1
}

codesign --verify --deep --strict "$APP_PATH"
open "$APP_PATH"

app_pid=""
for _ in {1..40}; do
  app_pid=$(pgrep -x CapivaraMobius | head -1 || true)
  [[ -n "$app_pid" ]] && break
  sleep 0.1
done

[[ -n "$app_pid" ]] || {
  print -u2 "Bichos do Brasil não iniciou."
  exit 1
}

BICHOS_VERIFY_PID="$app_pid" swift "$ROOT_DIR/scripts/verify-live-app.swift"

test_root=$(mktemp -d "${TMPDIR:-/tmp}/bichos-do-brasil-verify.XXXXXX")
test_package="$test_root/oncara.bichinho"
active_backup="$test_root/ActivePet.backup"
had_active=false
cp "$ROOT_DIR/Resources/Oncara.png" "$test_package"

if [[ -f "$ACTIVE_PET" ]]; then
  cp "$ACTIVE_PET" "$active_backup"
  had_active=true
fi

restore_active_pet() {
  local exit_status=$?
  pkill -x CapivaraMobius 2>/dev/null || true
  mkdir -p "$ACTIVE_DIR"
  if [[ "$had_active" == true ]]; then
    cp "$active_backup" "$ACTIVE_PET"
  else
    rm -f -- "$ACTIVE_PET"
  fi
  rm -R -- "$test_root"
  open "$APP_PATH" 2>/dev/null || true
  return $exit_status
}
trap restore_active_pet EXIT

open -a "$APP_PATH" "$test_package"

imported=false
for _ in {1..60}; do
  if [[ -f "$ACTIVE_PET" ]] && cmp -s "$test_package" "$ACTIVE_PET"; then
    imported=true
    break
  fi
  sleep 0.1
done

[[ "$imported" == true ]] || {
  print -u2 "O arquivo .bichinho não foi persistido em $ACTIVE_PET."
  exit 1
}

active_width=$(sips -g pixelWidth "$ACTIVE_PET" 2>/dev/null | awk '/pixelWidth/{print $2}')
active_height=$(sips -g pixelHeight "$ACTIVE_PET" 2>/dev/null | awk '/pixelHeight/{print $2}')
[[ "$active_width" == "1536" && "$active_height" == "2288" ]] || {
  print -u2 "O atlas importado tem geometria inválida."
  exit 1
}
pgrep -x CapivaraMobius >/dev/null || {
  print -u2 "O aplicativo encerrou durante a importação."
  exit 1
}

print "PASS: app único, Mobivara embutida, URI bichosdobrasil:// registrada e importação .bichinho persistente"
