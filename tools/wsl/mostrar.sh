#!/usr/bin/env bash
# Mostra prévias enquanto o trabalho anda (pedido do usuário, 2026-11-17): copia imagens ou
# vídeos para previas\<subpasta>\ na pasta do Windows (copiar-previa.sh) e abre cada um numa aba
# do VS Code (precisa do Claude Code no VS Code pelo WSL; sem o `code`, só copia).
# Uso: bash tools/wsl/mostrar.sh <arquivo>... <subpasta>
#   bash tools/wsl/mostrar.sh /tmp/tunel_quadro.png pistas
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $# -lt 2 ]]; then
  echo "uso: bash tools/wsl/mostrar.sh <arquivo>... <subpasta>" >&2
  exit 2
fi
sub="${*: -1}"
files=("${@:1:$#-1}")
bash tools/wsl/copiar-previa.sh "${files[@]}" "$sub"
. "$HOME/.config/top-racer/env" 2>/dev/null || true
dest="${TOPRACER_WIN:?defina TOPRACER_WIN (bash tools/wsl/setup.sh)}/previas/$sub"
if command -v code >/dev/null 2>&1; then
  for f in "${files[@]}"; do
    code -r "$dest/$(basename "$f")" >/dev/null 2>&1 || true
  done
fi
