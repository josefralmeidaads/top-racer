"""Medidor de combustível do painel (Q11) em 6 níveis (0 a 5 barras acesas), só com pixels
do próprio medidor: no painel ele tem 4 barras verdes acesas e a 5ª apagada. Barra apagada =
cópia da 5ª casa (apagada); 5ª acesa = cópia da 4ª casa (acesa). Nada desenhado.
Casas (x no 1:1): 15-24, 28-38, 42-52, 56-66, 70-79; linhas internas 13-30.
Saída: <pasta>/1x/medidor_<n>.png e <pasta>/medidor_<n>.png (1,5× vizinho, Q23).
Uso: python3 -I make_gauge_levels.py <item_medidor_1x.png> <pasta>
"""
import json, sys
import numpy as np
from PIL import Image

SLOTS = [(15, 24), (28, 38), (42, 52), (56, 66), (70, 79)]
Y0, Y1 = 13, 30


def nearest(a, scale=1.5):
    h, w = a.shape[:2]
    H, W = round(h * scale), round(w * scale)
    ys = np.floor((np.arange(H) + 0.5) * h / H).astype(int)
    xs = np.floor((np.arange(W) + 0.5) * w / W).astype(int)
    return a[ys][:, xs]


def main(src, out):
    a = np.array(Image.open(src).convert("RGBA"))
    off = a[Y0:Y1 + 1, SLOTS[4][0]:SLOTS[4][1] + 1]
    on5 = a[Y0:Y1 + 1, SLOTS[3][0]:SLOTS[3][0] + (SLOTS[4][1] - SLOTS[4][0] + 1)]
    info = {}
    for n in range(6):
        b = a.copy()
        changed = 0
        for i, (x0, x1) in enumerate(SLOTS):
            w = x1 - x0 + 1
            if i < n and i == 4:
                b[Y0:Y1 + 1, x0:x1 + 1] = on5; changed += on5[..., 0].size
            elif i >= n and i < 4:
                cols = np.minimum(np.arange(w), off.shape[1] - 1)  # casa 1 px mais larga: repete a última coluna
                b[Y0:Y1 + 1, x0:x1 + 1] = off[:, cols]; changed += w * (Y1 - Y0 + 1)
        Image.fromarray(b).save(f"{out}/1x/medidor_{n}.png")
        Image.fromarray(nearest(b)).save(f"{out}/medidor_{n}.png")
        info[n] = {"pixels_copiados_de_outra_casa": int(changed)}
    json.dump(info, open(f"{out}/medidor_manifest.json", "w"), indent=1)
    print(info)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
