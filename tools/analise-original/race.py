import sys, numpy as np, subprocess, json, time
from emu import Emu
from PIL import Image

def s16(lo, hi):
    v = int(lo) + 256*int(hi)
    return v - 65536 if v >= 32768 else v

def autopilot_race(state_file, name, frames=9000, accel='X', nitro='A', use_nitro_at=(), T=1200, gain_frames=1, mp4=True, snap_every=2, extra=None, stop_when=None):
    E = Emu(); E.load(open(state_file,'rb').read()); E.step([],1)
    audio_start = len(E.audio)
    log = []; dumps = []
    ff = None
    if mp4:
        ff = subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','256x224','-r',str(60//snap_every),'-i','-','-vf','scale=512:448:flags=neighbor','-pix_fmt','yuv420p','-crf','20',f'out/{name}.mp4'], stdin=subprocess.PIPE)
    for f in range(frames):
        r = E.wram()
        x = s16(r[0x1E7E], r[0x1E7F])
        btn = [accel]
        if x > T: btn.append('LEFT')
        elif x < -T: btn.append('RIGHT')
        if f in use_nitro_at: btn.append(nitro)
        if extra: btn = extra(f, r, btn)
        E.step(btn, 1)
        r = E.wram()
        log.append(dict(f=f, spd=int(int(r[0x1E5A])+256*int(r[0x1E5B])), spd2=int(int(r[0x1E5C])+256*int(r[0x1E5D])), fuel=int(int(r[0x1E62])+256*int(r[0x1E63])), fuel2=int(int(r[0x1E64])+256*int(r[0x1E65])), gear=int(r[0x1E72]), gear2=int(r[0x1E74]), pos=int(r[0x1E7A]), pos2=int(r[0x1E7C]), x=s16(r[0x1E7E],r[0x1E7F]), x2=s16(r[0x1E80],r[0x1E81]), n_a=int(r[0x0CC6]), n_b=int(r[0x0D1A]), btn='+'.join(btn)))
        if f % 10 == 0: dumps.append(r.copy())
        if ff and f % snap_every == 0: ff.stdin.write(E.screen().tobytes())
        if f % 600 == 0: E.shot(f'{name}_f{f:05d}')
        if stop_when and stop_when(f, r): break
    if ff: ff.stdin.close(); ff.wait()
    E.save_audio(name, audio_start)
    json.dump(log, open(f'out/{name}_log.json','w'))
    np.save(f'out/{name}_dumps.npy', np.array(dumps, dtype=np.uint8))
    open(f'out/{name}_end.bin','wb').write(E.save())
    return E, log

if __name__ == '__main__':
    t=time.time()
    E, log = autopilot_race('out/st_go.bin', 'race1', frames=int(sys.argv[1]) if len(sys.argv)>1 else 9000)
    print('done', time.time()-t, 'frames', len(log))
