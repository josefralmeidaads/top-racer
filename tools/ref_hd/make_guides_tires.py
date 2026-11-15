"""Lacuna 1, pneus girando: guia por carro com CADA pneu da folha A recortado (caixa da máscara
de pneus + 3 px) e ampliado 4× por vizinho mais próximo, numa grade num quadro branco
1536×1024. O GPT não consegue mexer em sulcos de ~20 px na folha inteira (1ª tentativa, 16h36:
pneus saíram no mesmo lugar); ampliado, cada pneu ocupa ~100 px. Do resultado, cada ladrilho
volta a 1× (média 4×4) e entra SÓ nos pixels da máscara de pneus daquela célula da folha.
Uso: python3 -I make_guides_tires.py <folha.png> <cars_manifest.json> <saida_dir>
"""
import json, sys, importlib.util
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

spec = importlib.util.spec_from_file_location("g", __file__.replace("make_guides_tires.py", "make_guides_cars.py"))
g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
S, PAD, GAP = int(sys.argv[4]) if len(sys.argv) > 4 else 4, 3, 10
CANVAS = (1536, 1024)


def main(src, man, out):
    im = np.array(Image.open(src).convert("RGB"))
    cells = json.load(open(man))["celulas"]
    layout = {"escala": S, "pad": PAD, "canvas": CANVAS, "carros": {}}
    for car in ["vermelho", "branco", "roxo", "azul"]:
        tiles = []
        for c in [c for c in cells if c["carro"] == car]:
            x, y, w, h = c["origem_na_folha"]
            t, _, _, _ = g.cell_masks(im, c, None)
            lab, n = ndi.label(t)
            cell = im[y:y + h, x:x + w].astype(int)
            dark = cell.mean(axis=2) < 80
            for i, sl in enumerate(ndi.find_objects(lab)):
                comp = lab[sl] == i + 1
                if comp.sum() < 80 or dark[sl][comp].mean() < 0.4:
                    continue  # sobra de célula vizinha ou chama, não é pneu
                y0, y1 = max(0, sl[0].start - PAD), min(h, sl[0].stop + PAD)
                x0, x1 = max(0, sl[1].start - PAD), min(w, sl[1].stop + PAD)
                tiles.append({"estado": c["estado"], "angulo": c["angulo"],
                              "folha_xywh": [x + x0, y + y0, x1 - x0, y1 - y0]})
        # prateleiras, do mais alto para o mais baixo
        tiles.sort(key=lambda t: -t["folha_xywh"][3])
        canvas = np.full((CANVAS[1], CANVAS[0], 3), 255, np.uint8)
        cx, cy, shelf = GAP, GAP, 0
        for t in tiles:
            fx, fy, fw, fh = t["folha_xywh"]
            W, H = fw * S, fh * S
            if cx + W + GAP > CANVAS[0]:
                cx, cy, shelf = GAP, cy + shelf + GAP, 0
            assert cy + H + GAP <= CANVAS[1], f"{car}: não coube"
            canvas[cy:cy + H, cx:cx + W] = np.repeat(np.repeat(im[fy:fy + fh, fx:fx + fw], S, 0), S, 1)
            t["quadro_xy"] = [cx, cy]
            cx += W + GAP; shelf = max(shelf, H)
        Image.fromarray(canvas).save(f"{out}/lacuna1_pneus_{car}_grade.png")
        layout["carros"][car] = tiles
        print(car, len(tiles), "pneus; altura usada", cy + shelf)
    json.dump(layout, open(f"{out}/lacuna1_pneus_layout.json", "w"), indent=1)


if __name__ == "__main__":
    main(*sys.argv[1:4])
