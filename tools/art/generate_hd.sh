#!/usr/bin/env bash
# Gera a identidade HD (experimento): PNGs, importação e folhas .tres. Determinístico.
# Uso: GODOT=/caminho/godot tools/art/generate_hd.sh [--verify]
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . -s res://tools/art/gen_hd.gd
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tools/art/make_hd_sheets.gd
if [[ "${1:-}" == "--verify" ]]; then
	sum1=$(sha256sum assets/sprites/hd/*/*.png | sha256sum)
	"$GODOT" --headless --path . -s res://tools/art/gen_hd.gd >/dev/null
	sum2=$(sha256sum assets/sprites/hd/*/*.png | sha256sum)
	[[ "$sum1" == "$sum2" ]] && echo "determinismo HD: ok" || { echo "determinismo HD: FALHOU"; exit 1; }
	"$GODOT" --headless --path . -s res://tools/art/check_palette.gd
fi
