"""Lacuna 1, pneus girando (decisão do usuário, 17h06): a FASE 1 é a que o GPT desenhou (sulcos
horizontais na borracha, guia em trios, coluna FASE 1); as fases 2 e 3 são a própria fase 1 do
GPT com as linhas descidas 1/3 e 2/3 do espaçamento, só dentro da borracha (contorno intacto):
cada pixel novo vem da mesma coluna, um período acima (as linhas são periódicas). Tudo em 4×
(a escala da guia) e depois de volta a 1× pela média dos blocos 4×4, só nos pixels da máscara de
pneus da célula. Fora dela, nada muda.
Saída: <out>/<carro>_<estado>_<ângulo>_fase<k>.png do tamanho do recorte da célula
(assets/sprites/ref_hd/cars/), transparente fora dos pneus + manifesto.
Uso: python3 -I build_tire_phases.py <folha.png> <cars_manifest.json> <layout_trios.json>
       <guia_trios.png> <gerada.png> <carro> <out>
"""
import json, sys, importlib.util
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

spec = importlib.util.spec_from_file_location("g", __file__.replace("build_tire_phases.py", "make_guides_cars.py"))
g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)


def align(G, O):
    Gl, Ol = G.mean(axis=2), O.mean(axis=2)
    best = min((np.abs(np.roll(np.roll(Gl, dy, 0), dx, 1) - Ol).mean(), dy, dx)
               for dy in range(-8, 9) for dx in range(-8, 9))
    return np.roll(np.roll(G, best[1], 0), best[2], 1), best


def spacing(tile, rub):
    cols = rub.mean(axis=0) > 0.6
    if cols.sum() < 4:
        return None
    rows = np.nonzero(rub[:, cols].mean(axis=1) > 0.6)[0]
    if len(rows) < 12:
        return None
    p = tile.mean(axis=2)[rows.min():rows.max() + 1][:, cols].mean(axis=1)
    p = p - p.mean()
    ks = range(14, min(32, len(p) - 2))
    ac = [np.dot(p[:-k], p[k:]) / (len(p) - k) for k in ks]
    if not ac:
        return None
    k = list(ks)[int(np.argmax(ac))]
    return None if k in (ks[0], ks[-1]) else k  # pico na borda da faixa = sem período claro


def shift_down(tile, rub, d, s):
    """Desce as linhas da borracha d px: em cada coluna, cada trecho contínuo de borracha recebe
    o pixel d acima; no alto do trecho (onde d acima já não é borracha) vem o pixel um período
    (s) mais abaixo, que tem a mesma fase das linhas. Contorno e lataria não entram."""
    out = tile.copy()
    h, w = rub.shape
    for x in range(w):
        col = rub[:, x]
        y = 0
        while y < h:
            if not col[y]:
                y += 1
                continue
            y0 = y
            while y < h and col[y]:
                y += 1
            y1 = y  # trecho [y0, y1)
            for yy in range(y0, y1):
                src = yy - d
                if src < y0:
                    src += s
                if y0 <= src < y1:
                    out[yy, x] = tile[src, x]
    return out


DEFAULT_S = 22  # mediana dos medidos no vermelho (4×), para borrachas baixas demais para medir


def main(sheet, man, layout, guide, gen, car, out):
    im = np.array(Image.open(sheet).convert("RGB"))
    cells = {(c["carro"], c["estado"], c["angulo"]): c for c in json.load(open(man))["celulas"]}
    E = json.load(open(layout))["carros"][car]["traseiros"]
    S = E["escala"]
    global DEFAULT_S
    O = np.array(Image.open(guide).convert("RGB")).astype(float)
    G, al = align(np.array(Image.open(gen).convert("RGB")).astype(float), O)
    overlays = {}
    info = {"gerada": gen.split("/")[-1], "alinhamento": [float(al[0]), al[1], al[2]], "ladrilhos": []}
    for t in E["ladrilhos"]:
        c = cells[(car, t["estado"], t["angulo"])]
        cx, cy, cw, ch = c["origem_na_folha"]
        tmask, _, _, _ = g.cell_masks(im, c, None)
        fx, fy, fw, fh = t["folha_xywh"]
        m1 = tmask[fy - cy:fy - cy + fh, fx - cx:fx - cx + fw]
        m4 = np.repeat(np.repeat(m1, S, 0), S, 1)
        x0, y0 = t["quadro_xy"][0]
        # borracha = escuro e sem cor NA FASE 1 DO GPT (o para-choque dele pode estar mais baixo
        # que no painel), dentro da máscara de pneus encolhida 1 px (o contorno fica)
        f1c = G[y0:y0 + fh * S, x0:x0 + fw * S]
        neutral = (f1c.max(axis=2) < 95) & (f1c.max(axis=2) - f1c.min(axis=2) < 35)
        rub4 = ndi.binary_erosion(m4, iterations=S) & ndi.binary_opening(neutral, iterations=1)
        x0, y0 = t["quadro_xy"][0]
        f1 = G[y0:y0 + fh * S, x0:x0 + fw * S]
        s = spacing(f1, rub4) or DEFAULT_S
        phases = [f1]
        for k in (1, 2):
            phases.append(shift_down(f1, rub4, int(round(k * s / 3)), s) if s else f1)
        key = (t["estado"], t["angulo"])
        for k, ph in enumerate(phases):
            small = ph.reshape(fh, S, fw, S, 3).mean(axis=(1, 3))
            ov = overlays.setdefault((key, k), np.zeros((ch, cw, 4), np.uint8))
            sub = ov[fy - cy:fy - cy + fh, fx - cx:fx - cx + fw]
            sub[m1, :3] = np.clip(np.round(small[m1]), 0, 255).astype(np.uint8)
            sub[m1, 3] = 255
        info["ladrilhos"].append({"estado": t["estado"], "angulo": t["angulo"], "folha_xywh": t["folha_xywh"],
                                  "espacamento_4x": s, "desloc_4x": [0, int(round(s / 3)) if s else 0,
                                                                     int(round(2 * s / 3)) if s else 0],
                                  "pixels_1x": int(m1.sum())})
    for ((st, a), k), ov in overlays.items():
        Image.fromarray(ov).save(f"{out}/{car}_{st}_{a}_fase{k + 1}.png")
    json.dump(info, open(f"{out}/{car}_traseiros_manifest.json", "w"), indent=1)
    sp = [l["espacamento_4x"] for l in info["ladrilhos"]]
    print(car, "ladrilhos", len(sp), "sem espaçamento medido:", sp.count(None), "espaçamentos:", sorted(set(sp), key=str))


if __name__ == "__main__":
    main(*sys.argv[1:8])
