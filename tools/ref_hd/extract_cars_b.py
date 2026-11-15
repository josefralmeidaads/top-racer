"""Extrai as traseiras grandes (opção B) do painel carros_quatro_modelos_referencia.png
SEM redesenhar, reduzir nem recolorir: cada pixel do carro é copiado como está.

O fundo do painel é quase preto (~(12,10,22), com uma grade azulada fraca), igual ao
contorno e aos pneus; por isso o corte é feito assim:
1. "Corpo" = o que não é alcançável da borda passando por pixels de fundo (escuros e
   azulados), com abertura 3x3 para não entrar por frestas, e cada linha preenchida entre
   o primeiro e o último pixel do carro (o escuro de baixo do carro, entre os pneus, fica).
   A máscara do corpo vem do estado NORMAL (sem brilhos) e é alinhada nos outros estados.
2. Pixels do corpo: copiados 1:1 e opacos (<carro>_<estado>.png).
3. Fora do corpo (halo da freada, fachos dos faróis): camada de luz aditiva
   (<carro>_<estado>_luz.png) = max(pixel - fundo, 0), só onde passa de LIGHT_MIN.
   Sobre o fundo do próprio painel, corpo + luz reconstrói o painel (prova no final).
Uso: python3 -I extract_cars_b.py <painel.png> <pasta_saida>
"""
import json, sys
from collections import deque
import numpy as np
from PIL import Image
from scipy import ndimage

IDS = ["vermelho", "branco", "roxo", "azul"]
STATES = ["normal", "freando", "farois"]
QUAD = {"vermelho": (0, 0), "branco": (768, 0), "roxo": (0, 512), "azul": (768, 512)}
# faixas x (relativas ao quadrante) de cada estado e faixa y da linha das traseiras
SLOTS_X = [(145, 335), (335, 540), (540, 756)]
SLOT_Y = (39, 143)
BG = np.array([12, 10, 22])
LIGHT_MIN = 18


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
        for x in range(w):
            if (y in (0, h - 1) or x in (0, w - 1)) and opened[y, x]:
                seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and opened[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    # devolve a borda de 1 px que a abertura comeu, só onde é fundo
    seen = seen | (ndimage.binary_dilation(seen, structure=np.ones((3, 3), bool)) & bg)
    return seen


def body_mask(c):
    m = ~exterior(c)
    lab, n = ndimage.label(m)
    if n == 0:
        return m
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    m = lab == (1 + int(np.argmax(sizes)))
    out = np.zeros_like(m)
    for y in range(m.shape[0]):
        xs = np.nonzero(m[y])[0]
        if xs.size:
            out[y, xs[0]:xs[-1] + 1] = True
    return out


def shift_img(a, dy, dx):
    """Desloca sem dar a volta (o que sai some, o que entra é zero)."""
    out = np.zeros_like(a)
    h, w = a.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = a[ys, xs]
    return out


def best_shift(ref, refmask, img):
    best, arg = None, (0, 0)
    for dy in range(-6, 7):
        for dx in range(-30, 31):
            sh = shift_img(img, dy, dx)
            m = shift_img(refmask, dy, dx)
            d = np.abs(sh - ref)[m].mean()
            if best is None or d < best:
                best, arg = d, (dy, dx)
    return arg, best


def main(src, out_dir):
    im = np.array(Image.open(src).convert("RGB")).astype(int)
    man = {"fonte": "carros_quatro_modelos_referencia.png", "estados": STATES,
           "luz": "camada aditiva = max(pixel - fundo(12,10,22), 0)", "celulas": []}
    total_diff = 0
    for cid in IDS:
        qx, qy = QUAD[cid]
        y0, y1 = qy + SLOT_Y[0], qy + SLOT_Y[1]
        crops = [im[y0:y1, qx + a:qx + b] for a, b in SLOTS_X]
        nmask = body_mask(crops[0])
        for si, st in enumerate(STATES):
            c = crops[si]
            if si == 0:
                mask, shift, err = nmask, (0, 0), 0.0
            else:
                # alinha o NORMAL sobre este estado (mesmo desenho, outras luzes)
                h = min(c.shape[1], crops[0].shape[1])
                pad = np.zeros_like(c)
                pad[:, :h] = crops[0][:, :h]
                pm = np.zeros(c.shape[:2], bool); pm[:, :h] = nmask[:, :h]
                (dy, dx), err = best_shift(c, pm, pad)
                # máscara do normal deslocada para este estado
                mask = shift_img(pm, dy, dx)
                shift = (dy, dx)
            ys, xs = np.nonzero(mask)
            bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
            # célula: caixa do corpo + luz em volta (toda a faixa do estado)
            body = np.zeros(c.shape[:2] + (4,), np.uint8)
            body[mask, :3] = c[mask]
            body[mask, 3] = 255
            light = np.clip(c - BG, 0, 255)
            lm = (~mask) & (light.max(-1) >= LIGHT_MIN)
            glow = np.zeros(c.shape[:2] + (4,), np.uint8)
            glow[lm, :3] = light[lm]
            glow[lm, 3] = 255
            # prova: corpo sobre fundo + luz = painel (fora do corpo, onde o painel é
            # mais escuro que o fundo médio a luz não pode subtrair: conta à parte)
            rec = np.where(mask[..., None], c, np.where(lm[..., None], BG + light, c))
            diff = int((np.abs(rec - c).max(-1) > 0).sum())
            total_diff += diff
            name = f"{cid}_{st}"
            Image.fromarray(body).save(f"{out_dir}/{name}.png")
            has_glow = bool(lm.any())
            if has_glow:
                Image.fromarray(glow).save(f"{out_dir}/{name}_luz.png")
            man["celulas"].append({
                "arquivo": f"{name}.png", "luz": f"{name}_luz.png" if has_glow else None,
                "carro": cid, "estado": st,
                "origem_no_painel": [int(qx + SLOTS_X[si][0]), int(y0), int(c.shape[1]), int(c.shape[0])],
                "corpo": [int(bx0), int(by0), int(bx1), int(by1)],
                "pe": [int((bx0 + bx1) // 2), int(by1)],
                "alinhamento_do_normal": [int(shift[0]), int(shift[1]), round(float(err), 2)],
                "pixels_diferentes_na_reconstrucao": diff,
            })
            print(name, "corpo", bx1 - bx0, "x", by1 - by0, "desloc", shift, "err %.1f" % err,
                  "luz px", int(lm.sum()), "dif", diff)
    with open(f"{out_dir}/cars_b_manifest.json", "w") as f:
        json.dump(man, f, indent=1, ensure_ascii=False)
    print("total de pixels diferentes na reconstrucao:", total_diff)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
