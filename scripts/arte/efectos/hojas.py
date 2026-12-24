# Junta los 16 cuadros en una hoja 4x4 de 1024 px, agrega un resplandor suave y deja margen.
import sys
from PIL import Image, ImageFilter, ImageChops, ImageDraw

base, out = sys.argv[1], sys.argv[2]
CELL, PAD = 256, 8
GLOW = {"flash": 0.55, "ring": 0.45, "puff": 0.0}
prev = Image.new("RGB", (1024 * 3, 1024), (22, 24, 40))
for n, (name, glow) in enumerate(GLOW.items()):
    sheet = Image.new("RGBA", (1024, 1024), (255, 255, 255, 0))
    for f in range(16):
        im = Image.open(f"{base}/{name}_{f:02d}.png").convert("RGBA")
        im = im.resize((CELL - 2 * PAD,) * 2, Image.LANCZOS)
        cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        cell.paste(im, (PAD, PAD))
        r, g, b, a = cell.split()
        if glow:
            halo = a.filter(ImageFilter.GaussianBlur(9)).point(lambda p: int(p * glow))
            # donde solo hay halo el color es gris medio (se tiñe del color del efecto)
            gray = Image.composite(r, Image.new("L", a.size, 130), a)
            a2 = ImageChops.lighter(a, halo)
        else:
            gray, a2 = Image.composite(r, Image.new("L", a.size, 130), a.point(lambda p: 255 if p else 0)), a
        # el borde de la celda siempre transparente: un cuadro no se cuela en el de al lado
        mask = Image.new("L", (CELL, CELL), 0)
        ImageDraw.Draw(mask).rectangle((3, 3, CELL - 4, CELL - 4), fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(1))
        a2 = ImageChops.multiply(a2, mask)
        sheet.paste(Image.merge("RGBA", (gray, gray, gray, a2)), ((f % 4) * CELL, (f // 4) * CELL))
    sheet.save(f"{out}/vfx_{name}.png", optimize=True)
    prev.paste(sheet, (n * 1024, 0), sheet)
prev.resize((1536, 512), Image.LANCZOS).save(f"{out}/preview.png")
