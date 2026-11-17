#!/usr/bin/env bash
# Primeira vez no WSL (chamado por tools/wsl/primeira-vez.ps1, a partir da pasta do Windows):
# credenciais do git, clone ~/top-racer (ou pull, se já existir), setup e testes.
# Uso direto (no Ubuntu, dentro da pasta do Windows):
#   cd /mnt/c/Users/Jose/Documents/TOP_RACER && bash tools/wsl/primeira-vez.sh [--rea]
# Os pacotes do apt vêm antes, como root: wsl -u root ... bash tools/wsl/setup.sh --pacotes
set -euo pipefail
REPO_URL="https://github.com/josefralmeidaads/top-racer.git"
DEST="$HOME/top-racer"
WIN_DIR="$(cd "$(dirname "$0")/../.." && pwd)"   # a pasta do Windows (/mnt/c/...)
export TOPRACER_WIN="${TOPRACER_WIN:-$WIN_DIR}"

etapa() { printf '\n\033[1;35m### %s\033[0m\n' "$*"; }

etapa "Credenciais do git (Git Credential Manager do Windows)"
# Valor antigo entre aspas ("/mnt/c/Program Files/...") o git lê como "git credential-\"...\"": refaz.
if [[ "$(git config --global credential.helper || true)" == \"* ]]; then
  git config --global --unset-all credential.helper
fi
if [[ -z "$(git config --global credential.helper || true)" ]]; then
  for c in "/mnt/c/Program Files/Git/mingw64/bin/git-credential-manager.exe" \
           "/mnt/c/Program Files/Git/mingw64/libexec/git-core/git-credential-manager.exe"; do
    # caminho absoluto: o git roda pelo shell, então o espaço vai escapado (Program\ Files)
    if [[ -f "$c" ]]; then git config --global credential.helper "${c// /\\ }"; echo "ok: $c"; break; fi
  done
fi
git config --global credential.helper >/dev/null || echo "aviso: sem credential.helper; o push vai pedir login (gh auth login resolve)"

etapa "Clone de trabalho em $DEST"
if git -C "$DEST" rev-parse --git-dir >/dev/null 2>&1; then
  git -C "$DEST" checkout -q main
  git -C "$DEST" pull --ff-only origin main
else
  if ! GIT_TERMINAL_PROMPT=0 git clone "$REPO_URL" "$DEST"; then
    echo "Clone pelo GitHub falhou (credencial?). Clonando da pasta do Windows e apontando para o GitHub."
    git clone --branch main "$WIN_DIR" "$DEST"
    git -C "$DEST" remote set-url origin "$REPO_URL"
  fi
fi
git -C "$DEST" log -1 --format='main em %h — %s'

etapa "Setup (Godot, emulador, git, variáveis)"
bash "$DEST/tools/wsl/setup.sh" "$@"

etapa "Testes"
cd "$DEST"
bash tools/wsl/testar.sh

printf '\n\033[1;32mTudo pronto.\033[0m Abra o projeto no VS Code pelo WSL:  cd ~/top-racer && code .\n'
