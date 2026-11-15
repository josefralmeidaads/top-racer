"""Junta o preenchimento feito no editor (ChatGPT) com o painel original, sem perda.

Do arquivo editado só entram os pixels DENTRO das áreas removidas (rótulo, carro, equipe,
bomba, garrafas, pilha de pneus); todo pixel de fora vem do painel original, bit a bit.
Na borda das áreas há uma transição de poucos pixels, toda por DENTRO da área (o lado de fora
continua idêntico). Gera também a prova: diferença fora das áreas = 0.
Uso: python3 merge_inpaint.py <clima> <editada.png> <climas_pit_stop.png> <saida_dir>
"""
import sys, importlib.util
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

spec = importlib.util.spec_from_file_location("bg", __file__.replace("merge_inpaint.py", "extract_pit_bg.py"))
bg = importlib.util.module_from_spec(spec); spec.loader.exec_module(bg)
S = 3  # o fundo do pit é o painel ampliado 3x exato (decisão Q17)
# largura do rótulo escrito de cada cena (medida no painel, px da cena)
LABEL_W = {"arido": 172, "tarde": 206, "noite": 108, "escuro": 284,
           "chuva": 112, "tempestade": 158, "gelo": 144, "gelo_noite": 164}


def poisson(orig, gen, region):
    """Clonagem sem emenda: dentro de `region` a imagem tem os gradientes de `gen` e, na
    borda, encosta exatamente nos pixels de `orig` (sem degrau de tom nem de brilho)."""
    from scipy.sparse import lil_matrix
    from scipy.sparse.linalg import spsolve
    out = orig.copy()
    lab, n = ndi.label(region)
    h, w = region.shape
    for li in range(1, n + 1):
        ys, xs = np.nonzero(lab == li)
        idx = -np.ones((h, w), np.int64)
        idx[ys, xs] = np.arange(len(ys))
        A = lil_matrix((len(ys), len(ys)))
        b = np.zeros((len(ys), 3))
        for k, (y, x) in enumerate(zip(ys, xs)):
            A[k, k] = 4
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if not (0 <= ny < h and 0 <= nx < w):
                    A[k, k] -= 1
                    continue
                b[k] += gen[y, x] - gen[ny, nx]
                if idx[ny, nx] >= 0:
                    A[k, idx[ny, nx]] = -1
                else:
                    b[k] += orig[ny, nx]
        A = A.tocsr()
        for c in range(3):
            out[ys, xs, c] = spsolve(A, b[:, c])
    return np.clip(out, 0, 255)


