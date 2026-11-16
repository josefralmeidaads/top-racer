#!/usr/bin/env python3
# Mede o tremor da zebra em quadros PNG (--write-movie) ou do emulador: para as linhas 50/60/70/80,
# acha a borda de fora da zebra esquerda (corrida vermelha/branca encostada no asfalto) e conta
# quantas vezes ela inverte o sentido de um quadro para o outro. Uso: tremor_zebra.py <pasta> <de> <ate>
# Cuidado: no calçadão do Rio as pedras claras parecem zebra branca (medir fora da orla).
import sys, numpy as np
from PIL import Image
d, a, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
def zebra_left(img, y):
    row = img[y].astype(int); r,g,b_ = row[:,0],row[:,1],row[:,2]
    rumble = ((r>150)&(g<90)&(b_<90)) | ((r>200)&(g>200)&(b_>200))
    gray = (abs(r-g)<30)&(abs(g-b_)<30)&(r>60)&(r<150)
    # zebra esquerda: corrida de vermelho/branco cujo pixel seguinte à direita é asfalto, na metade esquerda
    best = None
    x = 8
    while x < 128:
        if rumble[x]:
            s = x
            while x < 255 and rumble[x]: x += 1
            if gray[x] and x - s < 30:
                return s
        else:
            x += 1
    return best
edges = {y: [] for y in (50, 60, 70, 80)}
for f in range(a, b):
    im = np.asarray(Image.open('%s/f%08d.png' % (d, f)).convert('RGB'))
    for y in edges: edges[y].append(zebra_left(im, y))
tot_rev = 0; tot = 0
for y, e in edges.items():
    dd = np.array([e[k]-e[k-1] for k in range(1,len(e)) if e[k] is not None and e[k-1] is not None])
    nz = dd[dd != 0]
    rev = sum(1 for k in range(1,len(nz)) if nz[k]*nz[k-1] < 0)
    tot_rev += rev; tot += len(dd)
    print('  linha %d: %d quadros medidos, inversões de sentido %d' % (y, len(dd), rev))
print('  total: %d inversões em %d (%.1f%%)' % (tot_rev, tot, 100.0*tot_rev/max(tot,1)))
