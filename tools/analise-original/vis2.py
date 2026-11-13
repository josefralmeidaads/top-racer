import numpy as np
from collections import Counter
class RoadVision:
    def __init__(self): self.colors=None; self.acc=Counter(); self.n=0
    def learn(self, img):
        for y in range(62,78,2):
            for x in range(104,152,2):
                self.acc[tuple(int(v) for v in img[y,x])]+=1; self.n+=1
    def finalize(self):
        self.colors=set(c for c,k in self.acc.items() if k>0.06*self.n)
        self.carr=np.array(sorted(self.colors)) if self.colors else np.zeros((0,3))
    def mask_row(self, img, y):
        row=img[y].astype(int)
        m=np.zeros(256,bool)
        for c in self.carr: m|=np.all(row==c,axis=1)
        r,g,b=row[:,0],row[:,1],row[:,2]
        m|=(r>120)&(g<60)&(b<60)
        m|=(r>190)&(g>190)&(b>190)
        m[:6]=False; m[236:]=False
        return m
    def center(self, img, ys=(64,70,76)):
        cs=[]
        for y in ys:
            xs=np.where(self.mask_row(img,y))[0]
            if len(xs)<8: continue
            runs=[]; s=xs[0]; p=xs[0]
            for x in xs[1:]:
                if x-p>24: runs.append((s,p)); s=x
                p=x
            runs.append((s,p))
            best=max(runs,key=lambda q:(q[1]-q[0]) - 0.5*abs((q[0]+q[1])/2-128))
            cs.append((best[0]+best[1])/2)
        return (float(np.mean(cs)) if cs else None)
