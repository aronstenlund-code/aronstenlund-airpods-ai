from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import glob, subprocess
W,H=1080,1350
S='/home/claude/shots/'
def font(st,sz):
    p=subprocess.check_output(['fc-match','-f','%{file}',st]).decode()
    f=ImageFont.truetype(p,sz)
    if 'Variable' in p or '[' in p: f.set_variation_by_name(st.split('style=')[1])
    return f
F=lambda s:font('Inter:style=ExtraBold',s); M=lambda s:font('Inter:style=Medium',s); B=lambda s:font('Inter:style=Black',s)
BLUE=(70,150,255); RED=(255,60,70)
def bg():
    g=Image.new('RGB',(W//4,H//4),(9,10,15)); d=ImageDraw.Draw(g)
    d.ellipse((-110,60,90,310),fill=(18,70,170)); d.ellipse((180,60,380,310),fill=(165,18,30))
    return g.filter(ImageFilter.GaussianBlur(38)).resize((W,H),Image.BICUBIC)
def wrap(d,t,f,w):
    out=[];l=''
    for word in t.split():
        n=(l+' '+word).strip()
        if d.textlength(n,font=f)>w and l: out.append(l);l=word
        else:l=n
    out.append(l);return out
def fit(d,t,fn,sz,w,maxl):
    while True:
        f=fn(sz);ls=wrap(d,t,f,w)
        if len(ls)<=maxl:return f,ls,sz
        sz-=2
def phone(im,shot):
    pw,ph=500,590; x,y=(W-pw)//2,335
    s=Image.open(S+shot).convert('RGB').crop((0,0,1320,int(ph*1320/pw))).resize((pw,ph),Image.LANCZOS)
    for col,dx in ((BLUE,-16),(RED,16)):
        g=Image.new('L',(W,H),0); ImageDraw.Draw(g).rounded_rectangle((x+dx,y,x+pw+dx,y+ph),60,fill=210)
        g=g.filter(ImageFilter.GaussianBlur(28)); im.paste(col,(0,0),g)
    d=ImageDraw.Draw(im); d.rounded_rectangle((x-12,y-12,x+pw+12,y+ph+12),70,fill=(20,20,24),outline=(120,122,132),width=3)
    m=Image.new('L',(pw,ph),0); ImageDraw.Draw(m).rounded_rectangle((0,0,pw,ph),58,fill=255)
    im.paste(s,(x,y),m)
def card(im,box,label,text,col):
    d=ImageDraw.Draw(im); x0,y0,x1,y1=box
    d.rounded_rectangle(box,34,fill=(14,16,24),outline=col,width=5)
    d.text((x0+30,y0+28),label,font=B(31),fill=col)
    f,ls,sz=fit(d,text,M,36,x1-x0-60,6)
    for i,l in enumerate(ls): d.text((x0+30,y0+88+i*sz*1.28),l,font=f,fill=(245,246,250))
def meme(name,handle,head,light,dark,shot):
    im=bg(); d=ImageDraw.Draw(im)
    f,ls,sz=fit(d,head,F,66,960,3); lh=sz*1.16; y=165-lh*len(ls)/2
    for i,l in enumerate(ls): d.text((W/2,y+i*lh+lh/2),l,font=f,fill='white',anchor='mm')
    phone(im,shot)
    card(im,(40,962,528,1272),'LJUSA SIDAN',light,BLUE)
    card(im,(552,962,1040,1272),'MÖRKA SIDAN',dark,RED)
    d=ImageDraw.Draw(im)
    d.text((W/2,1312),f'EarMind  ·  @{handle}  ·  inte skolans konto',font=M(25),fill=(160,164,178),anchor='mm')
    im.save(f'/home/claude/memes/{name}.png')
SL,NR,OR='earmind.sodralatin','earmind.norrareal','earmind.ostrareal'
meme('sodra-latin-1',SL,'Södra Latin: körrep i eftermiddag, glosförhör imorgon',
 'Loopar glosorna hela vägen till repet. De sitter.','Sjunger svaren tyst för dig själv på förhöret. Inte tillräckligt tyst.','repSayOnCard.png')
meme('sodra-latin-2',SL,'Huset är från 1891. Din pluggteknik behöver inte vara det.',
 'Spelar in anteckningarna och lyssnar på vägen hem.','”Det är bara en metronom, jag lovar.” Provet: F.','repSayRecord.png')
meme('sodra-latin-3',SL,'När Läroverksfejden närmar sig',
 'Kör frågorna i öronen tills hela laget kan dem.','Sätter in en fyrstämmig kör så att motståndarna inte hör frågan.','repSaySimple.png')
meme('norra-real-1',NR,'Oscar II invigde Norra Real 1890. Han hade inga AirPods.',
 'Det har du. Lyssna på provfrågorna tills de sitter.','”AirPoden? Det är ett örhänge.” Ingen går på det.','repSayStart.png')
meme('norra-real-2',NR,'Grattis, du kom in på Norra Real. Här är första provet.',
 'Biologin på repeat i en kvart före. Lugn puls.','Håret över örat, stel blick, samtal hos rektorn.','repSayBand.png')
meme('norra-real-3',NR,'Roslagsgatan 1, kvart i åtta, prov första lektionen',
 'Du har hört frågorna hela promenaden dit.','Du har googlat ”hur gömmer man en AirPod” hela promenaden dit.','repSayOnCard.png')
meme('ostra-real-1',OR,'Östra Real: två lejon i kårvapnet, två AirPods i öronen',
 'Pluggar som ett lejon.','Sover som ett lejon och hoppas att AirPoden löser det. Det gör den inte.','repSaySimple.png')
meme('ostra-real-2',OR,'Invigt av Gustav V 1911. Han fick klara sig utan glosor i örat.',
 'Tar initiativ och läser in glosorna själv. Gratis.','Tar initiativ och viskar ”vad blev trean?” till bänkgrannen.','repSayRecord.png')
meme('ostra-real-3',OR,'Östra Real laddar för Läroverksfejden',
 'Vinner för att ni har pluggat.','”Domaren behöver inte veta allt.” Domaren vet allt.','repSayStart.png')
