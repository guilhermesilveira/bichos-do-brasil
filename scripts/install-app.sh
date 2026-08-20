#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
SOURCE_APP="$PROJECT_DIR/build/Capivara Möbius.app"
USER_APPS="$HOME/Applications"
INSTALLED_APP="$USER_APPS/Capivara Möbius.app"

"$PROJECT_DIR/scripts/build-app.sh"
mkdir -p "$USER_APPS"

pkill -x CapivaraMobius 2>/dev/null || true
if [[ -e "$INSTALLED_APP" ]]; then
  rm -R "$INSTALLED_APP"
fi

ditto "$SOURCE_APP" "$INSTALLED_APP"
open "$INSTALLED_APP"

echo "$INSTALLED_APP"
