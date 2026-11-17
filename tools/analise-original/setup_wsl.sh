#!/usr/bin/env bash
# Mantido por compatibilidade: o ambiente WSL completo agora é preparado por tools/wsl/setup.sh
# (Godot, testes, clipes, git e este mesmo venv ~/.venv-topracer com o emulador).
#   bash tools/analise-original/setup_wsl.sh   ==   bash tools/wsl/setup.sh
set -euo pipefail
exec bash "$(dirname "$0")/../wsl/setup.sh" "$@"
