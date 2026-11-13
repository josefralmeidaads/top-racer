import warnings; warnings.filterwarnings("ignore")
import stable_retro as retro
import numpy as np, os, wave
from PIL import Image

BUTTONS = ['B','Y','SELECT','START','UP','DOWN','LEFT','RIGHT','A','X','L','R']

class Emu:
    def __init__(self, rom=None, outdir=None):
        rom = rom or os.environ.get('TG_ROM', '../../Top_Gear_(USA).sfc')
        outdir = outdir or os.environ.get('TG_OUT', 'out')
        self.em = retro.RetroEmulator(rom)
        self.data = retro.data.GameData()
        self.em.configure_data(self.data)
        self.frame = 0
        self.audio = []
        self.outdir = outdir; os.makedirs(outdir, exist_ok=True)
        self.rec = None
    def mask(self, btns):
        m = np.zeros(12, dtype=np.uint8)
        for b in btns: m[BUTTONS.index(b)] = 1
        return m
    def step(self, btns=(), n=1, rec_every=0):
        for i in range(n):
            self.em.set_button_mask(self.mask(btns), 0)
            self.em.step()
            self.frame += 1
            self.audio.append(self.em.get_audio().copy())
            if self.rec is not None and (self.frame % self.rec[1] == 0):
                self.rec[0].append(self.em.get_screen().copy())
    def p2(self, btns=()):
        self.em.set_button_mask(self.mask(btns), 1)
    def tap(self, btn, hold=4, after=20):
        self.step([btn], hold); self.step([], after)
    def screen(self): return self.em.get_screen()
    def shot(self, name):
        p = os.path.join(self.outdir, name + '.png')
        Image.fromarray(self.screen()).save(p); return p
    def ram(self):
        self.data.update_ram()
        blocks = self.data.memory.blocks
        return {k: np.frombuffer(bytes(v), dtype=np.uint8) for k, v in blocks.items()}
    def wram(self):
        r = self.ram()
        k = 0x7E0000
        return r[k]
    def save(self): return self.em.get_state()
    def load(self, st): self.em.set_state(st)
    def start_rec(self, every=2): self.rec = ([], every)
    def stop_rec(self, name, fps=30, scale=2):
        frames, every = self.rec; self.rec = None
        p = os.path.join(self.outdir, name + '.gif')
        ims = [Image.fromarray(f).resize((256*scale//2*2//2*1 if False else 256, 224)) for f in frames]
        ims[0].save(p, save_all=True, append_images=ims[1:], duration=int(1000*every/60), loop=0, optimize=True)
        return p, len(frames)
    def save_audio(self, name, start=0):
        a = np.concatenate(self.audio[start:]) if self.audio[start:] else np.zeros((0,2),np.int16)
        p = os.path.join(self.outdir, name + '.wav')
        with wave.open(p, 'wb') as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(int(self.em.get_audio_rate()))
            w.writeframes(a.astype(np.int16).tobytes())
        return p

def sheet(paths, out, cols=4, labels=None):
    from PIL import ImageDraw
    ims = [Image.open(p) for p in paths]
    rows = (len(ims)+cols-1)//cols
    W = Image.new('RGB', (cols*260, rows*240), 'white')
    d = ImageDraw.Draw(W)
    for i, im in enumerate(ims):
        x, y = (i % cols)*260, (i//cols)*240
        W.paste(im, (x, y+14))
        d.text((x+2, y+1), labels[i] if labels else os.path.basename(paths[i]), fill='black')
    W.save(out); return out

def enter_name(e, name, pos=(0,0)):
    def rc(ch):
        if ch == 'END': return (4,4)
        i = ord(ch)-65
        return (i//6, i%6) if i < 24 else (4, i-24)
    r, c = pos
    for ch in list(name) + ['END']:
        tr, tc = rc(ch)
        while r < tr: e.tap('DOWN',3,6); r += 1
        while r > tr: e.tap('UP',3,6); r -= 1
        while c < tc: e.tap('RIGHT',3,6); c += 1
        while c > tc: e.tap('LEFT',3,6); c -= 1
        e.tap('A',3,12)
    e.step([],60)

def new_race(e, car=0, manual=True, menu_state='out/st_menu.bin', ctrl=0, play=True):
    e.load(open(menu_state,'rb').read()); e.step([],5)
    e.tap('A',4,80)                      # 1 PLAYER -> name
    e.tap('UP',4,20); e.tap('UP',4,20); e.tap('RIGHT',4,20); e.tap('A',4,30)   # 'T'
    e.tap('DOWN',4,20)
    for i in range(3): e.tap('RIGHT',4,20)
    e.tap('A',4,120)                     # END -> gear select
    if not manual: e.tap('RIGHT',4,30)
    e.tap('A',4,120)                     # -> control method
    for i in range(ctrl): e.tap('RIGHT',4,30)
    e.tap('A',4,120)                     # -> car type
    if car in (1,3): e.tap('RIGHT',4,40)
    if car in (2,3): e.tap('DOWN',4,40)
    e.tap('A',4,90)                      # -> options
    if not play: return e
    for i in range(4): e.tap('DOWN',4,30)
    e.tap('A',4,10)                      # PLAY GAME
    return e

def make_states(outdir='out'):
    """Cria do zero os estados que os outros scripts usam:
    out/st_menu.bin (tela OPTIONS) e out/st_opts_ready.bin (OPTIONS com jogador configurado, carro vermelho, AUTO)."""
    os.makedirs(outdir, exist_ok=True)
    e = Emu()
    e.step([], 1860)                     # logo Kemco + titulo completo (mesmo tempo da analise)
    e.tap('START', 4, 90); e.tap('START', 4, 90)
    open(os.path.join(outdir, 'st_menu.bin'), 'wb').write(e.save())
    new_race(e, car=0, manual=False, menu_state=os.path.join(outdir, 'st_menu.bin'), play=False)
    open(os.path.join(outdir, 'st_opts_ready.bin'), 'wb').write(e.save())
    e.shot('check_options')              # deve mostrar a tela OPTIONS
    return e

if __name__ == '__main__':
    make_states(); print('estados criados em out/: st_menu.bin, st_opts_ready.bin (confira out/check_options.png)')

def poke(e, addr, val, typ='|u1'):
    e.data.memory.assign(addr, typ, val)
