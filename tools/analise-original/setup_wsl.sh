#!/usr/bin/env bash
# Prepara o ambiente de emulação dentro do WSL (Ubuntu). Rode uma vez:
#   bash tools/analise-original/setup_wsl.sh
set -euo pipefail
sudo apt-get update
sudo apt-get install -y python3 python3-venv python3-pip ffmpeg
python3 -m venv "$HOME/.venv-topracer"
"$HOME/.venv-topracer/bin/pip" install --upgrade pip
"$HOME/.venv-topracer/bin/pip" install stable-retro numpy pillow
echo "Pronto. Ative com: source ~/.venv-topracer/bin/activate"
