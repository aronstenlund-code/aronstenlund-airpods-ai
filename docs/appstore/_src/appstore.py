"""Kelly, Ke56 (2026-11-13): App Store-bilder i Apple-stil (D160) ur appens simulatorbilder. Publiceras inte.

Användning (från repots rot), Ke90: engelska först, svenska som andra språk:
  python -I docs/appstore/_src/appstore.py <mapp med bilderna> en|sv [<fet ttf> <vanlig ttf>]
Skriver docs/appstore/<en|sv>/<n>.jpg. Engelska skärmbilder heter en-<scen>.png (kelly-appstore-shots.yml).

Typsnittet ska vara SF Pro Display Bold/Regular när bilderna görs på en Mac; utan argument Inter Display (molnet).
Varje bild (1320×2868, 6,9 tum) är en oförändrad skärmbild ur appen, nedskalad, i en enkel ram med rubrik ovanför.
Inga påhittade skärmar, ingen skugga och ingen gradient.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SRC = Path(sys.argv[1])
# Ke80: Inter Display (finns i molnet) som standard; SF Pro Display på en Mac ges som argument.
LANG = sys.argv[2]
BOLD = sys.argv[3] if len(sys.argv) > 3 else "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf"
REG = sys.argv[4] if len(sys.argv) > 4 else "/usr/share/fonts/opentype/inter/InterDisplay-Regular.otf"
OUT = Path("docs/appstore") / LANG
OUT.mkdir(parents=True, exist_ok=True)

BG, INK, MUTED, BEZEL = (245, 245, 247), (29, 29, 31), (110, 110, 115), (29, 29, 31)
W, H = 1320, 2868

# (scen, rubrik, rad under) per språk. Ke90 (D253, D259, D262, D263): engelska först. Inget om låst skärm (D209) och
# inget om 5 000 välkomstkrediter (D239). Sista bilden Spela in själv (A165, repOwnDeck).
# Bild 8 aktiveringsordet: scenen listeningActivation (Angela Schrute, A166). Ke95: alla tio i samma körning.
SHOTS = {
    # Ke105 (D280/D281/D287): nya Säg i AirPods först. Fler lägen pausade (D276) → ingen bild på aktiveringsordet.
    "en": [
        ("repSayStart", "What do you want to hear?", "Type it, record it or attach a video."),
        ("repSaySimple", "Type or paste.", "Or tap Write it for me."),
        ("repSayRecord", "Record it yourself.", "Your own voice, free."),
        ("repSayVideo", "Attach a video.", "We take out the sound. The video stays on your phone."),
        ("repSayBand", "Make a playlist.", "Add more and play them in order."),
        ("repSayOnCard", "In your AirPods.", "Once, or again and again."),
        ("repSayLater", "In an hour.", "It starts by itself. Keep your AirPods in."),  # bara om Arons prov gått igenom (D281)
        ("repPlayAnswer", "Study for a quiz.", "Press for the answer."),
        ("repShop", "Start free.", "1,500 credits are included every month."),
    ],
    "sv": [
        ("repSayStart", "Vad vill du höra i örat?", "Skriv det, spela in eller bifoga en video."),
        ("repSaySimple", "Skriv eller klistra in.", "Eller tryck Skriv åt mig."),
        ("repSayRecord", "Spela in själv.", "Din egen röst, gratis."),
        ("repSayVideo", "Bifoga en video.", "Vi tar ut ljudet. Videon stannar på din telefon."),
        ("repSayBand", "Gör ett band.", "Lägg till fler och spela dem i ordning."),
        ("repSayOnCard", "I dina AirPods.", "En gång, eller om och om igen."),
        ("repSayLater", "Om en timme.", "Det börjar av sig självt. Ha dina AirPods i."),
        ("repPlayAnswer", "Plugga inför provet.", "Tryck för svaret."),
        ("repShop", "Börja gratis.", "1\u00a0500 krediter ingår varje månad."),
    ],
}[LANG]


def lines(d, text, font, width):
    """Raden under på högst två rader, bruten vid ett mellanslag så nära mitten som möjligt."""
    if d.textlength(text, font=font) <= width:
        return [text]
    words = text.split(" ")
    best = min(range(1, len(words)), key=lambda i: abs(d.textlength(" ".join(words[:i]), font=font) - d.textlength(" ".join(words[i:]), font=font)))
    return [" ".join(words[:best]), " ".join(words[best:])]


def make(src: Image.Image, title: str, sub: str) -> Image.Image:
    c = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(c)
    size = 112
    tf, sf = ImageFont.truetype(BOLD, size), ImageFont.truetype(REG, 52)
    while d.textlength(title, font=tf) > W - 120 and size > 72:  # Ke98: långa rubriker krymper, så att de får plats
        size -= 4
        tf = ImageFont.truetype(BOLD, size)
    tw = d.textlength(title, font=tf)
    d.text(((W - tw) / 2, 210 + (112 - size) // 2), title, font=tf, fill=INK)
    y = 210 + 160
    for k, line in enumerate(lines(d, sub, sf, W - 160)):
        d.text(((W - d.textlength(line, font=sf)) / 2, y + 68 * k), line, font=sf, fill=MUTED)
    top = y + 68 * 2 + 70  # plats för två rader på alla bilder, så att telefonerna står i samma höjd
    # Telefonen: skärmbilden i en mörk ram med iOS-hörn, beskuren av nederkanten.
    sw = 960
    shot = src.convert("RGB").resize((sw, round(src.height * sw / src.width)), Image.LANCZOS)
    bez, r = 26, 150
    x = (W - sw) // 2
    d.rounded_rectangle((x - bez, top - bez, x + sw + bez, top + shot.height + bez), r + bez, fill=BEZEL)
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, shot.width - 1, shot.height - 1), r, fill=255)
    c.paste(shot, (x, top), mask)
    return c


for i, (scene, title, sub) in enumerate(SHOTS, 1):
    p = OUT / f"{i}.jpg"
    pre = "en-" if LANG == "en" else ""
    make(Image.open(SRC / f"{pre}{scene}.png"), title, sub).save(p, quality=88, optimize=True, progressive=True)
    print(p, p.stat().st_size // 1024, "kB")
