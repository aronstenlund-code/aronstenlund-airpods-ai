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
# Ke (D374, 2026-12-31): Fables nio butiksscener (punkt 72). "Om en timme" bara om provet med låst skärm gått igenom (D281).
SHOTS = {
    "en": [
        ("appStoreStart", "What do you want to hear?", "Type it, paste it or snap it."),
        ("appStoreText", "Your notes, in your ear.", "Type or paste, then tap Play in AirPods."),
        ("appStoreSnap", "Snap your notes.", "Check the text, then play it."),
        ("appStorePlayer", "In your AirPods.", "Once, or again and again."),
        ("appStoreBand", "Make a playlist.", "Add more and play them in order."),
        ("appStoreLater", "In an hour.", "It starts by itself. Keep your AirPods in."),
        ("appStoreQuestions", "Study for a quiz.", "Questions with answers, one press away."),
        ("appStorePlayed", "Practice what\u2019s hard.", "Go again with the ones you asked about."),
        ("appStoreShop", "Start free.", "1,500 credits are included every month."),
    ],
    "sv": [
        ("appStoreStart", "Vad vill du höra i örat?", "Skriv, klistra in eller fota."),
        ("appStoreText", "Dina anteckningar i örat.", "Skriv eller klistra in och tryck Spela i AirPods."),
        ("appStoreSnap", "Fota dina anteckningar.", "Kolla texten och spela den."),
        ("appStorePlayer", "I dina AirPods.", "En gång, eller om och om igen."),
        ("appStoreBand", "Gör ett band.", "Lägg till mer och spela i ordning."),
        ("appStoreLater", "Om en timme.", "Det börjar av sig självt. Ha dina AirPods i."),
        ("appStoreQuestions", "Plugga inför provet.", "Frågor med svar, ett tryck bort."),
        ("appStorePlayed", "Öva på det svåra.", "Kör igen med dem du bad om svaret på."),
        ("appStoreShop", "Börja gratis.", "1\u00a0500 krediter ingår varje månad."),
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
