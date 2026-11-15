"""Fundos do pit por clima, tirados dos painéis de clima (climas_pit_stop_referencia.png).

Cada uma das 8 cenas é usada como está; só saem as partes que viram peças vivas no jogo
(rótulo escrito, carro, equipe, bomba com mangueira, garrafas N2O com a base, pilha de pneus
da esquerda). O chão que elas escondiam é refeito copiando o padrão da própria cena
(período horizontal de cada faixa: céu, pista, faixa amarela, calçada), nunca inventado.
Nada é redimensionado aqui (a ampliação 3x exata é feita no jogo/demo).
Uso: python3 extract_pit_bg.py <climas_pit_stop.png> <saida> [--debug]
"""
import json, sys
import numpy as np
from PIL import Image

W, H = 370, 170
CELLS = {  # origem de cada cena no painel (medida por correlação de bordas)
    "arido": (14, 262), "tarde": (398, 262), "noite": (773, 262), "escuro": (1153, 262),
    "chuva": (14, 445), "tempestade": (399, 445), "gelo": (772, 445), "gelo_noite": (1153, 445),
}
# regiões removidas (x0, y0, x1, y1), relativas à origem da cena
REMOVE = {
    "rotulo": (0, 0, 165, 26),
    "carro": (150, 53, 251, 93),
    "equipe": (146, 92, 255, 136),
    "bomba": (134, 108, 241, 168),
    "garrafas": (240, 116, 294, 166),
    "pneus": (3, 112, 62, 168),
}
# objetos que ficam no fundo (não servem de fonte para a reconstrução)
KEEP = {"armario": (66, 108, 108, 166), "monitor": (112, 110, 146, 166),
        "caixote": (296, 128, 330, 166), "poste": (290, 20, 352, 168),
        "texto_pit": (40, 52, 115, 95), "texto_01": (262, 55, 300, 92),
        "colchete_esq": (138, 48, 150, 98), "colchete_dir": (250, 48, 262, 98),
        "moldura": (0, 166, 370, 170)}
BANDS = [(0, 38), (38, 92), (92, 104), (104, 168)]  # céu, pista, faixa, calçada


