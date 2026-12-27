import math, os, subprocess, sys
FPS=30
def lerp(a,b,t): return a+(b-a)*t
def ease(t): return t*t*(3-2*t)
# each scene: list of lines; line = "1 yaw pitch roll ox oy oz camx camy camz tx ty tz fov sweep expo"
def p1(n):  # floating pod rotating, stem to lower right
    L=[]
    for i in range(n):
        t=i/(n-1); 
        L.append(f"1 {lerp(-0.6,0.9,t):.4f} 0.25 {lerp(1.15,1.0,t):.4f}  -0.9 0.35 0  0 0 5.6  0.1 -0.1 0  30 {lerp(-1.2,1.4,t):.4f} 1.35")
    return L
def p2(n):  # macro glide along stem
    L=[]
    for i in range(n):
        t=ease(i/(n-1))
        L.append(f"1 1.9 0.15 1.35  0 0 0  {lerp(-0.2,1.5,t):.4f} {lerp(0.2,-0.4,t):.4f} 2.6  {lerp(0.2,1.7,t):.4f} {lerp(-0.1,-0.5,t):.4f} 0  32 {lerp(0.3,2.0,t):.4f} 1.35")
    return L
def p5(n):  # head macro slow rotate
    L=[]
    for i in range(n):
        t=i/(n-1)
        L.append(f"1 {lerp(-0.9,-0.5,t):.4f} 0.2 0.25  0 0 0  0.4 0.3 3.4  0.15 0.0 0  30 {lerp(-0.6,0.5,t):.4f} 1.35")
    return L
def p6(n):  # stem close-up for tap
    L=[]
    for i in range(n):
        t=i/(n-1)
        L.append(f"1 {lerp(1.3,1.6,t):.4f} 0.1 0.45  0 0.9 0  0 -0.3 {lerp(5.6,5.1,t):.4f}  0.3 -0.3 0  30 {lerp(0.8,1.5,t):.4f} 1.35")
    return L
def small(n,y0,y1):  # pod alone, framed for compositing beside a phone
    L=[]
    for i in range(n):
        t=i/(n-1)
        L.append(f"1 {lerp(y0,y1,t):.4f} 0.2 0.35  0 1.0 0  0 -0.2 11  0 -0.2 0  30 {lerp(-0.4,0.6,t):.4f} 1.35")
    return L
S={'p1':(p1(64),1080,608),'p2':(p2(56),1080,608),'p5':(p5(37),1080,608),'p6':(p6(45),1080,608),
   'p12':(small(30,0.3,0.5),600,600),'p13':(small(49,0.5,0.9),600,600),'p15':(small(105,-0.4,1.2),600,600)}
which=sys.argv[1:] or list(S)
for k in which:
    L,W,H=S[k]
    if 'preview' in os.environ: L=[L[0],L[-1]]
    os.makedirs(f'out_{k}',exist_ok=True)
    for f in os.listdir(f'out_{k}'): os.remove(f'out_{k}/{f}')
    open(f'{k}.txt','w').write('\n'.join(L)+'\n')
    subprocess.run(['./pod',str(W),str(H),f'{k}.txt',f'out_{k}'],check=True)
