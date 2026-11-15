"""Guias da LACUNA 1 (carros na corrida, folha A) para edição com seleção/máscara.

O painel NÃO é alterado: cada guia é a própria folha original (recorte 1:1 do bloco de dois
carros, num quadro branco 1536x1024, sem escala) + uma cópia com a área a refazer pintada de
rosa, só para o usuário saber onde passar o pincel de seleção no editor. Do resultado entra
**só** a área da máscara; todo o resto continua bit a bit do original.

As máscaras são DISJUNTAS (nenhum pixel pertence a duas), para que um quadro final seja
sempre "original + regiões trocadas inteiras", sem misturar duas fontes no mesmo pixel:
- pneus: caixas nas rodas visíveis (medidas na folha, por ângulo), só dentro do contorno;
- sujo: parte de baixo da lataria (40% inferiores do corpo), sem os pneus;
- faróis: o halo amarelo da fileira FARÓIS do mesmo carro/ângulo, levado para as fileiras
  FREANDO e NITRO pelo pé do carro, só fora do contorno e fora da chama do nitro.
- inclinação (à parte, não combina com as outras): o carro inteiro + 8 px de folga; o quadro
  inclinado substitui o carro todo (pedido do usuário, 2026-11-15 16h20).
Uso: python3 make_guides_cars.py <folha.png> <cars_manifest.json> <saida_dir>
"""
import json, sys, importlib.util
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

spec = importlib.util.spec_from_file_location("ex", __file__.replace("make_guides_cars.py", "extract_cars.py"))
ex = importlib.util.module_from_spec(spec); spec.loader.exec_module(ex)
PINK = np.array([255, 0, 200], np.uint8)
CANVAS = (1536, 1024)
PAIRS = [("vermelho", "branco"), ("roxo", "azul")]
PAD = 2


def tire_boxes(c):
    """Caixas (x0, x1, dy0, dy1) na célula; dy em px acima do pé (negativo = acima)."""
    x0, _, x1, _ = c["corpo"]
    a = c["angulo"]
    if a == 0:
        return [(x0, x0 + 14, -46, -12), (x0 + 34, x0 + 56, -44, 0), (x1 - 24, x1, -14, 0)]
    if a == 4:
        return [(x1 - 14, x1, -46, -12), (x1 - 56, x1 - 34, -44, 0), (x0, x0 + 24, -14, 0)]
    return [(x0, x0 + 24, -14, 0), (x1 - 24, x1, -14, 0)]


def cell_masks(im, c, halo_src=None):
    x, y, w, h = c["origem_na_folha"]
    cell = im[y:y + h, x:x + w]
    ext = ex.exterior(cell)
    body = ~ext
    pe_y = c["pe"][1] - 1
    tire = np.zeros((h, w), bool)
    for bx0, bx1, dy0, dy1 in tire_boxes(c):
        tire[max(0, pe_y + dy0 - PAD):min(h, pe_y + dy1 + PAD + 1), max(0, bx0 - PAD):min(w, bx1 + PAD)] = True
    tire &= body
    _, by0, _, by1 = c["corpo"]
    dirt = np.zeros((h, w), bool)
    dirt[int(by1 - 0.4 * (by1 - by0)):] = True
    a = cell.astype(int)
    hot = (a[..., 0] > 200) & (a[..., 1] > 110)  # chama, lanterna acesa: luz, não lataria
    dirt &= body & ~tire & ~ndi.binary_dilation(hot, iterations=2)
    halo = np.zeros((h, w), bool)
    if halo_src is not None:
        hs, hpe = halo_src
        off = pe_y - hpe
        ys, xs = np.nonzero(hs)
        ys = ys + off
        ok = (ys >= 0) & (ys < h) & (xs < w)
        halo[ys[ok], xs[ok]] = True
        flame = ext & (cell.min(axis=2) < 232)  # chama/brilho já desenhados nesta célula
        halo &= ext & ~ndi.binary_dilation(flame & ~halo, iterations=1)
        halo[pe_y - 3:] = False  # o halo do farol fica dos lados e em cima, não sob o carro
    # inclinação: o carro inteiro muda de perspectiva -> corpo + 8 px de folga, dentro da célula
    incl = ndi.binary_dilation(body, iterations=8)
    return tire, dirt, halo, incl


