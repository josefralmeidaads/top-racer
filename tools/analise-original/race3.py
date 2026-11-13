import numpy as np, subprocess, json, pickle
from emu import Emu, new_race
from race import s16
from vis import road_center

def make_go(E, car, manual, path):
    new_race(E, car=car, manual=manual); E.step([],1230)
    open(path,'wb').write(E.save())

def vdrive(E, name, frames, manual=False, dead=6, mp4=True, snap_every=2, nitro_frames=(), policy=None, save_every=600):
    audio_start=len(E.audio); log=[]; dumps=[]; states={}
    ff = subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','256x224','-r',str(60//snap_every),'-i','-','-vf','scale=512:448:flags=neighbor','-pix_fmt','yuv420p','-crf','20',f'out/{name}.mp4'], stdin=subprocess.PIPE) if mp4 else None
    for f in range(frames):
        img=E.screen(); c,w=road_center(img)
        btn=['X']
        if c is not None:
            err=c-128
            if err>dead: btn.append('RIGHT')
            elif err<-dead: btn.append('LEFT')
        if f in nitro_frames: btn.append('A')
        if policy: btn=policy(f, E, btn)
        E.step(btn,1); r=E.wram()
        log.append(dict(f=f, spd=int(r[0x1E5A])+256*int(r[0x1E5B]), spd2=int(r[0x1E5C])+256*int(r[0x1E5D]), fuel=int(r[0x1E62])+256*int(r[0x1E63]), fuel2=int(r[0x1E64])+256*int(r[0x1E65]), gear=int(r[0x1E72]), gear2=int(r[0x1E74]), pos=int(r[0x1E7A]), pos2=int(r[0x1E7C]), bump=s16(r[0x1E7E],r[0x1E7F]), rc=None if c is None else round(c,1), btn='+'.join(btn)))
        if f%10==0: dumps.append(r.copy())
        if f%save_every==0: E.shot(f'{name}_f{f:05d}'); states[f]=E.save()
        if ff and f%snap_every==0: ff.stdin.write(img.tobytes())
    if ff: ff.stdin.close(); ff.wait()
    E.save_audio(name,audio_start)
    json.dump(log,open(f'out/{name}_log.json','w'))
    np.save(f'out/{name}_dumps.npy',np.array(dumps,dtype=np.uint8))
    pickle.dump(states,open(f'out/{name}_states.pkl','wb'))
    return log
