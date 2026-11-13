import sys, os, json, pickle, subprocess, numpy as np, time
from emu import Emu
from race import s16
from vis import road_center
from vis2 import RoadVision

OUT='out/camp'; os.makedirs(OUT, exist_ok=True)

def rd(r,a): return int(r[a])+256*int(r[a+1])

def wait_go(E, maxf=6000, tag=''):
    shots=[]; reset=False
    for f in range(maxf):
        E.step([],1)
        if f in (60,240,480,700,900,1100): shots.append(E.shot(OUT.split('/',1)[1]+f'/{tag}_pre_{f}'))
        r=E.wram()
        if not reset:
            if rd(r,0x1E5C)==0 and rd(r,0x1E5A)==0 and int(r[0x0130])==0: reset=True
        elif rd(r,0x1E5C) > 0: return f, shots
    return None, shots

def race(E, tag, maxf=20000, snap=3):
    ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','256x224','-r',str(60//snap),'-i','-','-pix_fmt','yuv420p','-crf','23',f'{OUT}/{tag}_v.mp4'],stdin=subprocess.PIPE)
    a0=len(E.audio); log=[]; last=None; same=0; nitro_used=0; next_nitro=420; states={}
    RV=RoadVision()
    for f in range(maxf):
        img=E.screen(); r=E.wram()
        if f<40: RV.learn(img); c=None
        else:
            if RV.colors is None: RV.finalize(); json.dump([list(x) for x in RV.colors],open(f'{OUT}/{tag}_roadcolors.json','w'))
            c=RV.center(img)
        spd=rd(r,0x1E5A)
        btn=['X']
        if c is not None:
            err=c-128
            if err>4: btn.append('RIGHT')
            elif err<-4: btn.append('LEFT')
        if nitro_used<3 and f>=next_nitro and spd>140*42 and c is not None and abs(c-128)<10:
            btn.append('A'); nitro_used+=1; next_nitro=f+1500
        E.step(btn,1); r=E.wram()
        d=dict(f=f,spd=rd(r,0x1E5A),spd2=rd(r,0x1E5C),fuel=rd(r,0x1E62),fuel2=rd(r,0x1E64),gear=int(r[0x1E72]),pos=int(r[0x1E7A]),pos2=int(r[0x1E7C]),lap=int(r[0x011E]),lap2=int(r[0x0130]),rc=None if c is None else round(c),btn='+'.join(btn))
        log.append(d)
        if f%snap==0: ff.stdin.write(img.tobytes())
        if f%1200==0: E.shot(OUT.split('/',1)[1]+f'/{tag}_f{f:05d}'); states[f]=E.save()
        key=(d['spd'],d['spd2'],d['fuel'])
        same = same+1 if key==last else 0; last=key
        if same>240 and f>1500: break
    ff.stdin.close(); ff.wait()
    E.save_audio(OUT.split('/',1)[1]+'/'+tag, a0)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f'{OUT}/{tag}_v.mp4','-i',f'{OUT}/{tag}.wav','-c:v','copy','-c:a','aac','-b:a','96k','-shortest',f'{OUT}/{tag}.mp4'])
    os.remove(f'{OUT}/{tag}_v.mp4'); os.remove(f'{OUT}/{tag}.wav')
    json.dump(log,open(f'{OUT}/{tag}_log.json','w'))
    pickle.dump(states,open(f'{OUT}/{tag}_states.pkl','wb'))
    return log

def post(E, tag):
    shots=[]
    E.step([],60); shots.append(E.shot(f'camp/{tag}_results'))
    E.step([],340); shots.append(E.shot(f'camp/{tag}_ranking'))
    E.tap('A',4,200); shots.append(E.shot(f'camp/{tag}_after'))
    return shots

if __name__=='__main__':
    start_state, first, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    E=Emu(); E.load(open(start_state,'rb').read()); E.step([],1)
    summary=json.load(open(f'{OUT}/summary.json')) if os.path.exists(f'{OUT}/summary.json') else {}
    for k in range(first, first+count):
        tag=f'r{k:02d}'; t=time.time()
        g, pre = wait_go(E, tag=tag)
        if g is None:
            E.shot(f'camp/{tag}_nogo'); print('no GO -> stop', tag); break
        open(f'{OUT}/{tag}_go.bin','wb').write(E.save())
        log=race(E, tag)
        L=log[-1]
        sh=post(E, tag)
        open(f'{OUT}/after_{tag}.bin','wb').write(E.save())
        summary[tag]=dict(go_wait=g, frames=len(log), final_pos=L['pos']+1, laps=L['lap'], fuel_end=L['fuel'], fuel_start=log[0]['fuel'], pos2=L['pos2']+1, secs=round(time.time()-t,1))
        json.dump(summary,open(f'{OUT}/summary.json','w'),indent=1)
        print(tag, summary[tag], flush=True)