def quilt_fill(img, hole, forbid, rows, block=5, reach=6):
    """Preenche `hole` (só nas linhas `rows`) por blocos: cada bloco escondido, das bordas
    para dentro, recebe o bloco limpo da própria cena (mesma altura +- reach) cujas partes já
    conhecidas mais combinam com as dele. Textura copiada da cena, não inventada."""
    h, w, _ = img.shape
    y0, y1 = rows
    work = img.astype(np.float32)
    known = ~hole
    bad = hole | forbid
    # candidatos: posições (sy, sx) de blocos totalmente limpos
    cand = []
    for sy in range(max(0, y0 - reach), min(h - block, y1 + reach - block) + 1):
        for sx in range(0, w - block + 1):
            if not bad[sy:sy + block, sx:sx + block].any():
                cand.append((sy, sx))
    cand = np.array(cand)
    patches = np.stack([work[sy:sy + block, sx:sx + block] for sy, sx in cand])
    todo = hole.copy(); todo[:y0] = False; todo[y1:] = False
    while todo.any():
        # bloco a preencher: o pixel faltante com mais vizinhos conhecidos
        ys, xs = np.nonzero(todo)
        kn = known.astype(np.int32)
        score = np.zeros(len(ys))
        pad = np.pad(kn, 1)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                score += pad[ys + 1 + dy, xs + 1 + dx]
        i = int(np.argmax(score))
        ty = int(np.clip(ys[i] - block // 2, 0, h - block))
        tx = int(np.clip(xs[i] - block // 2, 0, w - block))
        tgt = work[ty:ty + block, tx:tx + block]
        m = known[ty:ty + block, tx:tx + block].astype(np.float32)[..., None]
        r = reach
        near = np.abs(cand[:, 0] - ty) <= r
        while not near.any():
            r *= 2
            near = np.abs(cand[:, 0] - ty) <= r
        sub = patches[near]
        if m.sum() > 0:
            d = (((sub - tgt) ** 2) * m).sum(axis=(1, 2, 3))
        else:
            d = np.zeros(len(sub))
        best = sub[int(np.argmin(d))]
        fill = ~known[ty:ty + block, tx:tx + block]
        tgt[fill] = best[fill]
        known[ty:ty + block, tx:tx + block] = True
        todo[ty:ty + block, tx:tx + block] = False
    img[:] = np.clip(work.round(), 0, 255).astype(np.uint8)


def dash_fill(img, hole, forbid, rows):
    """Faixa amarela tracejada: acha o período dos traços nas colunas limpas e copia cada
    pixel escondido do mesmo ponto do traço vizinho (x +- k*p)."""
    y0, y1 = rows
    h, w, _ = img.shape
    c = img[y0:y1].astype(int)
    yellow = ((c[..., 0] > 150) & (c[..., 1] > 110) & (c[..., 2] < 110)).sum(axis=0).astype(float)
    ok = ~hole[y0:y1].any(axis=0)
    ok[330:356] = False  # coluna do poste
    best = None
    for p in range(14, 80):
        v = ok[:-p] & ok[p:]
        if v.sum() < 20:
            continue
        err = (np.abs(yellow[:-p] - yellow[p:]) * v).sum() / v.sum()
        if best is None or err < best[0]:
            best = (err, p)
    p = best[1]
    for y in range(y0, y1):
        for x in range(w):
            if not hole[y, x]:
                continue
            for k in range(1, 20):
                done = False
                for sx in (x - k * p, x + k * p):
                    if 0 <= sx < w and ok[sx]:
                        img[y, x] = img[y, sx]; done = True; break
                if done:
                    break
    return p


def label_width(img):
    """Largura do rótulo escrito no canto de cima à esquerda: até onde a faixa y 4..20 tem o
    fundo escuro e azulado do rótulo (o céu é mais claro ou mais variado)."""
    band = img[4:21].astype(int)
    dark = (band.max(axis=2) < 90).mean(axis=0) > 0.45
    x = 0
    gap = 0
    for i, d in enumerate(dark):
        if d:
            x = i; gap = 0
        else:
            gap += 1
            if gap > 12 and i > 40:
                break
    return x + 6


def main(src, out_dir, debug):
    pan = np.array(Image.open(src).convert("RGB"))
    info = {"fonte": src.split("/")[-1], "tamanho": [W, H], "removido": REMOVE, "fica": KEEP, "cenas": {}}
    dbg = []
    for name, (ox, oy) in CELLS.items():
        img = pan[oy:oy + H, ox:ox + W].copy()
        hole = np.zeros((H, W), bool)
        forbid = np.zeros((H, W), bool)
        remove = dict(REMOVE)
        remove["rotulo"] = (0, 0, label_width(img), 26)
        for x0, y0, x1, y1 in remove.values():
            hole[y0:y1, x0:x1] = True
        for x0, y0, x1, y1 in KEEP.values():
            forbid[y0:y1, x0:x1] = True
        forbid &= ~hole
        # as listras amarelas/pretas e o brilho dos objetos não servem de fonte na calçada
        c = img.astype(int)
        strong = (c[..., 0] > 170) & (c[..., 1] > 130) & (c[..., 2] < 90)
        side_forbid = forbid | strong
        quilt_fill(img, hole, forbid, BANDS[0])
        quilt_fill(img, hole, forbid, BANDS[1])
        dash_fill(img, hole, forbid, BANDS[2])
        quilt_fill(img, hole, side_forbid, BANDS[3], block=7, reach=4)
        periods = remove["rotulo"][2]
        Image.fromarray(img).save("%s/pit_bg_%s.png" % (out_dir, name))
        info["cenas"][name] = {"origem": [ox, oy], "largura_rotulo": periods}
        if debug:
            orig = pan[oy:oy + H, ox:ox + W].copy()
            m = orig.copy(); m[hole] = (orig[hole] * 0.4 + np.array([255, 0, 255]) * 0.6).astype(np.uint8)
            dbg.append(np.concatenate([m, img], axis=1))
    with open(out_dir + "/pit_bg_manifest.json", "w", encoding="utf-8") as f:
        json.dump(info, f, ensure_ascii=False, indent=1)
    if debug:
        Image.fromarray(np.concatenate(dbg, axis=0)).save(out_dir + "/debug_pit_bg.png")
    print("fundos:", len(CELLS))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], "--debug" in sys.argv)
