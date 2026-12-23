"""Kelly (D363, 2026-12-23): slutbild och textskyltar till meme-annonserna (docs/marketing/annonser/memes-2026-12/).
Slutbild: 1080x1920, EarMind-ikonen + "Klistra in. Lyssna. Klar." (sv) / "Paste. Listen. Done." (en). Ingen väntelista, ingen knapp.
Skyltar: PNG med genomskinlig bakgrund, vit fet text med svart kant (TikToks egen stil), högst 900 px bred, radbruten, redo att dras in i CapCut.
Typsnitt: appen använder iOS systemtypsnitt (SF Pro), som inte får delas utanför Apple; Inter är stand-in, samma som på earmind.vercel.app.
Säkra ytan (ADS.md regel 23): inget i nedersta 480 px eller närmast högerkanten, så slutbilden ligger lite vänster om mitten.
Kör från repots rot: python3 -I scripts/marketing/memes-2026-12.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path("docs/marketing/annonser/memes-2026-12")
FONT = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
INK, WHITE = (20, 26, 46), (255, 255, 255)
ICON = Path("Lumen/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")

def font(size, weight="Bold"):
    return ImageFont.truetype(FONT.format(weight), size)

def icon(size):
    im = Image.open(ICON).convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size * 4, size * 4), 0)  # iOS-liknande hörn, 22,37 %
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), int(size * 4 * 0.2237), fill=255)
    im.putalpha(mask.resize((size, size), Image.LANCZOS))
    return im

def slutbild(text, name):
    W, H = 1080, 1920
    im = Image.new("RGB", (W, H), WHITE)
    cx, size, y = 500, 440, 560  # lite till vänster om mitten (högerkanten har plattformens knappar)
    ic = icon(size)
    im.paste(ic, (cx - size // 2, y), ic)
    d = ImageDraw.Draw(im)
    f = font(76, "Bold")
    w = d.textlength(text, font=f)
    d.text((cx - w / 2, y + size + 90), text, font=f, fill=INK)
    p = OUT / "slutbild" / f"slutbild-earmind-{name}.png"
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, optimize=True)
    print(p, p.stat().st_size)

def wrap(d, text, f, maxw):
    lines, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if d.textlength(t, font=f) <= maxw or not cur:
            cur = t
        else:
            lines.append(cur); cur = word
    lines.append(cur)
    return lines

def skylt(text, name, size=76):
    f = font(size, "ExtraBold")
    probe = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    lines = wrap(probe, text, f, 880)
    stroke, lh = 9, int(size * 1.22)
    w = int(max(probe.textlength(l, font=f) for l in lines)) + stroke * 4
    h = lh * len(lines) + stroke * 4
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i, l in enumerate(lines):
        x = (w - d.textlength(l, font=f)) / 2
        d.text((x, stroke * 2 + i * lh), l, font=f, fill=WHITE, stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
    p = OUT / "skyltar" / f"{name}.png"
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, optimize=True)
    print(p, im.size)

slutbild("Klistra in. Lyssna. Klar.", "sv")
slutbild("Paste. Listen. Done.", "en")

SKYLTAR = [  # (filnamn, text): rättad svenska, se texter-kelly.md
    ("1a-hook", "när jag försöker förklara för mina kompisar att mina AirPods läser upp mina anteckningar"),
    ("1b-slut", "…och nu vill alla ha EarMind."),
    ("2a-plugga", "Plugga"),
    ("2b-plugga-med-earmind", "Plugga med EarMind"),
    ("3-hur-mitt-plugg-later", "hur mitt plugg låter när jag lämnar huset"),
    ("4a-23-59-59", "23:59:59"),
    ("4b-00-30-00", "00:30:00"),
    ("4c-00-00-01", "00:00:01"),
    ("4d-slut", "klistra in. lyssna. klar."),
    ("5-huvudpersonen", "jag efter att EarMind läst upp mina anteckningar 3 gånger på bussen"),
    ("6a-mamma", "mamma: har du pluggat inför provet?"),
    ("6b-jag", "jag, som har lyssnat på mina anteckningar i 40 min på hundpromenaden"),
]
for name, text in SKYLTAR:
    skylt(text, name, 110 if len(text) < 12 else 76)
