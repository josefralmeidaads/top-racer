"""Extrai os carros da folha de referência de alta fidelidade SEM perder qualidade.

Fonte: carros_sprite_sheet_CONCEITO_ALTA_QUALIDADE.png (1199x1312, fundo branco):
4 carros (vermelho, branco, roxo, azul) x 4 estados (normal, freando, faróis, nitro)
x 5 ângulos (forte esq., leve esq., reto, leve dir., forte dir.).

Nada é redimensionado nem repintado: cada pixel do carro é copiado como está. Só o fundo
branco sai, por "cor para alfa" (a cor sobre branco é desfeita: brilho, chama e halo ficam
semitransparentes com a cor original), e só na região de fora do contorno do carro
(preenchimento a partir da borda da célula), para o interior nunca ficar transparente.
Determinístico. Uso: python3 extract_cars.py <folha.png> <pasta_saida>
"""
import json, sys
from collections import deque
import numpy as np
from PIL import Image

IDS = ["vermelho", "branco", "roxo", "azul"]
STATES = ["normal", "freando", "farois", "nitro"]


def runs(v, th):
    out, start = [], None
    for i, x in enumerate(v):
        if x > th and start is None:
            start = i
        if x <= th and start is not None:
            out.append((start, i)); start = None
    if start is not None:
        out.append((start, len(v)))
    return out


def exterior(cell):
    """Máscara do que está fora do contorno: alcançável da borda passando só por pixels
    claros (fundo, brilho, chama). O contorno escuro do desenho fecha o carro."""
    h, w, _ = cell.shape
    lum = 0.299 * cell[..., 0] + 0.587 * cell[..., 1] + 0.114 * cell[..., 2]
    passable = lum > 150
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if passable[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if passable[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and passable[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    return seen


def color_to_alpha(rgb):
    """Desfaz a cor sobre branco: a = maior distância ao branco; cor = (c - (1-a)*255)/a."""
    c = rgb.astype(np.float64)
    a = np.max(255.0 - c, axis=-1) / 255.0
    safe = np.maximum(a, 1e-6)[..., None]
    fg = (c - (1.0 - a[..., None]) * 255.0) / safe
    return np.clip(fg, 0, 255), a


def main(src, out_dir):
    im = np.array(Image.open(src).convert("RGB"))
    near_white = im.min(axis=2) > 232
    blocks = [r for r in runs((~near_white).sum(axis=1), 3) if r[1] - r[0] > 5]
    columns = [r for r in runs((~near_white).sum(axis=0), 3) if r[1] - r[0] > 5]
    manifest = {"fonte": src.split("/")[-1], "estados": STATES, "angulos": 5, "celulas": []}
    for ci, (by0, by1) in enumerate(blocks):
        # as 4 linhas do carro: cortes nas linhas com menos tinta perto de 1/4, 1/2 e 3/4
        # (os brilhos encostam de uma linha na outra, então não há vão branco limpo)
        ink = (im[by0:by1].min(axis=2) < 140).sum(axis=1)
        h = by1 - by0
        cuts = [0]
        for k in (1, 2, 3):
            lo, hi = h * k // 4 - h // 10, h * k // 4 + h // 10
            cuts.append(lo + int(np.argmin(ink[lo:hi])))
        cuts.append(h)
        sub = [(cuts[k], cuts[k + 1]) for k in range(4)]
        for si, (sy0, sy1) in enumerate(sub):
            for ai, (cx0, cx1) in enumerate(columns):
                # célula com folga para os brilhos (até o meio do vão vizinho)
                y0 = by0 + sy0 if si > 0 else max(by0 - 6, 0)
                y1 = by0 + sy1 if si < 3 else min(by1 + 6, im.shape[0])
                x0, x1 = max(cx0 - 10, 0), min(cx1 + 10, im.shape[1])
                cell = im[y0:y1, x0:x1]
                ext = exterior(cell)
                fg, a = color_to_alpha(cell)
                rgba = np.zeros(cell.shape[:2] + (4,), np.uint8)
                rgba[..., :3] = cell
                rgba[..., 3] = 255
                rgba[ext, :3] = fg[ext].round().astype(np.uint8)
                rgba[ext, 3] = (a[ext] * 255).round().astype(np.uint8)
                rgba[ext & (a < 0.035), 3] = 0
                # corpo opaco (sem brilho) para a âncora: pé do carro no meio de baixo
                body = ~ext
                ys, xs = np.nonzero(body)
                name = "%s_%s_%d.png" % (IDS[ci], STATES[si], ai)
                Image.fromarray(rgba).save(out_dir + "/" + name)
                manifest["celulas"].append({
                    "arquivo": name, "carro": IDS[ci], "estado": STATES[si], "angulo": ai,
                    "origem_na_folha": [x0, y0, x1 - x0, y1 - y0],
                    "corpo": [int(xs.min()), int(ys.min()), int(xs.max() + 1), int(ys.max() + 1)],
                    "pe": [int((xs.min() + xs.max() + 1) // 2), int(ys.max() + 1)],
                })
    with open(out_dir + "/cars_manifest.json", "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    print("células:", len(manifest["celulas"]))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
