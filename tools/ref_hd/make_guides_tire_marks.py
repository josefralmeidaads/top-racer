"""Lacuna 1, pneus girando — fases 2 e 3 pelo GPT, uma por geração (decisão do usuário, 17h09:
o deslocamento por código deixou ruído; o GPT faz melhor). Base: a FASE 1 aprovada do GPT (cada
pneu como ele desenhou, 4×, copiado sem mexer). Ao lado de cada pneu, nas margens brancas,
marquinhas rosa na altura exata onde cada sulco horizontal deve ficar na fase pedida: as linhas
da fase 1 descidas 1/3 (fase 2) ou 2/3 (fase 3) do espaçamento medido. As marcas ficam fora do
pneu (são descartadas); do resultado entra só a máscara de pneus.
Uso: python3 -I make_guides_tire_marks.py <layout_trios.json> <guia_trios.png> <fase1_gpt.png>
       <carro> <saida_dir>
"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

PINK = (255, 0, 200)
CANVAS = (1536, 1024)
M, GAP, TOP = 14, 8, 30


def align(G, O):
    Gl, Ol = G.mean(axis=2), O.mean(axis=2)
    b = min((np.abs(np.roll(np.roll(Gl, dy, 0), dx, 1) - Ol).mean(), dy, dx) for dy in range(-8, 9) for dx in range(-8, 9))
    return np.roll(np.roll(G, b[1], 0), b[2], 1)


def lines_of(tile):
    """Linhas escuras da borracha da fase 1 do GPT: período pela autocorrelação do perfil
    vertical (7–32 px a 4×, o menor pico forte) e fase pelo pente que cai nos pontos mais escuros. Borracha = linhas
    abaixo da última com lataria colorida, onde a maior parte das colunas é escura e sem cor."""
    neutral = (tile.max(axis=2) < 95) & (tile.max(axis=2) - tile.min(axis=2) < 35)
    colored = (tile.max(axis=2) - tile.min(axis=2)) > 80
    cols = neutral.mean(axis=0) > 0.5
    if cols.sum() < 4:
        return None, None, None
    col_rows = np.nonzero(colored[:, cols].mean(axis=1) > 0.15)[0]
    start = col_rows.max() + 2 if len(col_rows) else 0
    rows = [y for y in np.nonzero(neutral[:, cols].mean(axis=1) > 0.5)[0] if y >= start]
    if len(rows) < 12:
        return None, None, None
    y0, y1 = min(rows), max(rows)
    p = tile.mean(axis=2)[y0:y1 + 1][:, cols].mean(axis=1)
    q = p - p.mean()
    ks = list(range(7, min(33, len(q) - 2)))
    if not ks:
        return None, (int(y0), int(y1)), None
    ac = [np.dot(q[:-k], q[k:]) / (len(q) - k) for k in ks]
    # o menor período com correlação forte (os múltiplos dele também correlacionam)
    peaks = [ks[i] for i in range(1, len(ac) - 1) if ac[i] >= ac[i - 1] and ac[i] >= ac[i + 1] and ac[i] > 0.5 * max(ac)]
    s = float(peaks[0]) if peaks else None
    sp = s or 10.0
    phi = min(range(int(sp)), key=lambda f: np.mean([p[int(round(f + j * sp))] for j in range(int(len(p) // sp) + 1)
                                                     if int(round(f + j * sp)) < len(p)]))
    lines = []
    y = phi
    while y < len(p):
        lines.append(int(y0 + round(y)))
        y += sp
    return lines, (int(y0), int(y1)), s


def main(layout, guide, gen, car, out):
    E = json.load(open(layout))["carros"][car]["traseiros"]
    S = E["escala"]
    O = np.array(Image.open(guide).convert("RGB")).astype(float)
    G = align(np.array(Image.open(gen).convert("RGB")).astype(float), O)
    tiles = []
    for t in E["ladrilhos"]:
        fw, fh = t["folha_xywh"][2:]
        x0, y0 = t["quadro_xy"][0]
        tile = G[y0:y0 + fh * S, x0:x0 + fw * S]
        ln, rub, s = lines_of(tile)
        tiles.append((t, tile, ln, rub, s))
    meds = [s for _, _, _, _, s in tiles if s]
    s_med = float(np.median(meds)) if meds else 22.0
    info = {"carro": car, "espacamento_mediano_4x": s_med, "fases": {}}
    for fase, frac in ((2, 1 / 3), (3, 2 / 3)):
        canvas = Image.new("RGB", CANVAS, "white")
        d = ImageDraw.Draw(canvas)
        d.text((8, 8), f"FASE {fase}: sulcos na altura das marcas rosa", fill=(0, 0, 0))
        cx, cy, shelf = M + 2, TOP, 0
        placed = []
        for t, tile, ln, rub, s in sorted(tiles, key=lambda z: -z[1].shape[0]):
            h, w = tile.shape[:2]
            if cx + w + M + 2 > CANVAS[0]:
                cx, cy, shelf = M + 2, cy + shelf + GAP, 0
            canvas.paste(Image.fromarray(np.clip(tile, 0, 255).astype(np.uint8)), (cx, cy))
            targets = []
            if ln and rub:
                sp = s or s_med
                dd = sp * frac
                first = ln[0] + dd
                while first - sp >= rub[0]:
                    first -= sp
                y = first
                while y <= rub[1]:
                    targets.append(int(round(y)))
                    y += sp
            for ty in targets:
                d.rectangle([cx - M, cy + ty - 1, cx - 3, cy + ty + 1], fill=PINK)
                d.rectangle([cx + w + 2, cy + ty - 1, cx + w + M - 1, cy + ty + 1], fill=PINK)
            placed.append({"estado": t["estado"], "angulo": t["angulo"], "folha_xywh": t["folha_xywh"],
                           "quadro_xy": [cx, cy], "linhas_fase1": [int(v) for v in ln] if ln else None, "alvos": targets})
            cx += w + 2 * M + GAP; shelf = max(shelf, h)
        assert cy + shelf <= CANVAS[1], "não coube"
        canvas.save(f"{out}/lacuna1_pneus_{car}_fase{fase}_guia.png")
        info["fases"][fase] = placed
        print(car, "fase", fase, "ladrilhos", len(placed), "sem marcas:", sum(1 for p in placed if not p["alvos"]))
    json.dump(info, open(f"{out}/lacuna1_pneus_{car}_marcas.json", "w"), indent=1)


if __name__ == "__main__":
    main(*sys.argv[1:6])
