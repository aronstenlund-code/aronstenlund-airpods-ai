#!/usr/bin/env python3
"""The files for T83 (P78ScanTests): PDFs that are pictures only (no text layer) and a long text. Needs Pillow; run once."""
from PIL import Image, ImageDraw, ImageFont

OUT = "AppTests/E2E/Notes/"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"


def page(lines, size=(827, 1169)):
    img = Image.new("L", size, 255)
    draw = ImageDraw.Draw(img)
    for n, line in enumerate(lines):
        draw.text((60, 90 + n * 70), line, font=ImageFont.truetype(FONT, 40), fill=0)
    return img


def pdf(name, pages):
    pages[0].save(OUT + name, save_all=True, append_images=pages[1:], resolution=100)


pdf("t83-skannad.pdf", [page(["Vattnets kretslopp", "", "Vatten avdunstar från hav.", "Molnen ger regn och snö.", "Regnet rinner till sjöar."])])
pdf("t83-manga.pdf", [page([f"Sida {n}", "Vatten avdunstar från hav."]) for n in range(1, 43)])
pdf("t83-tom.pdf", [page([])])
open(OUT + "t83-lang.txt", "w").write("".join(f"Rad {n}: vattnet går runt i ett kretslopp mellan hav och land.\n" for n in range(1, 760)))
