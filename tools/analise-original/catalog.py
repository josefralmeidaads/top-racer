import sys, os, json
from emu import Emu, poke
import campaign
from PIL import Image
OUT='out/cat'; os.makedirs(OUT, exist_ok=True)
campaign.OUT=OUT
def one(E, i):
    E.load(open('out/st_opts_ready.bin','rb').read()); E.step([],5)
    for k in range(4): E.tap('DOWN',4,30)
    poke(E,0x7E1F06,i); E.step([],2)
    E.tap('A',4,10); E.step([],200)
    loc=E.shot(f'cat/t{i:02d}_location')
    Image.open(loc).resize((768,672),Image.NEAREST).save(f'{OUT}/t{i:02d}_location_3x.png')
    tag=f't{i:02d}'
    g,pre=campaign.wait_go(E, tag=tag)
    if g is None: return dict(err='nogo')
    open(f'{OUT}/{tag}_go.bin','wb').write(E.save())
    log=campaign.race(E, tag, maxf=16000)
    L=log[-1]
    E.step([],60); E.shot(f'cat/{tag}_results')
    laps2=[d['f'] for k,d in enumerate(log[1:],1) if d['lap2']!=log[k-1]['lap2']]
    laps1=[d['f'] for k,d in enumerate(log[1:],1) if d['lap']!=log[k-1]['lap']]
    return dict(frames=len(log), final_pos=L['pos']+1, laps=L['lap'], p1_lap_frames=laps1, p2_lap_frames=laps2, fuel_start=log[0]['fuel'], fuel_end=L['fuel'], fuel2_end=L['fuel2'], pos2=L['pos2']+1, max_spd=max(d['spd'] for d in log)//42, max_spd2=max(d['spd2'] for d in log)//42)
if __name__=='__main__':
    a,b=int(sys.argv[1]),int(sys.argv[2])
    E=Emu(); res={}
    for i in range(a,b):
        res[i]=one(E,i); print(i,res[i],flush=True)
        json.dump(res,open(f'{OUT}/summary_{a}_{b}.json','w'),indent=1)
