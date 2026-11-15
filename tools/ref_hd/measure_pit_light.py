"""Fator de luz do clima para as peças vivas do pit (Q25), medido no próprio painel de climas
(climas_pit_stop_referencia.png): em cada cena, os mesmos objetos (bomba, garrafas, armário,
monitor, caixote) aparecem pintados sob a luz daquele clima. Fator por canal = média da cena /
média da cena de dia (árido), nos pixels desses objetos, depois de alinhar a cena com a de dia
(deslocamento de até ±4 px que melhor casa as bordas). Os arquivos das peças ficam intactos:
o jogo só multiplica a cor ao desenhar (modulate).
Uso: python3 -I measure_pit_light.py <climas_pit_stop.png> <saida.json>
"""
import json, sys
import numpy as np
from PIL import Image

W, H = 370, 170
CELLS = {"arido": (14, 262), "tarde": (398, 262), "noite": (773, 262), "escuro": (1153, 262),
         "chuva": (14, 445), "tempestade": (399, 445), "gelo": (772, 445), "gelo_noite": (1153, 445)}
OBJ = [(134, 108, 241, 168), (240, 116, 294, 166), (66, 108, 108, 166), (112, 110, 146, 166),
       (296, 128, 330, 166)]


def cell(im, k):
    x, y = CELLS[k]
    return im[y:y + H, x:x + W].astype(float)


def edges(a):
    L = a.mean(axis=2)
    return np.abs(np.diff(L, axis=0))[:, :-1] + np.abs(np.diff(L, axis=1))[:-1]


def main(src, out):
    im = np.array(Image.open(src).convert("RGB"))
    day = cell(im, "arido")
    mask = np.zeros((H, W), bool)
    for x0, y0, x1, y1 in OBJ:
        mask[y0:y1, x0:x1] = True
    mask[:6] = mask[-6:] = False; mask[:, :6] = mask[:, -6:] = False
    res = {}
    for k in CELLS:
        c = cell(im, k)
        best, bd = (0, 0), 1e18
        ed, ec = edges(day), edges(c)
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                a = ed[6:-6, 6:-6]; b = np.roll(np.roll(ec, -dy, 0), -dx, 1)[6:-6, 6:-6]
                d = np.abs(a - b).sum()
                if d < bd:
                    bd, best = d, (dy, dx)
        cs = np.roll(np.roll(c, -best[0], 0), -best[1], 1)
        m = mask & (day.mean(axis=2) > 40)  # contorno preto não diz nada da luz
        f = cs[m].mean(axis=0) / day[m].mean(axis=0)
        res[k] = {"fator_rgb": [round(float(v), 3) for v in f], "alinhamento_dy_dx": list(best)}
        print(k, res[k])
    json.dump({"fonte": "climas_pit_stop_referencia.png", "metodo": __doc__.split("\n")[1:6], "climas": res},
              open(out, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