def main(clima, edited, panel, out_dir):
    pan = np.array(Image.open(panel).convert("RGB"))
    ox, oy = bg.CELLS[clima]
    cell = pan[oy:oy + bg.H, ox:ox + bg.W]
    orig = np.array(Image.fromarray(cell).resize((bg.W * S, bg.H * S), Image.NEAREST)).astype(np.float64)
    gen = np.array(Image.open(edited).convert("RGB").resize((bg.W * S, bg.H * S), Image.LANCZOS)).astype(np.float64)
    rem = dict(bg.REMOVE); rem["rotulo"] = (0, 0, LABEL_W[clima] + 10, 30)
    mask = np.zeros(orig.shape[:2], bool)
    for x0, y0, x1, y1 in rem.values():
        mask[y0 * S:y1 * S, x0 * S:x1 * S] = True
    # o editor pode devolver a imagem deslocada 1-2 px: acha o deslocamento pelas bordas
    # (gradiente) fora das áreas e corrige antes de juntar
    def grad(a):
        g = a.mean(axis=2)
        return np.abs(np.diff(g, axis=0))[:, :-1] + np.abs(np.diff(g, axis=1))[:-1, :]
    go, keep = grad(orig), ~mask[:-1, :-1]
    best = None
    for dy in range(-9, 10):
        for dx in range(-9, 10):
            gg = grad(np.roll(np.roll(gen, dy, 0), dx, 1))
            v = (go * gg)[keep].sum() / np.sqrt((go[keep] ** 2).sum() * (gg[keep] ** 2).sum())
            if best is None or v > best[0]:
                best = (v, dx, dy)
    gen = np.roll(np.roll(gen, best[2], 0), best[1], 1)
    print("%s: deslocamento corrigido dx=%d dy=%d (correlação %.3f)" % (clima, best[1], best[2], best[0]))
    # rótulo: o céu é refeito com a textura do próprio painel (o editor deixou/criou ícones)
    sky = cell.copy()
    hole = np.zeros(cell.shape[:2], bool); hole[0:30, 0:LABEL_W[clima] + 10] = True
    forbid = np.zeros_like(hole); forbid[:, 290:352] = True
    bg.quilt_fill(sky, hole, forbid, (0, 30))
    sky3 = np.array(Image.fromarray(sky).resize((bg.W * S, bg.H * S), Image.NEAREST)).astype(np.float64)
    lab = np.zeros_like(mask); lab[:30 * S, :(LABEL_W[clima] + 10) * S] = True
    gen[lab] = sky3[lab]
    # miolo do box (onde estava o carro): asfalto da própria cena, com a mesma chuva/neve
    lane = cell.copy()
    hole = np.zeros(cell.shape[:2], bool)
    x0, y0, x1, y1 = rem["carro"]; hole[y0:y1, x0:x1] = True
    forbid = np.zeros_like(hole)
    for k in ("texto_pit", "texto_01", "colchete_esq", "colchete_dir", "poste"):
        a0, b0, a1, b1 = bg.KEEP[k]; forbid[b0:b1, a0:a1] = True
    forbid &= ~hole
    bg.quilt_fill(lane, hole, forbid, (38, 93))
    lane3 = np.array(Image.fromarray(lane).resize((bg.W * S, bg.H * S), Image.NEAREST)).astype(np.float64)
    car = np.zeros_like(mask); car[y0 * S:y1 * S, x0 * S:x1 * S] = True
    gen[car] = lane3[car]
    # calçada e faixa (equipe, bomba, garrafas, pneus): o preenchimento do editor, com o tom
    # acertado pela borda em volta de cada área (média e contraste do original ali)
    side = np.zeros_like(mask)
    for k in ("equipe", "bomba", "garrafas", "pneus"):
        x0, y0, x1, y1 = rem[k]
        side[y0 * S:y1 * S, x0 * S:x1 * S] = True
    side &= ~car & ~lab
    # resto vermelho deixado pelo editor (base das garrafas/bomba) onde não há mais nada
    # vermelho: troca pela mediana dos vizinhos
    red = side & (gen[..., 0] > 170) & (gen[..., 1] < 100) & (gen[..., 2] < 100)
    red = ndi.binary_dilation(red, iterations=2) & side
    if red.any():
        med = np.stack([ndi.median_filter(gen[..., c], size=9) for c in range(3)], axis=-1)
        clean = gen.copy(); clean[red] = np.nan
        for _ in range(3):
            fill = np.stack([ndi.generic_filter(np.nan_to_num(clean[..., c], nan=-1), lambda v: np.median(v[v >= 0]) if (v >= 0).any() else -1, size=7) for c in range(3)], axis=-1)
            clean = np.where(np.isnan(clean), np.where(fill >= 0, fill, np.nan), clean)
        gen[red] = np.nan_to_num(clean, nan=0)[red]
    # a borda de referência é a cena já limpa (box refeito e céu), não o carro original
    base = np.where((car | lab)[..., None], gen, orig)
    gen[side] = poisson(base, gen, side)[side]
    # transição curta (2 px, toda por dentro da área) para não trazer de volta o objeto removido;
    # no rótulo, que termina em céu liso (10 px de folga depois do texto), transição longa no
    # lado direito para o céu refeito encontrar o original sem degrau
    w = np.clip(ndi.distance_transform_edt(mask) / 2.0, 0, 1)
    lx1 = min(rem["rotulo"][2] * S, bg.W * S)
    for x in range(max(0, lx1 - 24), lx1):
        w[:rem["rotulo"][3] * S, x] = np.minimum(w[:rem["rotulo"][3] * S, x], (lx1 - x) / 24.0)
    w = w[..., None]
    out = np.where(mask[..., None], orig * (1 - w) + gen * w, orig).round().clip(0, 255).astype(np.uint8)
    # tira a moldura do painel (não faz parte da cena): 5 px em cima, 4 embaixo, 3 dos lados
    Image.fromarray(out[5 * S:(bg.H - 4) * S, 3 * S:(bg.W - 3) * S]).save("%s/pit_bg_%s.png" % (out_dir, clima))
    diff_out = np.abs(out.astype(int) - orig.astype(int)).sum(axis=2)[~mask]
    print("%s: pixels fora das áreas = %d, diferentes do original = %d" % (clima, diff_out.size, int((diff_out > 0).sum())))
    return out, mask


if __name__ == "__main__":
    main(*sys.argv[1:5])
