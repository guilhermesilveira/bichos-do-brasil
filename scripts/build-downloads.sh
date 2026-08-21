#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
DOWNLOAD_DIR="$PROJECT_DIR/build/site-downloads"
BICHINHO_DIR="$DOWNLOAD_DIR/bichinhos"
RELEASE_DIR="$PROJECT_DIR/build/release-package"
INSTALLER_PATH="$DOWNLOAD_DIR/bichos-do-brasil-macos.pkg"
PET_IDS=(mobivara oncara tartaruna caramelo micolume tucanto sabiare jacaracu maracaja canastron serelepe)

resource_name_for() {
  case "$1" in
    mobivara) print "CapivaraMobius" ;;
    oncara) print "Oncara" ;;
    tartaruna) print "Tartaruna" ;;
    caramelo) print "Caramelo" ;;
    micolume) print "Micolume" ;;
    tucanto) print "Tucanto" ;;
    sabiare) print "Sabiare" ;;
    jacaracu) print "Jacaracu" ;;
    maracaja) print "Maracaja" ;;
    canastron) print "Canastron" ;;
    serelepe) print "Serelepe" ;;
    *) print -u2 "Bichinho desconhecido: $1"; return 1 ;;
  esac
}

validate_atlas() {
  local atlas_file="$1"
  local pixel_width pixel_height image_format has_alpha

  pixel_width=$(sips -g pixelWidth "$atlas_file" 2>/dev/null | awk '/pixelWidth/{print $2}')
  pixel_height=$(sips -g pixelHeight "$atlas_file" 2>/dev/null | awk '/pixelHeight/{print $2}')
  image_format=$(sips -g format "$atlas_file" 2>/dev/null | awk '/format:/{print $2}')
  has_alpha=$(sips -g hasAlpha "$atlas_file" 2>/dev/null | awk '/hasAlpha:/{print $2}')

  if [[ "$pixel_width" != "1536" || "$pixel_height" != "2288" || "$image_format" != "png" || "$has_alpha" != "yes" ]]; then
    print -u2 "Atlas inválido em $atlas_file: ${image_format:-?} ${pixel_width:-?}x${pixel_height:-?}, alpha ${has_alpha:-?}."
    return 1
  fi
}

mkdir -p "$DOWNLOAD_DIR" "$BICHINHO_DIR" "$RELEASE_DIR"

installer_path=$("$PROJECT_DIR/scripts/build-installer.sh" "$RELEASE_DIR" "$INSTALLER_PATH" | tail -1)
[[ "$installer_path" == "$INSTALLER_PATH" ]] || {
  print -u2 "Caminho inesperado do instalador: $installer_path"
  exit 1
}

for pet_id in "${PET_IDS[@]}"; do
  resource_name=$(resource_name_for "$pet_id")
  source_atlas="$PROJECT_DIR/Resources/$resource_name.png"
  package_path="$BICHINHO_DIR/$pet_id.bichinho"

  [[ -f "$source_atlas" ]] || {
    print -u2 "Atlas ausente: $source_atlas"
    exit 1
  }
  validate_atlas "$source_atlas"

  cp "$source_atlas" "$package_path"
  cmp -s "$source_atlas" "$package_path" || {
    print -u2 "O pacote $package_path não é byte-a-byte idêntico ao atlas original."
    exit 1
  }
  validate_atlas "$package_path"
  print "$(basename "$package_path")  $(du -h "$package_path" | awk '{print $1}')"
done

print "$(basename "$INSTALLER_PATH")  $(du -h "$INSTALLER_PATH" | awk '{print $1}')"
