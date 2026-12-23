"""Kelly (2026-12-21, D335): den publika sidan som 1.1 (Välkommen → Start, klistra in och lyssna, Fler sätt, Dela).

UTKAST, inte publicerat: allt skrivs till docs/site-1-1/ (utanför site/, så Vercel deployar inget). När 1.1 är ute
och Deangelo säger till: kopiera docs/site-1-1/ över site/ (index.html, sv.html, start.html, sv/start.html, img/).
Ord och bilder följer appen på `next` (Fables skärmar), inte main: main säger "Spela nu", next "Spela i AirPods".
SHARE = False tills Aron har provat "Spela i EarMind" i delningsbladet på telefonen (D351): då tas steget med.
Kör från repots rot:  python3 -I scripts/site/site-1-1.py [<mapp med skärmbilder: <namn>.png och en-<namn>.png>]
Utan mapp görs bara sidorna. Med mapp görs bilderna om till docs/site-1-1/img/11/<en|sv>-<namn>.webp (600 px breda).
"""
import html
import re
import sys
from pathlib import Path

SHARE = False
SITE = Path("site")
OUT = Path("docs/site-1-1")

# Samma sida som scripts/site/start-page.py, men med tre/fyra steg som 1.1. CSS och sidskal återanvänds därifrån.
sp = Path("scripts/site/start-page.py").read_text(encoding="utf-8")
ns = {}
head = sp[:sp.index("T = {")]
tail = sp[sp.index("def page(t):"):sp.index("if len(sys.argv) > 1:")]
exec(head.replace("import sys\n", "import sys\n", 1) + tail, ns)  # definierar CSS, src, page()

STEPS = {
    "en": [
        ("fsWelcome", "Open EarMind",
         "Install EarMind and open it. The welcome screen shows what it does. Tap <b>Continue</b>. No account is needed.",
         "the welcome screen: Paste or snap your notes, Listen to them in your AirPods, Turn them into a quiz"),
        ("repSayText", "Paste your notes and tap Play in AirPods",
         "On the first screen, paste or type your notes, or tap <b>Snap</b> to photograph a page. Tap <b>Play in AirPods</b>. "
         "The first time, a short note says that an AI service makes the sound; tap <b>I understand, continue</b>. "
         "It plays now, once. Tap <b>Change</b> for later, longer, voice and speed.",
         "the notes in the field and the button Play in AirPods"),
        ("repTextPlay", "Control it with your AirPods",
         "Press once to pause, twice for the next sentence, three times for the previous one. EarMind does not use the microphone for this.",
         "the player: the sentence being read, the time left and the three presses"),
        ("repHomeNew", "More ways to add your notes",
         "Tap <b>More ways</b> for a file (PDF or Word), a link, pictures, a recording of your own voice (free) or a video. "
         "Text, PDFs and pictures are read on your phone. A link or a Word document is read by our server. Photos and documents aren't saved.",
         "the first screen with Paste, Snap, Write it for me and More ways"),
    ],
    "sv": [
        ("fsWelcome", "Öppna EarMind",
         "Installera EarMind och öppna den. Välkomstskärmen visar vad den gör. Tryck <b>Fortsätt</b>. Du behöver inget konto.",
         "välkomstskärmen: Klistra in eller fota dina anteckningar, Lyssna på dem i dina AirPods, Gör ett prov av dem"),
        ("repSayText", "Klistra in dina anteckningar och tryck Spela i AirPods",
         "På första skärmen klistrar du in eller skriver dina anteckningar, eller trycker <b>Fota</b> och fotograferar en sida. Tryck <b>Spela i AirPods</b>. "
         "Första gången säger en kort ruta att en AI-tjänst gör ljudet; tryck <b>Jag förstår, fortsätt</b>. "
         "Det spelas nu, en gång. Tryck <b>Ändra</b> för senare, längre, röst och hastighet.",
         "anteckningarna i fältet och knappen Spela i AirPods"),
        ("repTextPlay", "Styr med dina AirPods",
         "Tryck en gång för att pausa, två gånger för nästa mening och tre gånger för förra. EarMind använder inte mikrofonen till det.",
         "spelaren: meningen som läses, tid kvar och de tre trycken"),
        ("repHomeNew", "Fler sätt att lägga in dina anteckningar",
         "Tryck <b>Fler sätt</b> för en fil (pdf eller Word), en länk, bilder, en inspelning med din egen röst (gratis) eller en video. "
         "Text, pdf och bilder läses på telefonen. En länk eller ett Word-dokument läses av vår server. Foton och dokument sparas inte.",
         "första skärmen med Klistra in, Fota, Skriv åt mig och Fler sätt"),
    ],
}
if SHARE:
    STEPS["en"].append(("repSayShared", "Share to EarMind",
        "In Notes, Safari or Files, tap Share and choose <b>Play in EarMind</b>. Then open EarMind and tap <b>Play in AirPods</b>.",
        "the notes in the field after sharing"))
    STEPS["sv"].append(("repSayShared", "Dela till EarMind",
        "I Anteckningar, Safari eller Filer trycker du på Dela och väljer <b>Spela i EarMind</b>. Öppna sedan EarMind och tryck <b>Spela i AirPods</b>.",
        "anteckningarna i fältet efter en delning"))

