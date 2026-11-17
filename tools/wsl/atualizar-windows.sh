#!/usr/bin/env bash
# Atualiza a pasta do Windows (C:\Users\Jose\Documents\TOP_RACER) com a main do GitHub,
# usando o git do Windows (git.exe, com as credenciais do PowerShell). Substitui o bundle da nuvem.
# Regras do usuário: só na main, só --ff-only, nunca sobrescrever mudanças locais
# (project.godot e .import do editor), nunca mexer na branch experimental.
# Uso (depois do push): bash tools/wsl/atualizar-windows.sh
set -uo pipefail
[[ -f "$HOME/.config/top-racer/env" ]] && . "$HOME/.config/top-racer/env"
: "${TOPRACER_WIN:?defina TOPRACER_WIN em ~/.config/top-racer/env}"
command -v git.exe >/dev/null 2>&1 || {
  echo "git.exe não está no PATH do WSL. No PowerShell, na pasta do projeto, rode:"
  echo "  git checkout main; git pull --ff-only origin main"; exit 1; }
WIN="$(wslpath -w "$TOPRACER_WIN")"
g() { git.exe -C "$WIN" "$@" 2>&1 | tr -d '\r'; }

# .lock sobrando de um git interrompido quebra tudo: só apaga se nenhum git.exe estiver rodando.
locks=$(ls "$TOPRACER_WIN"/.git/*.lock 2>/dev/null || true)
if [[ -n "$locks" ]]; then
  if tasklist.exe 2>/dev/null | grep -qi '^git.exe'; then
    echo "Há um git rodando no Windows; espere ele terminar e rode de novo."; exit 1
  fi
  rm -f "$TOPRACER_WIN"/.git/*.lock && echo "Removido .lock sobrando: $locks"
fi

branch="$(g rev-parse --abbrev-ref HEAD)"
if [[ "$branch" != "main" ]]; then
  echo "A pasta está na branch '$branch'; trocando para a main (sem apagar nada)."
  out="$(g checkout main)"; echo "$out"
  [[ "$(g rev-parse --abbrev-ref HEAD)" == "main" ]] || { echo "Não deu para trocar de branch (mudanças locais em conflito). Nada foi alterado."; exit 1; }
fi
g fetch origin main
if out="$(g merge --ff-only origin/main)"; then
  echo "$out" | tail -3
else
  echo "$out"; echo "Não deu para avançar só com --ff-only: nada foi sobrescrito. Veja o git status abaixo."
fi
echo "--- git status (pasta do Windows)"
g status -sb | head -20
