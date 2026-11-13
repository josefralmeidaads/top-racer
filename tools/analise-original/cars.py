import json, numpy as np
from emu import Emu, new_race
from vis2 import RoadVision
E=Emu(); res={}
for car in range(4):
    for manual in (False,):
        new_race(E, car=car, manual=manual); E.step([],1230)
        RV=RoadVision(); log=[]
        for f in range(2400):
            img=E.screen()
            if f<40: RV.learn(img); c=None
            else:
                if RV.colors is None: RV.finalize()
                c=RV.center(img)
            b=['X']
            if c is not None:
                if c-128>4: b.append('RIGHT')
                elif c-128<-4: b.append('LEFT')
            E.step(b,1); r=E.wram()
            log.append((int(r[0x1E5A])+256*int(r[0x1E5B]), int(r[0x1E72]), int(r[0x1E62])+256*int(r[0x1E63])))
        E.shot(f'car{car}_end')
        res[car]=log
json.dump(res,open('out/cars_auto.json','w'))
