"""Lacuna 1, pneus girando — guias em TRIOS (decisão do usuário, 16h58): cada pneu da folha A
aparece 3 vezes lado a lado (FASE 1 | FASE 2 | FASE 3), ampliado por vizinho mais próximo, para
o GPT desenhar as 3 fases numa só imagem, com sulcos HORIZONTAIS na borracha (vistos de trás, os
sulcos do painel são verticais e não mostram giro; 1ª tentativa reprovada). Rodas vistas de
lado (ângulos 0 e 4) numa guia à parte: os raios do aro giram.
Saída por carro: lacuna1_pneus3_<carro>_traseiros.png (4×) e ..._laterais.png (3×) + layout.
Do resultado, cada ladrilho volta a 1× (média) e entra SÓ na máscara de pneus da célula.
Uso: python3 -I make_guides_tires3.py <folha.png> <cars_manifest.json> <saida_dir>
"""
import json, sys, importlib.util
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

spec = importlib.util.spec_from_file_location("g", __file__.replace("make_guides_tires3.py", "make_guides_cars.py"))
g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
PAD, GAP, TRIO_GAP, TOP = 3, 6, 24, 34
CANVAS = (1536, 1024)


def tiles_of(im, cells, car):
    out = []
    for c in [c for c in cells if c["carro"] == car]:
        x, y, w, h = c["origem_na_folha"]
        t, _, _, _ = g.cell_masks(im, c, None)
        cell = im[y:y + h, x:x + w].astype(int)
        dark = cell.mean(axis=2) < 80
        lab, n = ndi.label(t)
        for i, sl in enumerate(ndi.find_objects(lab)):
            comp = lab[sl] == i + 1
            if comp.sum() < 80 or dark[sl][comp].mean() < 0.4:
                continue
            y0, y1 = max(0, sl[0].start - PAD), min(h, sl[0].stop + PAD)
            x0, x1 = max(0, sl[1].start - PAD), min(w, sl[1].stop + PAD)
            side = c["angulo"] in (0, 4) and (y1 - y0) > 30
            out.append({"estado": c["estado"], "angulo": c["angulo"], "lateral": side,
                        "folha_xywh": [x + x0, y + y0, x1 - x0, y1 - y0]})
    return out


def pack(im, tiles, S, path):
    canvas = Image.new("RGB", CANVAS, "white")
    d = ImageDraw.Draw(canvas)
    tiles.sort(key=lambda t: -t["folha_xywh"][3])
    cx, cy, shelf = GAP, TOP, 0
    for t in tiles:
        fx, fy, fw, fh = t["folha_xywh"]
        W, H = fw * S, fh * S
        trio_w = 3 * W + 2 * GAP
        if cx + trio_w + GAP > CANVAS[0]:
            cx, cy, shelf = GAP, cy + shelf + GAP, 0
        if cy + H + GAP > CANVAS[1]:
            raise SystemExit(f"não coube: {path}")
        tile = Image.fromarray(np.repeat(np.repeat(im[fy:fy + fh, fx:fx + fw], S, 0), S, 1))
        t["quadro_xy"] = []
        for k in range(3):
            canvas.paste(tile, (cx + k * (W + GAP), cy))
            t["quadro_xy"].append([cx + k * (W + GAP), cy])
        cx += trio_w + TRIO_GAP; shelf = max(shelf, H)
    # cabeçalho das colunas (fora dos ladrilhos)
    first = [t for t in tiles if t["quadro_xy"][0][1] == TOP]
    for t in first:
        for k in range(3):
            x, _ = t["quadro_xy"][k]
            d.text((x + 2, 8), f"FASE {k + 1}", fill=(0, 0, 0))
    canvas.save(path)
    return cy + shelf


def main(src, man, out):
    im = np.array(Image.open(src).convert("RGB"))
    cells = json.load(open(man))["celulas"]
    layout = {"canvas": CANVAS, "carros": {}}
    for car in ["vermelho", "branco", "roxo", "azul"]:
        ts = tiles_of(im, cells, car)
        rear = [t for t in ts if not t["lateral"]]
        side = [t for t in ts if t["lateral"]]
        for kind, lst, S in (("traseiros", rear, 4), ("laterais", side, 3)):
            hgt = pack(im, lst, S, f"{out}/lacuna1_pneus3_{car}_{kind}.png")
            layout["carros"].setdefault(car, {})[kind] = {"escala": S, "ladrilhos": lst}
            print(car, kind, len(lst), "trios, altura", hgt)
    json.dump(layout, open(f"{out}/lacuna1_pneus3_layout.json", "w"), indent=1)


if __name__ == "__main__":
    main(*sys.argv[1:4])
