"""Recorta as peças vivas do pit 1:1 do painel pit_stop_conceito_referencia.png, sem
redesenhar nem recolorir: cada pixel da peça é copiado como está e só o fundo do painel
(escuro e azulado, ~(12,10,22), com grade fraca) vira transparência.

Corte: o que é alcançável da borda da região passando só por fundo (abertura 3×3 para não
entrar por frestas; a borda de 1 px comida pela abertura volta onde é fundo). O contorno
das peças é quase preto e neutro (não azulado), então o flood para nele.
Saída: <pasta>/1x/<nome>.png (fonte da verdade) e <pasta>/<nome>.png ampliado 1,5× por
vizinho mais próximo (Q23), + pit_pieces_manifest.json (origem no painel, tamanho, pé).
Uso: python3 -I extract_pit_pieces.py <painel.png> <pasta_saida>
"""
import json, sys, os
from collections import deque
import numpy as np
from PIL import Image
from scipy import ndimage

SCALE = 1.5
# (grupo, nome, caixa x0,y0,x1,y1 no painel, escala). Caixas medidas no painel: só a peça,
# sem rótulo nem moldura; dentro delas valem os componentes com 40+ pixels.
CREW_X = [(1003, 1052), (1081, 1125), (1148, 1211), (1231, 1285), (1306, 1359), (1378, 1438),
          (1455, 1519), (1528, 1581), (1590, 1650)]
CREW = ["parado", "andar", "correr", "agachar", "pegar_pneu", "trocar_pneu", "abastecer", "nitro",
        "sinalizar"]
PIECES = [("equipe", n, (x0, 342, x1, 417), SCALE) for n, (x0, x1) in zip(CREW, CREW_X)] + [
    ("item", "pneu", (998, 500, 1064, 562), SCALE),
    ("item", "pneu_pino", (1090, 500, 1158, 562), SCALE),
    ("item", "n2o_cheio", (1186, 496, 1234, 562), SCALE),
    ("item", "n2o_vazio", (1259, 496, 1309, 562), SCALE),
    ("item", "bico", (1328, 498, 1420, 562), SCALE),
    ("item", "medidor", (1438, 504, 1541, 562), SCALE),
    ("carro_cima", "vermelho", (36, 100, 408, 247), 1.0),
    ("carro_cima", "branco", (446, 100, 818, 247), 1.0),
    ("carro_cima", "roxo", (856, 100, 1228, 247), 1.0),
    ("carro_cima", "azul", (1264, 100, 1642, 247), 1.0),
]


def nearest(a, scale):
    """Vizinho mais próximo pelo centro do pixel: cada pixel de saída copia um pixel da
    entrada (sem cor nova); com 1,5× cada pixel vira 1 ou 2 de largura/altura."""
    h, w = a.shape[:2]
    H, W = round(h * scale), round(w * scale)
    ys = np.floor((np.arange(H) + 0.5) * h / H).astype(int)
    xs = np.floor((np.arange(W) + 0.5) * w / W).astype(int)
    return a[ys][:, xs]


def is_bg(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return (b - r >= 4) & (np.maximum(np.maximum(r, g), b) <= 48)


def exterior(c):
    bg = is_bg(c)
    opened = ndimage.binary_opening(bg, structure=np.ones((3, 3), bool))
    h, w = bg.shape
    seen = np.zeros((h, w), bool)
    q = deque()
    for y in range(h):
        for x in (0, w - 1):
            if opened[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if opened[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and opened[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    return seen | (ndimage.binary_dilation(seen, structure=np.ones((3, 3), bool)) & bg)


def main(src, out):
    os.makedirs(out + "/1x", exist_ok=True)
    im = np.array(Image.open(src).convert("RGB")).astype(int)
    man = {"fonte": "pit_stop_conceito_referencia.png", "escala_jogo": SCALE, "pecas": []}
    for group, name, (x0, y0, x1, y1), scale in PIECES:
        c = im[y0:y1, x0:x1]
        m = ~exterior(c)
        lab, nl = ndimage.label(m, structure=np.ones((3, 3), bool))
        sizes = ndimage.sum(m, lab, range(1, nl + 1))
        pm = np.isin(lab, 1 + np.nonzero(sizes >= 40)[0])
        if group == "carro_cima":
            # só o carro: o maior componente e o que estiver dentro da caixa dele (espelhos);
            # o logotipo e o nome da marca, embaixo, ficam de fora
            big = 1 + int(np.argmax(sizes))
            by, bx = ndimage.find_objects(lab)[big - 1]
            keep = np.zeros_like(pm)
            for i, sl in enumerate(ndimage.find_objects(lab)):
                if sl is None or sizes[i] < 40:
                    continue
                if i + 1 != big and sl[0].stop >= c.shape[0]:
                    continue  # encosta embaixo: é o logotipo/nome da marca
                if sl[0].start >= by.start - 4 and sl[0].stop <= by.stop + 4 and \
                        sl[1].start >= bx.start - 4 and sl[1].stop <= bx.stop + 4:
                    keep |= lab == i + 1
            pm = keep
        ys, xs = np.nonzero(pm)
        t, btm, a, b = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        touches = [k for k, v in (("cima", t == 0), ("baixo", btm == c.shape[0]),
                                  ("esq", a == 0), ("dir", b == c.shape[1])) if v]
        pm = pm[t:btm, a:b]
        px = c[t:btm, a:b]
        rgba = np.zeros(pm.shape + (4,), np.uint8)
        rgba[pm, :3] = px[pm]
        rgba[pm, 3] = 255
        full = f"{group}_{name}"
        img = Image.fromarray(rgba)
        img.save(f"{out}/1x/{full}.png")
        w, h = img.size
        big = Image.fromarray(nearest(rgba, scale)) if scale != 1.0 else img
        big.save(f"{out}/{full}.png")
        man["pecas"].append({"arquivo": f"{full}.png", "grupo": group, "nome": name,
                             "origem_no_painel": [int(x0 + a), int(y0 + t), int(b - a), int(btm - t)],
                             "escala": scale, "tamanho_no_jogo": list(big.size),
                             "pixels_opacos_1x": int(pm.sum()), "encosta_na_caixa": touches})
        print(full, b - a, "x", btm - t, "->", big.size, "encosta:", touches)
    with open(f"{out}/pit_pieces_manifest.json", "w") as f:
        json.dump(man, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