T = {
    "en": {"lang": "en", "path": "/start", "home": "/", "support": "/support",
           "title": "Get started with EarMind",
           "desc": "Open EarMind, paste your notes and tap Play in AirPods. Control it by pressing your AirPods.",
           "h1": "Get started",
           "lead": "From the first screen to your notes in your AirPods in a few taps.",
           "note": 'More questions? See <a href="/support">Help and support</a>.',
           "back": "Back to EarMind", "alt": "Screen from the app: ", "steps": STEPS["en"]},
    "sv": {"lang": "sv", "path": "/sv/start", "home": "/sv", "support": "/sv/support",
           "title": "Kom igång med EarMind",
           "desc": "Öppna EarMind, klistra in dina anteckningar och tryck Spela i AirPods. Styr med dina AirPods.",
           "h1": "Kom igång",
           "lead": "Från första skärmen till dina anteckningar i dina AirPods med några tryck.",
           "note": 'Fler frågor? Se <a href="/sv/support">Hjälp och support</a>.',
           "back": "Tillbaka till EarMind", "alt": "Skärm ur appen: ", "steps": STEPS["sv"]},
}

def page11(t):
    s = ns["page"](t)
    s = s.replace("/img/start/", "/img/11/")
    return s.replace("genererad av scripts/site/start-page.py", "genererad av scripts/site/site-1-1.py (UTKAST 1.1, ej publicerat)")

def swap(text, old, new, n=1):
    assert text.count(old) == n, (old[:60], text.count(old))
    return text.replace(old, new)

def index_en():
    s = (SITE / "index.html").read_text(encoding="utf-8")
    s = swap(s, "Then tap <b>Play</b>. It plays now, once. Want it later or longer? Choose <b>In an hour</b>, or <b>For 15 minutes</b> or <b>For an hour</b>. <b>+ Add more</b> makes a playlist.",
             "Then tap <b>Play in AirPods</b>. It plays now, once. Want it later or longer? Tap <b>Change</b> and choose <b>In an hour</b>, <b>For 15 minutes</b> or <b>For an hour</b>. <b>Add another text</b> makes a playlist. A file, a link, a recording or a video? Tap <b>More ways</b>.")
    s = swap(s, "<p>Tap <b>New quiz</b> and add photos, a document, a link or text. Choose <b>Questions</b> or <b>Read aloud</b>.</p><img class=\"shot\" src=\"img/en/app-fota.webp\" width=\"300\" height=\"652\" loading=\"lazy\" alt=\"The New quiz screen with Questions or Read aloud and the ways to add material.\">",
             "<p>Tap <b>New quiz</b> and add photos, a document, a link or text. EarMind makes questions and answers.</p><img class=\"shot\" src=\"img/11/en-repMaterial.webp\" width=\"300\" height=\"652\" loading=\"lazy\" alt=\"The New quiz screen with Take photos, Choose photos, Type text, Add document and Paste link.\">")
    return s

def index_sv():
    s = (SITE / "sv.html").read_text(encoding="utf-8")
    s = swap(s, "Tryck sedan <b>Spela</b>. Det spelas nu, en gång. Vill du ha det senare eller längre? Välj <b>Om en timme</b>, eller <b>I en kvart</b> eller <b>I en timme</b>. <b>+ Lägg till fler</b> gör ett band.",
             "Tryck sedan <b>Spela i AirPods</b>. Det spelas nu, en gång. Vill du ha det senare eller längre? Tryck <b>Ändra</b> och välj <b>Om en timme</b>, <b>I en kvart</b> eller <b>I en timme</b>. <b>Lägg till en text till</b> gör ett band. En fil, en länk, en inspelning eller en video? Tryck <b>Fler sätt</b>.")
    s = swap(s, "<p>Tryck <b>Nytt prov</b> och fota sidorna. Välj <b>Frågor</b>, eller <b>Läs upp texten</b> om du vill lyssna på materialet.</p><img class=\"shot\" src=\"img/app-fota.webp\" width=\"300\" height=\"652\" loading=\"lazy\" alt=\"Skärmen Nytt prov i appen: provets namn, valet Frågor eller Läs upp texten, och Fota sidor, Välj bilder, Skriv text, Lägg till dokument och Klistra in länk.\">",
             "<p>Tryck <b>Nytt prov</b> och fota sidorna, eller lägg till bilder, ett dokument, en länk eller text. EarMind gör frågor och svar.</p><img class=\"shot\" src=\"img/11/sv-repMaterial.webp\" width=\"300\" height=\"652\" loading=\"lazy\" alt=\"Skärmen Nytt prov i appen: Fota sidor, Välj bilder, Skriv text, Lägg till dokument och Klistra in länk.\">")
    s = swap(s, "Välj Läs upp texten i Nytt prov, så läses materialet upp som en löpande text.",
             "Klistra in eller skriv texten på första skärmen och tryck Spela i AirPods.", n=2)
    return s

OUT.mkdir(parents=True, exist_ok=True)
(OUT / "sv").mkdir(exist_ok=True)
files = {OUT / "index.html": index_en(), OUT / "sv.html": index_sv(),
         OUT / "start.html": page11(T["en"]), OUT / "sv" / "start.html": page11(T["sv"])}
for path, text in files.items():
    path.write_text(text, encoding="utf-8")
    print(path, path.stat().st_size, "byte")

if len(sys.argv) > 1:
    from PIL import Image
    shots = Path(sys.argv[1])
    out = OUT / "img" / "11"
    out.mkdir(parents=True, exist_ok=True)
    names = {n for lang in T for n, *_ in T[lang]["steps"]} | {"repMaterial"}
    for lang in ("en", "sv"):
        for name in sorted(names):
            png = shots / (f"en-{name}.png" if lang == "en" else f"{name}.png")
            if not png.exists():
                continue
            im = Image.open(png).convert("RGB").resize((600, 1304), Image.LANCZOS)
            dst = out / f"{lang}-{name}.webp"
            im.save(dst, quality=80, method=6)
            print(dst, dst.stat().st_size, "byte")
