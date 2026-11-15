"""Guias das lacunas 2 (ciclos da equipe) e 3 (cubo da roda visto de cima), para o GPT.

Lacuna 2: as 9 poses do painel pit_stop_conceito_referencia.png a 1,5× por vizinho (a escala do
jogo, Q23) no alto de um quadro 1536×1024 com o fundo liso do painel; embaixo, 4 faixas rosa
(seleção) onde o GPT desenha os ciclos (andar, correr, andar com pneu, andar com garrafa N2O),
virados para a direita (a esquerda é o espelho, Q6). Rótulos fora da seleção.
Lacuna 3: os 4 carros vistos de cima (recortes 1:1 do painel, Q24) a 2× por vizinho, sobre o
fundo do painel; seleção rosa nos 4 cantos de cada carro, onde o painel mostra o cubo quando o
pneu sai (tira "ESTADOS DO CARRO – TROCA DE PNEUS", copiada 1:1 embaixo como referência).
Uso: python3 -I make_guides_crew_hubs.py <pit_stop_conceito.png> <pit_pecas_dir> <saida_l2> <saida_l3>
"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw

PINK = (255, 0, 200)
CANVAS = (1536, 1024)


def nearest(a, s):
    h, w = a.shape[:2]
    H, W = round(h * s), round(w * s)
    ys = np.floor((np.arange(H) + 0.5) * h / H).astype(int)
    xs = np.floor((np.arange(W) + 0.5) * w / W).astype(int)
    return a[ys][:, xs]


def crew(panel, out):
    bg = tuple(int(v) for v in np.median(panel[300:330, 1000:1650].reshape(-1, 3), axis=0))
    row = nearest(panel[336:421, 995:1660], 1.5)
    canvas = np.zeros((CANVAS[1], CANVAS[0], 3), np.uint8); canvas[:] = bg
    canvas[20:20 + row.shape[0], 20:20 + row.shape[1]] = row
    orig = Image.fromarray(canvas.copy())
    guide = Image.fromarray(canvas)
    d = ImageDraw.Draw(guide); do = ImageDraw.Draw(orig)
    rows = []
    names = ["ANDAR (4 quadros)", "CORRER (4 quadros)", "ANDAR COM PNEU (4)", "ANDAR COM N2O (4)"]
    y = 20 + row.shape[0] + 30
    for n in names:
        box = (170, y, CANVAS[0] - 20, y + 185)
        d.rectangle(box, fill=PINK)
        for dd in (d, do):
            dd.text((20, y + 85), n, fill=(255, 255, 255))
        rows.append({"nome": n, "caixa": list(box)})
        y += 200
    orig.save(f"{out}/lacuna2_equipe_original.png")
    guide.save(f"{out}/lacuna2_equipe_guia.png")
    m = Image.new("L", CANVAS, 0); dm = ImageDraw.Draw(m)
    for r in rows:
        dm.rectangle(r["caixa"], fill=255)
    m.save(f"{out}/lacuna2_equipe_mascara.png")
    json.dump({"fundo_rgb": bg, "escala": 1.5, "poses_painel": [995, 336, 1660, 421], "faixas": rows},
              open(f"{out}/lacuna2_layout.json", "w"), indent=1, ensure_ascii=False)


def hubs(panel, pecas, out):
    bg = tuple(int(v) for v in np.median(panel[300:330, 1000:1650].reshape(-1, 3), axis=0))
    canvas = np.zeros((CANVAS[1], CANVAS[0], 3), np.uint8); canvas[:] = bg
    mask = np.zeros((CANVAS[1], CANVAS[0]), bool)
    places = {}
    for i, car in enumerate(["vermelho", "branco", "roxo", "azul"]):
        a = np.array(Image.open(f"{pecas}/carro_cima_{car}.png").convert("RGBA"))
        a2 = nearest(a, 2)
        h, w = a2.shape[:2]
        ox = 40 + (i % 2) * 740
        oy = 50 + (i // 2) * 380
        sub = canvas[oy:oy + h, ox:ox + w]
        al = a2[..., 3:4] / 255.0
        sub[:] = (a2[..., :3] * al + sub * (1 - al)).astype(np.uint8)
        boxes = []
        for fx in (0.10, 0.88):
            for fy in (0.04, 0.96):
                bw, bh = int(0.15 * w), int(0.30 * h)
                cx, cy = ox + int(fx * w), oy + int(fy * h)
                b = [cx - bw // 2, cy - bh // 2, cx + bw // 2, cy + bh // 2]
                mask[b[1]:b[3], b[0]:b[2]] = True
                boxes.append(b)
        places[car] = {"quadro_xy": [ox, oy], "escala": 2, "cantos": boxes}
    strip = panel[830:925, 20:860]
    canvas[CANVAS[1] - strip.shape[0] - 10:CANVAS[1] - 10, 40:40 + strip.shape[1]] = strip
    Image.fromarray(canvas).save(f"{out}/lacuna3_cubos_original.png")
    g = canvas.copy(); g[mask] = PINK
    Image.fromarray(g).save(f"{out}/lacuna3_cubos_guia.png")
    Image.fromarray((mask * 255).astype(np.uint8)).save(f"{out}/lacuna3_cubos_mascara.png")
    json.dump({"fundo_rgb": bg, "carros": places, "referencia_tira_painel": [20, 830, 860, 925]},
              open(f"{out}/lacuna3_layout.json", "w"), indent=1)


if __name__ == "__main__":
    panel = np.array(Image.open(sys.argv[1]).convert("RGB"))
    crew(panel, sys.argv[3])
    hubs(panel, sys.argv[2], sys.argv[4])
