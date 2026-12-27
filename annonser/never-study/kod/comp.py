import cv2, numpy as np, os, subprocess, math, random
from PIL import Image, ImageDraw, ImageFont
D='/home/claude/street'; R=f'{D}/r'; SH=f'{D}/shots'; FPS=30; W,H=1080,1920; PY=656; PW,PH=1080,608
FM='/usr/share/fonts/opentype/inter/InterDisplay-Medium.otf'; FS='/usr/share/fonts/opentype/inter/InterDisplay-SemiBold.otf'; FB='/usr/share/fonts/opentype/inter/Inter-Bold.otf'
def font(p,s): return ImageFont.truetype(p,s)
CAP=font(FM,62); LAB=font(FM,44); BIG=font(FS,118); NUMF=font(FB,26); TIT=font(FS,70); TAG=font(FM,27); CTA=font(FM,33)
LUT=np.array([min(255,int(255*((i/255)**1.15))) for i in range(256)],np.uint8)
LUT2=np.array([min(255,int(255*((i/255)**1.1))) for i in range(256)],np.uint8)
_haze={}
def glam(g,haze=True):
    h,w=g.shape; f=g.astype(np.float32)/255
    m=(g>8).astype(np.uint8); M=cv2.moments(m)
    cx,cy=(M['m10']/M['m00'],M['m01']/M['m00']) if M['m00']>0 else (w/2,h/2)
    key=(w,h,int(cx/8),int(cy/8))
    if key not in _haze:
        yy,xx=np.mgrid[0:h,0:w].astype(np.float32); _haze[key]=np.exp(-(((xx-cx)/(w*0.24))**2+((yy-cy)/(h*0.45))**2))*0.15
    small=cv2.resize(np.clip(f-0.6,0,1),(w//4,h//4))
    bloom=cv2.resize(cv2.GaussianBlur(small,(0,0),3)*0.9+cv2.GaussianBlur(small,(0,0),10)*0.6,(w,h))
    o=np.clip((_haze[key]*(1-m) if haze else 0)+f+bloom,0,1)
    return (o*255).astype(np.uint8)
def pod(scene,i):
    fs=sorted(os.listdir(f'{R}/out_{scene}')); f=fs[min(i,len(fs)-1)]
    return glam(cv2.LUT(cv2.imread(f'{R}/out_{scene}/{f}',0),LUT2),haze=scene not in ('p12','p13','p15'))
# ---------- screenshots: grayscale, inverted to a dark-mode look
def shot(name):
    im=cv2.imread(f'{SH}/{name}.png'); g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY); return g
def rrmask(w,h,r):
    m=np.zeros((h,w),np.uint8); cv2.rectangle(m,(r,0),(w-r,h),255,-1); cv2.rectangle(m,(0,r),(w,h-r),255,-1)
    for cx,cy in [(r,r),(w-r,r),(r,h-r),(w-r,h-r)]: cv2.circle(m,(cx,cy),r,255,-1,cv2.LINE_AA)
    return m
def phone(name,pw=300,screen_off=False):
    sw=pw-18; sh=int(sw*2868/1320); ph=sh+18
    body=np.zeros((ph,pw),np.uint8); a=rrmask(pw,ph,int(pw*0.16))
    body[:]=26; 
    # rim highlight: left and top edges brighter
    ramp=np.tile(np.linspace(110,20,24).astype(np.uint8),(ph,1)); body[:,:24]=np.maximum(body[:,:24],ramp)
    ramp2=np.tile(np.linspace(70,20,20).astype(np.uint8)[:,None],(1,pw)); body[:20,:]=np.maximum(body[:20,:],ramp2)
    scr=np.full((sh,sw),3,np.uint8) if screen_off else cv2.resize(shot(name),(sw,sh),interpolation=cv2.INTER_AREA)
    sm=rrmask(sw,sh,int(sw*0.14)); roi=body[9:9+sh,9:9+sw]; body[9:9+sh,9:9+sw]=np.where(sm>0,scr,roi)
    # dynamic island
    cv2.ellipse(body,(pw//2,9+int(sh*0.025)),(int(sw*0.15),int(sh*0.011)),0,0,360,0,-1,cv2.LINE_AA)
    if screen_off:  # faint reflection
        refl=np.zeros_like(body); cv2.line(refl,(0,int(ph*0.7)),(pw,int(ph*0.2)),40,int(pw*0.5)); refl=cv2.GaussianBlur(refl,(0,0),40)
        body=cv2.add(body,(refl*0.4).astype(np.uint8))
    return body,a
def persp(img,alpha,tl,tr,br,bl,outw,outh):
    h,w=img.shape; src=np.float32([[0,0],[w,0],[w,h],[0,h]]); dst=np.float32([tl,tr,br,bl])
    Mx=cv2.getPerspectiveTransform(src,dst)
    return cv2.warpPerspective(img,Mx,(outw,outh),flags=cv2.INTER_LINEAR), cv2.warpPerspective(alpha,Mx,(outw,outh),flags=cv2.INTER_LINEAR)
def place(canvas,img,alpha,cx,cy,scale=1.0,rot=0.0):
    h,w=img.shape; Mx=cv2.getRotationMatrix2D((w/2,h/2),rot,scale); Mx[0,2]+=cx-w/2; Mx[1,2]+=cy-h/2
    li=cv2.warpAffine(img,Mx,(PW,PH),flags=cv2.INTER_LINEAR); la=cv2.warpAffine(alpha,Mx,(PW,PH),flags=cv2.INTER_LINEAR).astype(np.float32)/255
    return (canvas*(1-la)+li*la).astype(np.uint8)
def screen_macro(name,crop,t,z0,z1,dx0,dx1,dy0=0,dy1=0):
    g=shot(name); x,y,w,h=crop; c=g[y:y+h,x:x+w]
    z=z0+(z1-z0)*t; ow=int(PW*z); oh=int(ow*h/w)
    big=cv2.resize(c,(ow,oh),interpolation=cv2.INTER_AREA if z<1 else cv2.INTER_CUBIC)
    cx=PW/2+(dx0+(dx1-dx0)*t); cy=PH/2+(dy0+(dy1-dy0)*t)
    out=np.zeros((PH,PW),np.uint8); x0=int(cx-ow/2); y0=int(cy-oh/2)
    sx0,sy0=max(0,-x0),max(0,-y0); dx,dy=max(0,x0),max(0,y0); cw=min(ow-sx0,PW-dx); ch=min(oh-sy0,PH-dy)
    if cw>0 and ch>0: out[dy:dy+ch,dx:dx+cw]=big[sy0:sy0+ch,sx0:sx0+cw]
    # screen glow + vignette + soft focus falloff like a macro lens
    vig=np.zeros((PH,PW),np.float32); cv2.ellipse(vig,(PW//2,PH//2),(int(PW*0.55),int(PH*0.62)),0,0,360,1,-1); vig=cv2.GaussianBlur(vig,(0,0),90)
    blur=cv2.GaussianBlur(out,(0,0),5)
    out=(out*vig+blur*(1-vig)*0.35).astype(np.uint8)
    band=np.ones((PH,1),np.float32); band[:150,0]=np.linspace(0.25,1,150); band[-150:,0]=np.linspace(1,0.25,150)
    return (out*band).astype(np.uint8)
def rings(canvas,cx,cy,t,n=3,maxr=260,col=200):
    over=np.zeros_like(canvas)
    for k in range(n):
        ph=(t*1.1+k/n)%1.0; r=int(30+ph*maxr); a=int(col*(1-ph))
        cv2.circle(over,(int(cx),int(cy)),r,a,3,cv2.LINE_AA)
    over=cv2.GaussianBlur(over,(0,0),1.2)
    return cv2.max(canvas,over)
def tap(canvas,cx,cy,tt):
    if tt<0 or tt>0.7: return canvas
    over=np.zeros_like(canvas); ph=tt/0.7
    cv2.circle(over,(int(cx),int(cy)),int(18+ph*120),int(230*(1-ph)),4,cv2.LINE_AA)
    cv2.circle(over,(int(cx),int(cy)),int(10+ph*40),int(255*(1-ph)),-1,cv2.LINE_AA)
    return cv2.max(canvas,cv2.GaussianBlur(over,(0,0),1.5))
# ---------- scenes: (start,end,num,label,labelpos,big)
S=[(0.0,2.133,1,None,None,None),(2.133,4.0,2,"The world's first\nAirPods app that",'tl',None),(4.0,4.767,3,None,None,'sees.'),
   (4.767,5.767,4,None,None,'thinks.'),(5.767,7.0,5,None,None,'answers.'),(7.0,8.5,6,'One click.','tl',None),
   (8.5,10.0,7,'Solve a problem.','tl',None),(10.0,11.5,8,'Prepare your notes in advance.','bl',None),(11.5,14.5,9,'Listen to your secret notes\nanywhere, everywhere.','tl',None),
   (14.5,15.9,10,'Record your own voice.','bl',None),(15.9,17.75,11,'During test or anywhere else.','tl',None),(17.75,19.6,12,'Even works when\nyour screen is off.','bl',None),
   (19.6,20.5,13,'Connect\nthe app.','ml',None),(20.5,20.5,14,None,None,None),(20.5,24.0,14,None,None,None)]
PH_SIMPLE=phone('en-repSaySimple',300); PH_START=phone('en-repSayStart',270); PH_OFF=phone('en-repSayStart',270,True); PH_QUIZ=phone('en-repPlayAnswer',340)
def visual(k,i,n,t,lt):
    c=np.zeros((PH,PW),np.uint8)
    if k==0:
        c=pod('p1',i)
    elif k==1: c=pod('p2',i)
    elif k==2:
        img,a=PH_SIMPLE; h,w=img.shape
        ii,aa=persp(img,a,(60,40),(w+20,0),(w-10,h),(40,h-30),w+60,h)
        c=place(c,ii,aa,PW*0.62-90*t,PH*0.62,0.92+0.05*t,-8)
    elif k==3: c=(screen_macro('en-repSayStart',(60,790,1200,640),t,0.97,1.04,15,-15,0,0)*0.72).astype(np.uint8)
    elif k==4:
        c=pod('p5',i); c=rings(c,210,255,lt)
    elif k==5:
        c=pod('p6',i); c=tap(c,560,300,lt-0.45)
    elif k==6: c=(screen_macro('en-repPlayAnswer',(60,1000,1200,700),t,0.95,1.02,15,-15,30,30)*0.72).astype(np.uint8)
    elif k==7: c=screen_macro('en-repSayBand',(60,520,1200,520),t,0.97,1.04,-15,15,30,30)
    elif k==8: c=screen_macro('en-repSayOnCard',(60,470,1200,560),t,0.97,1.04,15,-15,55,55)
    elif k==9: c=screen_macro('en-repSayRecord',(60,520,1200,720),t,0.97,1.04,-15,15,30,30)
    elif k==10: c=screen_macro('en-repSaySimple',(60,520,1200,580),t,0.97,1.04,15,-15,30,30)
    elif k==11:
        img,a=PH_OFF; h,w=img.shape
        ii,aa=persp(img,a,(130,0),(w+40,30),(w-30,h-10),(0,h-60),w+60,h)
        c=place(c,ii,aa,PW*0.42,PH*0.55,0.62+0.03*t,-62)
        p=cv2.resize(pod('p12',int(i*30/max(1,n))),(330,330)); c[230:560,700:1030]=np.maximum(c[230:560,700:1030],p)
    elif k==12:
        img,a=PH_START; c=place(c,img,a,PW*0.56,PH*0.56,0.95+0.06*t,4)
        p=cv2.resize(pod('p13',int(i*49/max(1,n))),(300,300)); c[250:550,760:1060]=np.maximum(c[250:550,760:1060],p)
    elif k==13:
        img,a=PH_QUIZ; h,w=img.shape
        ii,aa=persp(img,a,(0,60),(w+40,0),(w+70,h),(30,h-40),w+80,h)
        c=place(c,ii,aa,PW*0.58+40*(1-t),PH*0.78,1.15+0.08*t,-14)
    elif k==14:
        p=cv2.resize(pod('p15',i),(260,260)); c[30:290,410:670]=np.maximum(c[30:290,410:670],p)
    return c
def draw_text(pil,k,lt,dur):
    d=ImageDraw.Draw(pil); s=S[k]
    # number circle
    cx,cy=PW-52,PY+48; d.ellipse([cx-21,cy-21,cx+21,cy+21],fill=255); n=str(s[2]); tw=d.textlength(n,font=NUMF); d.text((cx-tw/2,cy-17),n,font=NUMF,fill=0)
    def typ(txt,f,speed=0.045,start=0.12):
        speed=min(speed,(dur*0.55)/max(1,len(txt)))
        m=max(0,int((lt-start)/speed)); return txt[:m]
    if s[3]:
        txt=typ(s[3],LAB); 
        if s[4]=='tl': d.multiline_text((52,PY+34),txt,font=LAB,fill=255,spacing=6)
        elif s[4]=='bl':
            bb=d.multiline_textbbox((0,0),s[3],font=LAB,spacing=6); d.multiline_text((52,PY+PH-36-(bb[3]-bb[1])),txt,font=LAB,fill=255,spacing=6)
        elif s[4]=='ml': d.multiline_text((52,PY+PH//2-50),txt,font=LAB,fill=255,spacing=6)
    if s[5]:
        txt=typ(s[5],BIG,0.035,0.02); d.text((50,PY+PH-36-118),txt,font=BIG,fill=255)
    if k==14:
        def ctext(y,txt,f,fill): tw=d.textlength(txt,font=f); d.text(((PW-tw)/2,y),txt,font=f,fill=fill)
        ctext(PY+300,'EarMind 1.0',TIT,255)
        ctext(PY+392,'The world\'s first AirPods app that sees, thinks and answers.',TAG,170)
        if lt>2.0: ctext(PY+470,'Coming soon on the App Store',CTA,235)
def frame_base():
    pil=Image.new('L',(W,H),0); d=ImageDraw.Draw(pil)
    for j,line in enumerate(['Never learn for school','anymore']):
        tw=d.textlength(line,font=CAP); d.text(((W-tw)/2,430+j*78),line,font=CAP,fill=255)
    return pil
BASE=np.array(frame_base())
os.makedirs(f'{D}/seg',exist_ok=True); parts=[]
only=os.environ.get('ONLY'); stills=os.environ.get('STILLS')
for k,s in enumerate(S):
    if only and str(k) not in only.split(','): continue
    st,en=s[0],s[1]; n=int(round((en-st)*FPS)); dur=en-st
    if n<=0: continue
    out=f'{D}/seg/s{k:02d}.mp4'; tmp=out.replace('.mp4','.tmp.mp4')
    idxs=range(n) if not stills else [int(n*float(x)) for x in stills.split(',')]
    if not stills:
        p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','gray','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-crf','16','-preset','veryfast','-pix_fmt','yuv420p',tmp],stdin=subprocess.PIPE)
    for i in idxs:
        lt=i/FPS; t=i/max(1,n-1)
        v=visual(k,i,n,t,lt)
        if 6<=k<=10 and i<12: v=(v*[0.12,1,0.35,1,0.7,1,0.2,1,1,0.85,1,1][i]).astype(np.uint8)
        if k==0 and lt<0.4: v=np.maximum(v,np.uint8(255*(1-lt/0.4)**1.5)).astype(np.uint8) if True else v
        if s[3] or s[5]:
            band=np.ones((PH,1),np.float32)
            if s[4]=='tl': band[:200,0]=np.clip(np.linspace(-0.35,1,200),0.0,1)
            if s[4]=='bl' or s[5]: band[-210:,0]=np.minimum(band[-210:,0],np.clip(np.linspace(1,-0.35,210),0.0,1))
            if s[4]=='ml': pass
            v=(v*band).astype(np.uint8)
        gr=np.random.default_rng(k*1000+i).normal(0,2.2,(PH,PW)).astype(np.float32)
        v=np.clip(v.astype(np.float32)+gr*(v>3),0,255).astype(np.uint8)
        fr=BASE.copy(); fr[PY:PY+PH]=v
        pil=Image.fromarray(fr); draw_text(pil,k,lt,dur); fr=np.array(pil)
        if stills: cv2.imwrite(f'{D}/seg/still_{k:02d}_{i:03d}.png',fr)
        else: p.stdin.write(fr.tobytes())
    if not stills:
        p.stdin.close(); p.wait(); os.replace(tmp,out)
    parts.append(out)
if not stills and not only:
    open(f'{D}/seg/list.txt','w').write(''.join(f"file '{x}'\n" for x in parts))
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-safe','0','-i',f'{D}/seg/list.txt','-c','copy','-movflags','+faststart','/mnt/user-data/outputs/earmind_never_study.mp4'],check=True)
    print('done')
