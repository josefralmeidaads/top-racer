#!/usr/bin/env bash
# Copia vídeos/imagens de prévia para a pasta do Windows (previas\<subpasta>\), fora do git.
# Substitui o "device_commit_files" da nuvem.
# Uso: bash tools/wsl/copiar-previa.sh <arquivo>... <subpasta>
#   bash tools/wsl/copiar-previa.sh /tmp/pistas08_tunel_noite.mp4 pistas
set -euo pipefail
[[ -f "$HOME/.config/top-racer/env" ]] && . "$HOME/.config/top-racer/env"
[[ $# -ge 2 ]] || { sed -n 2,6p "$0"; exit 2; }
sub="${*: -1}"; files=("${@:1:$#-1}")
dest="${TOPRACER_WIN:?defina TOPRACER_WIN em ~/.config/top-racer/env}/previas/$sub"
mkdir -p "$dest"
for f in "${files[@]}"; do
  cp -f "$f" "$dest/"
  win="$dest/$(basename "$f")"
  command -v wslpath >/dev/null 2>&1 && win="$(wslpath -w "$win")"
  echo "Copiado: $win"
done
