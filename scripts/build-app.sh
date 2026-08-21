#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
BUILD_ROOT="${1:-$PROJECT_DIR/build}"
APP_DIR="$BUILD_ROOT/Bichos do Brasil.app"
RESOURCE_FILE="$PROJECT_DIR/Resources/CapivaraMobius.png"
EXPECTED_BUNDLE_ID="br.com.guilhermesilveira.bichos-do-brasil"

if (( $# > 1 )); then
  print -u2 "Uso: $0 [diretório-de-build]"
  exit 64
fi

validate_atlas() {
  local atlas_file="$1"
  local pixel_width pixel_height image_format has_alpha

  [[ -f "$atlas_file" ]] || {
    print -u2 "Atlas ausente: $atlas_file"
    return 1
  }

  pixel_width=$(sips -g pixelWidth "$atlas_file" 2>/dev/null | awk '/pixelWidth/{print $2}')
  pixel_height=$(sips -g pixelHeight "$atlas_file" 2>/dev/null | awk '/pixelHeight/{print $2}')
  image_format=$(sips -g format "$atlas_file" 2>/dev/null | awk '/format:/{print $2}')
  has_alpha=$(sips -g hasAlpha "$atlas_file" 2>/dev/null | awk '/hasAlpha:/{print $2}')

  if [[ "$pixel_width" != "1536" || "$pixel_height" != "2288" || "$image_format" != "png" || "$has_alpha" != "yes" ]]; then
    print -u2 "Atlas inválido: ${image_format:-?} ${pixel_width:-?}x${pixel_height:-?}, alpha ${has_alpha:-?}; esperado PNG 1536x2288 com alpha."
    return 1
  fi
}

validate_atlas "$RESOURCE_FILE"

cd "$PROJECT_DIR"
swift build -c release

if [[ -e "$APP_DIR" ]]; then
  rm -R -- "$APP_DIR"
fi

mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$PROJECT_DIR/.build/release/CapivaraMobius" "$APP_DIR/Contents/MacOS/CapivaraMobius"
cp "$PROJECT_DIR/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$RESOURCE_FILE" "$APP_DIR/Contents/Resources/Pet.png"

plutil -replace PetID -string "mobivara" "$APP_DIR/Contents/Info.plist"
plutil -replace PetDisplayName -string "Mobivara" "$APP_DIR/Contents/Info.plist"
plutil -replace PetSpecies -string "Hydrochoerus hydrochaeris" "$APP_DIR/Contents/Info.plist"

plutil -lint "$APP_DIR/Contents/Info.plist" >/dev/null
[[ "$(plutil -extract CFBundleIdentifier raw "$APP_DIR/Contents/Info.plist")" == "$EXPECTED_BUNDLE_ID" ]] || {
  print -u2 "CFBundleIdentifier inesperado."
  exit 1
}
[[ "$(plutil -extract CFBundleExecutable raw "$APP_DIR/Contents/Info.plist")" == "CapivaraMobius" ]] || {
  print -u2 "CFBundleExecutable inesperado."
  exit 1
}
[[ "$(plutil -extract CFBundleDocumentTypes.0.CFBundleTypeExtensions.0 raw "$APP_DIR/Contents/Info.plist")" == "bichinho" ]] || {
  print -u2 "O bundle não está registrado para abrir arquivos .bichinho."
  exit 1
}
[[ "$(plutil -extract UTExportedTypeDeclarations.0.UTTypeIdentifier raw "$APP_DIR/Contents/Info.plist")" == "br.com.guilhermesilveira.bichos-do-brasil.bichinho" ]] || {
  print -u2 "O UTI do pacote .bichinho está ausente ou incorreto."
  exit 1
}
[[ "$(plutil -extract CFBundleURLTypes.0.CFBundleURLSchemes.0 raw "$APP_DIR/Contents/Info.plist")" == "bichosdobrasil" ]] || {
  print -u2 "O bundle não está registrado para abrir links bichosdobrasil://."
  exit 1
}

png_count=$(find "$APP_DIR/Contents/Resources" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')
[[ "$png_count" == "1" ]] || {
  print -u2 "O aplicativo deve conter somente o atlas Pet.png."
  exit 1
}
cmp -s "$RESOURCE_FILE" "$APP_DIR/Contents/Resources/Pet.png" || {
  print -u2 "Pet.png não é uma cópia byte-a-byte da Mobivara."
  exit 1
}
validate_atlas "$APP_DIR/Contents/Resources/Pet.png"

codesign --force --deep --sign - "$APP_DIR"
codesign --verify --deep --strict "$APP_DIR"

print "$APP_DIR"
