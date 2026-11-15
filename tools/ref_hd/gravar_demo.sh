#!/bin/bash
# Grava a demo A × B (tools/demo_ref_hd.gd) em 1024×896: 4 carros × dia/noite, 13 s cada,
# e junta em demo_carros_A_x_B.mp4. O gravador do Godot usa o tamanho do projeto
# (256×224), por isso um override.cfg TEMPORÁRIO (1024×896, sem estiramento) existe só
# durante a gravação. Uso (raiz do projeto, Linux com xvfb): bash tools/ref_hd/gravar_demo.sh <saida.mp4>
set -e
OUT=${1:-/tmp/demo_carros_A_x_B.mp4}
T=$(mktemp -d)
printf '[display]\n\nwindow/size/viewport_width=1024\nwindow/size/viewport_height=896\nwindow/stretch/mode="disabled"\n' > override.cfg
trap 'rm -f override.cfg' EXIT
for c in vermelho branco roxo azul; do for w in arido noite; do
  mkdir -p $T/${c}_$w
  xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 \
    --write-movie $T/${c}_$w/f.png --fixed-fps 60 --quit-after 780 \
    -s res://tools/demo_ref_hd.gd -- --car=$c --weather=$w > $T/${c}_$w.log 2>&1
  ffmpeg -loglevel error -y -framerate 60 -i $T/${c}_$w/f%08d.png -c:v libx264 -preset veryfast \
    -tune animation -crf 16 -pix_fmt yuv420p $T/${c}_$w.mp4
  echo "file '$T/${c}_$w.mp4'" >> $T/list.txt
done; done
ffmpeg -loglevel error -y -f concat -safe 0 -i $T/list.txt -c copy "$OUT"
echo "$OUT (quadros PNG em $T)"
