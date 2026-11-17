#!/usr/bin/env bash
# Confere o projeto como na nuvem: importa, roda os testes GUT headless e o smell_check do Godot.
# Uso: bash tools/wsl/testar.sh            (tudo)
#      bash tools/wsl/testar.sh -gselect=test_car_art.gd   (repassa opções ao GUT)
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
[[ -f "$HOME/.config/top-racer/env" ]] && . "$HOME/.config/top-racer/env"
G="${GODOT:-godot}"
command -v "$G" >/dev/null 2>&1 || { echo "Godot não encontrado: rode bash tools/wsl/setup.sh"; exit 1; }

echo "==> Importando (headless)"
"$G" --headless --path . --import >/dev/null 2>&1 || true

echo "==> Testes GUT"
log="$(mktemp)"
"$G" --headless --path . -s addons/gut/gut_cmdln.gd -gexit "$@" 2>&1 | tee "$log" | grep -E '^\s*(Tests|Passing|Failing|Pending|Risky|Asserts|Time)\b|FAILED|SCRIPT ERROR|Parse Error' || true
gut_status=${PIPESTATUS[0]}
passing="$(grep -Eo '^\s*Passing Tests\s+[0-9]+' "$log" | grep -Eo '[0-9]+' | tail -1)"
failing="$(grep -Eo '^\s*Failing Tests\s+[0-9]+' "$log" | grep -Eo '[0-9]+' | tail -1)"
rm -f "$log"

echo "==> smell_check do Godot"
smell="$(python3 .agents/skills/godot/scripts/smell_check.py scripts scenes 2>&1 | tail -1)"
echo "    $smell"

echo
if [[ "$gut_status" -eq 0 && "${failing:-0}" -eq 0 && -n "$passing" ]]; then
  echo "OK: ${passing} testes passando."
else
  echo "ATENÇÃO: testes com falha (passando: ${passing:-?}, falhando: ${failing:-?}, saída do GUT: $gut_status)."
  exit 1
fi
