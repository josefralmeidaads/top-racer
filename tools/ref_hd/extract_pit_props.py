"""Peças do box (Q26/Q27): bomba, mesa das garrafas (com as 2 garrafas) e as duas pilhas de
pneus, recortadas 1:1 do painel pit_stop_conceito_referencia.png pelo contorno preto (a calçada
não é escura), sem redesenhar nem recolorir.

- Bomba (Q27): só o corpo, o tampo com a alça e a base (retângulos medidos); as mangueiras e o
  bico pendurado ficam todos FORA das colunas do corpo (conferido linha a linha no painel),
  então nenhum pixel do corpo precisa ser completado.
- Mesa (Q26): o estrado vermelho + as 2 garrafas como peças separadas; o tampo escondido pelas
  garrafas é completado com o vermelho do próprio tampo (cada linha copia o pixel visível mais
  próximo da mesma linha). Desenhar as 2 garrafas na posição de origem refaz o painel.
- Pilhas (Q26, Q28): cada lado = monte da frente (2 pneus) + monte de trás (3). Os pneus que a
  equipe tira saem do monte de trás (3 -> 2 -> 1): o topo (face de cima do pneu) desce um
  degrau e a face nova é a própria face de cima, copiada; nada do monte da frente muda.
Saída: <pasta>/1x/*.png (1:1) e <pasta>/*.png a 1,5× por vizinho mais próximo (Q23), +
pit_props_manifest.json. Uso: python3 -I extract_pit_props.py <painel.png> <pasta_saida>
"""
import json, sys, os
from collections import deque
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

SCALE = 1.5


def nearest(a, scale):
    h, w = a.shape[:2]
    H, W = round(h * scale), round(w * scale)
    ys = np.floor((np.arange(H) + 0.5) * h / H).astype(int)
    xs = np.floor((np.arange(W) + 0.5) * w / W).astype(int)
    return a[ys][:, xs]


def calcada(c):
    L = c.mean(axis=2)
    sat = c.max(axis=2) - c.min(axis=2)
    return (L >= 70) & (sat < 60)


def interior(c):
    """Não alcançável da borda andando só pela calçada (abertura 3×3 contra frestas)."""
    bg = calcada(c)
    op = ndi.binary_opening(bg, structure=np.ones((3, 3), bool))
    lab, n = ndi.label(op)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    out = np.isin(lab, list(edge))
    out |= ndi.binary_dilation(out, structure=np.ones((3, 3), bool)) & bg
    return ~out


def rects_mask(shape, rects, ox, oy):
    m = np.zeros(shape, bool)
    for x0, y0, x1, y1 in rects:
        m[y0 - oy:y1 - oy + 1, x0 - ox:x1 - ox + 1] = True
    return m


def save(out, name, rgb, mask, man, origin, extra=None):
    ys, xs = np.nonzero(mask)
    t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.zeros((b - t, r - l, 4), np.uint8)
    sub = mask[t:b, l:r]
    rgba[sub, :3] = rgb[t:b, l:r][sub]
    rgba[sub, 3] = 255
    Image.fromarray(rgba).save(f"{out}/1x/{name}.png")
    big = nearest(rgba, SCALE)
    Image.fromarray(big).save(f"{out}/{name}.png")
    e = {"arquivo": f"{name}.png", "origem_no_painel": [int(origin[0] + l), int(origin[1] + t), int(r - l), int(b - t)],
         "escala": SCALE, "tamanho_no_jogo": [big.shape[1], big.shape[0]], "pixels_opacos_1x": int(sub.sum())}
    if extra:
        e.update(extra)
    man["pecas"].append(e)
    print(name, e["origem_no_painel"], extra or "")


