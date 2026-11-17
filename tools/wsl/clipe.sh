#!/usr/bin/env bash
# Grava um clipe do jogo sem janela (xvfb + --write-movie) e monta o MP4, como na nuvem.
#
# Uso: bash tools/wsl/clipe.sh <saida.mp4> <quadros> [opções do Godot] [-- opções do jogo]
# Exemplos:
#   bash tools/wsl/clipe.sh /tmp/rio_noite.mp4 2000 -- --track=rio --autopilot --weather=noite
#   bash tools/wsl/clipe.sh /tmp/pit.mp4 1080 -s res://tools/preview_pit.gd -- --car=azul --weather=chuva
# Os quadros PNG ficam em /tmp/clipes/<nome>/ (para o tools/video_antes_depois.py).
# Para copiar o MP4 para a pasta do Windows: bash tools/wsl/copiar-previa.sh <saida.mp4> pistas
set -euo pipefail
cd "$(dirname "$0")/../.."
[[ -f "$HOME/.config/top-racer/env" ]] && . "$HOME/.config/top-racer/env"
[[ $# -ge 2 ]] || { sed -n 2,10p "$0"; exit 2; }
out="$1"; frames="$2"; shift 2
G="${GODOT:-godot}"
name="$(basename "${out%.*}")"
dir="/tmp/clipes/$name"
rm -rf "$dir"; mkdir -p "$dir"
xvfb-run -a -s "-screen 0 1280x1024x24" "$G" --path . --rendering-driver opengl3 \
  --write-movie "$dir/f.png" --fixed-fps 60 --quit-after "$frames" "$@" >"$dir/godot.log" 2>&1 || {
  echo "O Godot falhou; últimas linhas de $dir/godot.log:"; tail -20 "$dir/godot.log"; exit 1; }
audio=()
[[ -f "$dir/f.wav" ]] && audio=(-i "$dir/f.wav" -c:a aac -b:a 128k -shortest)
mkdir -p "$(dirname "$out")"
ffmpeg -y -loglevel error -framerate 60 -i "$dir/f%08d.png" "${audio[@]}" \
  -vf "scale=iw*4:ih*4:flags=neighbor" -c:v libx264 -crf 26 -pix_fmt yuv420p "$out"
echo "Clipe: $out ($(ls "$dir"/f*.png | wc -l) quadros; PNGs em $dir)"
