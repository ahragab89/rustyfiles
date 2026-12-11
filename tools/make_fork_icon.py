"""The fork's icon: the same rustyfiles mark with a small green dot in its bottom-right corner.

Made from `crates/rf-app/assets/rustyfiles.ico` (every size in it) and written beside it as
`rustyfiles-fork.ico`, with a plain copy (`rustyfiles-fork-plain.ico`) for the half of the blink when the dot is off.
The mark itself is untouched: the dot is a badge on top of it, legible at 16 px (2 px of green inside a 1 px white ring).
"""
from PIL import Image, ImageDraw

SRC = 'crates/rf-app/assets/rustyfiles.ico'
OUT = 'crates/rf-app/assets/rustyfiles-fork.ico'
OUT_PLAIN = 'crates/rf-app/assets/rustyfiles-fork-plain.ico'
OUT_PNG = 'crates/rf-app/assets/rustyfiles-fork.png'
GREEN = (34, 163, 74, 255)   # #22A34A
RING = (255, 255, 255, 255)
SS = 8                        # supersampling factor for a smooth edge at 16 px


def badge(img: Image.Image) -> Image.Image:
    s = img.size[0]
    big = img.convert('RGBA').resize((s * SS, s * SS), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    # a small badge in the corner, its own size growing with the icon; a 1 px white ring keeps it legible on any taskbar
    r = max(1.7, s * 0.105) * SS
    ring = max(0.9, s * 0.028) * SS
    off = max(0.7, s * 0.025) * SS
    cx = cy = s * SS - r - ring - off
    d.ellipse([cx - r - ring, cy - r - ring, cx + r + ring, cy + r + ring], fill=RING)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GREEN)
    return big.resize((s, s), Image.LANCZOS)


src = Image.open(SRC)
sizes = sorted(src.info.get('sizes', {(256, 256)}))
frames = {}
for size in sizes:
    src.size = size
    frames[size[0]] = badge(src.copy())
biggest = max(frames)
frames[biggest].save(OUT, format='ICO', sizes=[(k, k) for k in sorted(frames)])
# the plain one: the same file without the dot, so the blink can swap between them
plain = Image.open(SRC)
plain_frames = {}
for size in sizes:
    plain.size = size
    plain_frames[size[0]] = plain.copy().convert('RGBA')
plain_frames[biggest].save(OUT_PLAIN, format='ICO', sizes=[(k, k) for k in sorted(plain_frames)])
frames[biggest].save(OUT_PNG, format='PNG')
print('sizes', sorted(frames), '->', OUT)
