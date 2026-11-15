"""Lacuna 1, rodas vistas de lado (ângulos 0 e 4): guia com cada roda UMA vez (original, 4× por
vizinho), para o GPT girar o aro uma fase por geração (decisão do usuário, 17h09).
Uso: python3 -I make_guides_side.py <folha.png> <layout_trios.json> <carro> <saida_dir>
"""
import json, sys
import numpy as np
from PIL import Image

S, GAP = 4, 12
CANVAS = (1536, 1024)


def main(sheet, layout, car, out):
    im = np.array(Image.open(sheet).convert("RGB"))
    tiles = json.load(open(layout))["carros"][car]["laterais"]["ladrilhos"]
    canvas = Image.new("RGB", CANVAS, "white")
    cx, cy, shelf = GAP, GAP, 0
    placed = []
    for t in sorted(tiles, key=lambda z: -z["folha_xywh"][3]):
        fx, fy, fw, fh = t["folha_xywh"]
        W, H = fw * S, fh * S
        if cx + W + GAP > CANVAS[0]:
            cx, cy, shelf = GAP, cy + shelf + GAP, 0
        canvas.paste(Image.fromarray(np.repeat(np.repeat(im[fy:fy + fh, fx:fx + fw], S, 0), S, 1)), (cx, cy))
        placed.append({**{k: t[k] for k in ("estado", "angulo", "folha_xywh")}, "quadro_xy": [cx, cy]})
        cx += W + GAP; shelf = max(shelf, H)
    assert cy + shelf <= CANVAS[1]
    canvas.save(f"{out}/lacuna1_rodas_lado_{car}_guia.png")
    json.dump({"escala": S, "ladrilhos": placed}, open(f"{out}/lacuna1_rodas_lado_{car}_layout.json", "w"), indent=1)
    print(car, len(placed), "rodas, altura", cy + shelf)


if __name__ == "__main__":
    main(*sys.argv[1:5])
