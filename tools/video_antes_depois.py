#!/usr/bin/env python3
"""Vídeo lado a lado (antes × depois) de dois clipes do --write-movie (quadros PNG 256×224).

Uso: python3 tools/video_antes_depois.py <pasta_antes> <pasta_depois> <saida.mp4> ["rótulo depois"] ["rótulo antes"]
Grave os dois clipes com o mesmo roteiro e o mesmo --quit-after (por exemplo
`-s res://tools/preview_drive.gd -- --weather=arido`, `--fixed-fps 60 --quit-after 1160`),
um antes de mudar a arte e outro depois. Precisa de Pillow e ffmpeg.
"""
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def main() -> int:
    before, after, out = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
    label = sys.argv[4] if len(sys.argv) > 4 else "DEPOIS"
    left = sys.argv[5] if len(sys.argv) > 5 else "ANTES"
    frames = sorted(set(p.name for p in before.glob("f*.png")) & set(p.name for p in after.glob("f*.png")))
    w, h = 1024, 472
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                           "-s", f"{w}x{h}", "-r", "60", "-i", "-", "-c:v", "libx264", "-crf", "26",
                           "-pix_fmt", "yuv420p", out], stdin=subprocess.PIPE)
    for name in frames:
        a = Image.open(before / name).convert("RGB").resize((512, 448), Image.NEAREST)
        b = Image.open(after / name).convert("RGB").resize((512, 448), Image.NEAREST)
        o = Image.new("RGB", (w, h), (16, 16, 32))
        o.paste(a, (0, 24))
        o.paste(b, (512, 24))
        d = ImageDraw.Draw(o)
        d.text((8, 6), left, fill=(255, 255, 255))
        d.text((520, 6), label, fill=(255, 214, 33))
        ff.stdin.write(o.tobytes())
    ff.stdin.close()
    return ff.wait()


if __name__ == "__main__":
    sys.exit(main())