def halo_of(im, c):
    """Halo dos faróis = pixels de fora do contorno que não são fundo branco, ampliado 3 px
    (o editor precisa de margem para o brilho se apagar no branco)."""
    x, y, w, h = c["origem_na_folha"]
    cell = im[y:y + h, x:x + w]
    ext = ex.exterior(cell)
    glow = ext & (cell.min(axis=2) < 245)
    lab, n = ndi.label(glow)
    keep = np.zeros_like(glow)
    for i in range(1, n + 1):
        if (lab == i).sum() > 30:
            keep |= lab == i
    return ndi.binary_dilation(keep, iterations=3), c["pe"][1] - 1


def main(src, man, out):
    im = np.array(Image.open(src).convert("RGB"))
    cells = {(c["carro"], c["estado"], c["angulo"]): c for c in json.load(open(man))["celulas"]}
    full = {k: np.zeros(im.shape[:2], bool) for k in ("pneus", "sujo", "farois", "inclinacao")}
    for (car, st, a), c in cells.items():
        x, y, w, h = c["origem_na_folha"]
        src_halo = halo_of(im, cells[(car, "farois", a)]) if st in ("freando", "nitro") else None
        t, d, hl, inc = cell_masks(im, c, src_halo)
        full["inclinacao"][y:y + h, x:x + w] |= inc
        full["pneus"][y:y + h, x:x + w] |= t
        full["sujo"][y:y + h, x:x + w] |= d
        full["farois"][y:y + h, x:x + w] |= hl
    # disjuntas também entre células vizinhas (bordas de 1 px se tocam)
    full["sujo"] &= ~full["pneus"]
    full["farois"] &= ~(full["pneus"] | full["sujo"])
    layout = {"canvas": CANVAS, "guias": {}}
    for gi, pair in enumerate(PAIRS):
        rows = [c for c in cells.values() if c["carro"] in pair]
        y0 = min(c["origem_na_folha"][1] for c in rows)
        y1 = max(c["origem_na_folha"][1] + c["origem_na_folha"][3] for c in rows)
        # o bloco de cada carro, empilhados, centrados no quadro branco (sem escala)
        blocks = []
        for car in pair:
            rc = [c for c in rows if c["carro"] == car]
            by0 = min(c["origem_na_folha"][1] for c in rc)
            by1 = max(c["origem_na_folha"][1] + c["origem_na_folha"][3] for c in rc)
            blocks.append((by0, by1))
        H = sum(b1 - b0 for b0, b1 in blocks) + 40 * (len(blocks) - 1)
        W = im.shape[1]
        ox, oy = (CANVAS[0] - W) // 2, (CANVAS[1] - H) // 2
        name = f"lacuna1_{pair[0]}_{pair[1]}"
        base = np.full((CANVAS[1], CANVAS[0], 3), 255, np.uint8)
        masks = {k: np.zeros((CANVAS[1], CANVAS[0]), bool) for k in full}
        cy = oy
        places = []
        for b0, b1 in blocks:
            base[cy:cy + b1 - b0, ox:ox + W] = im[b0:b1]
            for k in full:
                masks[k][cy:cy + b1 - b0, ox:ox + W] = full[k][b0:b1]
            places.append({"folha_y": [b0, b1], "quadro_xy": [ox, cy]})
            cy += b1 - b0 + 40
        Image.fromarray(base).save(f"{out}/{name}_original.png")
        for k, mk in masks.items():
            g = base.copy(); g[mk] = PINK
            Image.fromarray(g).save(f"{out}/{name}_guia_{k}.png")
            Image.fromarray((mk * 255).astype(np.uint8)).save(f"{out}/{name}_mascara_{k}.png")
        layout["guias"][name] = {"carros": list(pair), "blocos": places,
                                 "px_mascara": {k: int(v.sum()) for k, v in masks.items()}}
    json.dump(layout, open(f"{out}/lacuna1_layout.json", "w"), indent=1)
    print(json.dumps(layout["guias"], indent=1))


if __name__ == "__main__":
    main(*sys.argv[1:4])
