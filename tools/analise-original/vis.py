import numpy as np
def road_mask_row(img, y):
    row = img[y].astype(int)
    r,g,b = row[:,0],row[:,1],row[:,2]
    gray = (abs(r-g)<36)&(abs(g-b)<36)&(r<140)&(g<140)&(b<150)&((r+g+b)>60)
    red = (r>120)&(g<40)&(b<40)
    white = (r>190)&(g>190)&(b>190)
    m = gray|red|white
    m[:6]=False; m[236:]=False
    return m
def road_center(img, ys=(66,72,78)):
    cs=[]
    for y in ys:
        m=road_mask_row(img,y)
        xs=np.where(m)[0]
        if len(xs)<8: continue
        # largest contiguous-ish run (allow gaps <=24 for cars/stripes)
        runs=[]; s=xs[0]; p=xs[0]
        for x in xs[1:]:
            if x-p>24: runs.append((s,p)); s=x
            p=x
        runs.append((s,p))
        # pick run closest to car center (128) weighted by width
        best=max(runs,key=lambda q:(q[1]-q[0]) - 0.5*abs((q[0]+q[1])/2-128))
        cs.append(((best[0]+best[1])/2, best[1]-best[0]))
    if not cs: return None, 0
    return float(np.mean([c for c,_ in cs])), float(np.mean([w for _,w in cs]))
