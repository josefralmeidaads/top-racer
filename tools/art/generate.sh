#!/usr/bin/env bash
# Regera toda a arte e valida: determinismo (duas gerações idênticas, com --verify),
# paleta e emenda dos fundos. Uso: GODOT=/caminho/godot tools/art/generate.sh [--verify]
set -euo pipefail
cd "$(dirname "$0")/../.."
G="${GODOT:-godot}"
run() { "$G" --headless --path . -s "$1" | grep -v '^Godot Engine' ; }
"$G" --headless --path . --import >/dev/null 2>&1 || true
run res://tools/art/gen_sprites.gd
run res://tools/art/make_hud_font.gd
if [[ "${1:-}" == "--verify" ]]; then
  first=$(find assets/sprites assets/palette assets/fonts -type f \( -name '*.png' -o -name '*.hex' -o -name '*.gpl' -o -name '*.fnt' \) -print0 | sort -z | xargs -0 sha256sum)
  run res://tools/art/gen_sprites.gd
  run res://tools/art/make_hud_font.gd
  second=$(find assets/sprites assets/palette assets/fonts -type f \( -name '*.png' -o -name '*.hex' -o -name '*.gpl' -o -name '*.fnt' \) -print0 | sort -z | xargs -0 sha256sum)
  if [[ "$first" != "$second" ]]; then echo "Determinismo FALHOU"; diff <(echo "$first") <(echo "$second"); exit 1; fi
  echo "Determinismo ok: $(echo "$first" | wc -l) arquivos idênticos em duas gerações."
fi
"$G" --headless --path . --import >/dev/null 2>&1 || true
run res://tools/art/make_desert_theme.gd
run res://tools/art/make_rio_theme.gd
run res://tools/art/make_weathers.gd
run res://tools/art/make_car_sheet.gd
run res://tools/art/check_palette.gd | tail -1
run res://tools/art/check_tiling.gd | tail -1