def main(src, out):
    os.makedirs(out + "/1x", exist_ok=True)
    im = np.array(Image.open(src).convert("RGB")).astype(int)
    man = {"fonte": "pit_stop_conceito_referencia.png", "escala_jogo": SCALE, "pecas": []}

    # --- bomba (Q27) ---
    X0, Y0, X1, Y1 = 400, 462, 480, 592
    c = im[Y0:Y1, X0:X1]
    keep = rects_mask(c.shape[:2], [(432, 471, 452, 480), (416, 476, 461, 487), (413, 486, 463, 569),
                                   (406, 556, 470, 587)], X0, Y0)
    m = interior(c) & keep
    m = ndi.binary_opening(m, structure=np.ones((2, 2), bool)) | (m & ~calcada(c))
    save(out, "box_bomba", c, m, man, (X0, Y0), {"pixels_completados": 0})

    # --- mesa + garrafas (Q26) ---
    # medidas no painel: garrafas x 583-656, y 499-572 (fundo encosta no estrado); estrado
    # vermelho x ~578-660, y ~556-588 (tampo escondido pelas garrafas).
    X0, Y0, X1, Y1 = 570, 488, 668, 595
    c = im[Y0:Y1, X0:X1].copy()
    m = interior(c)
    lab, n = ndi.label(m)
    m = lab == 1 + int(np.argmax(ndi.sum(m, lab, range(1, n + 1))))
    yy, xx = np.mgrid[Y0:Y1, X0:X1]
    red = (c[..., 0] > c[..., 2] + 50) & (c[..., 0] > 110)
    bottle = m & (xx >= 583) & (xx <= 656) & (yy <= 572) & ~((yy >= 556) & red)
    # pontas soltas de contorno do estrado que ficaram do lado de fora das garrafas
    lb, nb = ndi.label(bottle)
    big = 1 + np.argsort(ndi.sum(bottle, lb, range(1, nb + 1)))[::-1][:2]
    bottle = np.isin(lb, big) if nb > 1 else bottle
    mesa = m & ~bottle & (yy >= 552)
    filled = 0
    mc = c.copy()
    # cada linha do tampo escondido copia UM pixel visível da mesma linha, sempre o do lado
    # direito (um lado só, para o tampo não sair em dois tons)
    xs_slab = np.nonzero(mesa[573 - Y0])[0]
    rows = []
    for y in range(556 - Y0, 573 - Y0):
        vis = np.nonzero(mesa[y] & red[y])[0]
        hid = [x for x in range(xs_slab.min() + 1, xs_slab.max()) if bottle[y, x]]
        if len(vis) and hid:
            k = vis.max()
            for x in hid:
                mc[y, x] = c[y, k]; mesa[y, x] = True; filled += 1
            rows.append(y)
    # linhas sem vermelho visível na mesma linha: copiam a linha de baixo já completada
    for y in range(572 - Y0, 555 - Y0, -1):
        for x in range(xs_slab.min() + 1, xs_slab.max()):
            if bottle[y, x] and not mesa[y, x] and mesa[y + 1, x] and (y + 1) in rows:
                mc[y, x] = mc[y + 1, x]; mesa[y, x] = True; filled += 1
                if y not in rows:
                    rows.append(y)
    # contorno de cima do tampo: a linha logo acima do vermelho completado copia o pixel escuro
    # do contorno lateral esquerdo da mesma linha
    if rows:
        y = min(rows) - 1
        dark = np.nonzero(m[y] & (c[y].mean(axis=1) < 50))[0]
        if len(dark):
            k = dark.min()
            red_cols = np.nonzero(mesa[y + 1])[0]
            for x in range(red_cols.min(), red_cols.max() + 1):
                if not mesa[y, x]:
                    mc[y, x] = c[y, k]; mesa[y, x] = True; filled += 1
        mesa[:y] &= ~((xx[:y] >= X0 + red_cols.min()) & (xx[:y] <= X0 + red_cols.max()))
    save(out, "box_mesa_vazia", mc, mesa, man, (X0, Y0), {"pixels_completados": filled})
    cols = np.nonzero(bottle.any(axis=0))[0]
    mid = 619 - X0
    for nm, sel in (("box_garrafa_esq", np.arange(m.shape[1]) <= mid), ("box_garrafa_dir", np.arange(m.shape[1]) > mid)):
        save(out, nm, c, bottle & sel[None, :], man, (X0, Y0))
    # prova: estrado (sem os completados) + garrafas = a peça do painel
    man["prova_mesa"] = {"pixels_da_peca": int(m.sum()), "fora_de_mesa_e_garrafas": int((m & ~mesa & ~bottle).sum())}
    json.dump(man, open(f"{out}/pit_props_manifest.json", "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])


# --- pilhas de pneus (Q26/Q28) ---
# (nome, caixa da pilha no painel, colunas do monte de trás, linha da faixa clara da face de
#  cima do monte de trás, monte da frente = caixa (x0, y0, x1, y1) que ele ocupa)
# (o monte de trás = tudo da pilha que não é o monte da frente, até a coluna final; a placa
#  amarela e preta à direita de cada pilha é do cenário do painel e fica de fora)
STACKS = [("box_pilha_esq", (12, 490, 145, 598), (30, 123), 529, (20, 521, 76, 598)),
          ("box_pilha_dir", (735, 490, 875, 598), (760, 851), 529, (750, 514, 799, 598))]


def stack_states(im, box, back_cols, face_hl, front_box, n_remove=2):
    X0, Y0, X1, Y1 = box
    c = im[Y0:Y1, X0:X1]
    m = interior(c)
    lab, n = ndi.label(m)
    m = lab == 1 + int(np.argmax(ndi.sum(m, lab, range(1, n + 1))))
    yy, xx = np.mgrid[Y0:Y1, X0:X1]
    m &= xx <= back_cols[1]
    fx0, fy0, fx1, fy1 = front_box
    front = m & (xx >= fx0) & (xx <= fx1) & (yy >= fy0) & (yy <= fy1)
    # o monte da frente é simétrico: do lado que encosta no monte de trás, o topo de cada coluna
    # é o da coluna espelhada do lado livre (senão o contorno do monte de trás fica preso nele)
    fc = np.nonzero(front.any(axis=0))[0]
    cx = (fc.min() + fc.max()) / 2.0
    for x in fc:
        if x > cx:
            xl = int(round(2 * cx - x))
            rows = np.nonzero(front[:, xl])[0]
            if len(rows):
                front[:rows.min(), x] = False
    back = m & ~front & (xx >= back_cols[0]) & (xx <= back_cols[1])
    top = np.nonzero(back.any(axis=1))[0].min()
    # degrau = deslocamento vertical que melhor sobrepõe a faixa da face à faixa de baixo
    L = c.mean(axis=2)
    bx = np.nonzero(back.any(axis=0))[0]
    cols = slice(bx.min() + 12, bx.max() - 8)
    prof = L[:, cols].mean(axis=1)
    f = face_hl - Y0
    best = min(range(14, 31), key=lambda d: np.abs(prof[f - 4:f + 3] - prof[f - 4 + d:f + 3 + d]).sum())
    states = [(c.copy(), m.copy())]
    cur, cm = c.copy(), m.copy()
    for k in range(n_remove):
        nc, nm = cur.copy(), cm.copy()
        reg = back & ~front
        sel = reg.copy()
        # só as colunas da face do pneu (na faixa clara da face), sem pontas do cenário
        fxs = np.nonzero(back[f])[0]
        sel &= (np.arange(sel.shape[1]) >= fxs.min() - 2)[None, :] & (np.arange(sel.shape[1]) <= fxs.max() + 2)[None, :]
        # limpa a parte de cima do monte de trás
        for y in range(top, top + (k + 1) * best):
            nm[y, reg[y]] = False
        # face de cima descida (k+1) degraus, copiada do original
        for y in range(top, f + 3):
            ty = y + (k + 1) * best
            if ty >= nm.shape[0]:
                continue
            cs = sel[y] & m[y]
            nc[ty, cs] = c[y, cs]
            nm[ty, cs] = True
        nc[front] = c[front]; nm[front] = True
        states.append((nc, nm))
        cur, cm = nc, nm
    return states, best, (X0, Y0)


def stacks_main(src, out):
    im = np.array(Image.open(src).convert("RGB")).astype(int)
    man = json.load(open(f"{out}/pit_props_manifest.json"))
    for name, box, back_cols, face_hl, front_box in STACKS:
        states, d, org = stack_states(im, box, back_cols, face_hl, front_box)
        for k, (c, m) in enumerate(states):
            moved = int((m & np.any(c != im[box[1]:box[3], box[0]:box[2]], axis=2)).sum()) if k else 0
            save(out, f"{name}_{5 - k}", c, m, man, org, {"degrau_px": d, "pneus": 5 - k,
                                                         "pixels_vindos_de_outra_linha": moved})
    json.dump(man, open(f"{out}/pit_props_manifest.json", "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__" and len(sys.argv) > 3 and sys.argv[3] == "--pilhas":
    stacks_main(sys.argv[1], sys.argv[2])
