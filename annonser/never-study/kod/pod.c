// AirPod Pro raymarcher, grayscale, black void, rim lighting. Reads frames from params file.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct{float x,y,z;}v3;
static inline v3 V(float x,float y,float z){v3 r={x,y,z};return r;}
static inline v3 add(v3 a,v3 b){return V(a.x+b.x,a.y+b.y,a.z+b.z);}
static inline v3 sub(v3 a,v3 b){return V(a.x-b.x,a.y-b.y,a.z-b.z);}
static inline v3 mul(v3 a,float s){return V(a.x*s,a.y*s,a.z*s);}
static inline float dot(v3 a,v3 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline float len(v3 a){return sqrtf(dot(a,a));}
static inline v3 nrm(v3 a){float l=len(a);return mul(a,1.f/l);}
static inline v3 cross(v3 a,v3 b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
static inline float smin(float a,float b,float k){float h=fmaxf(k-fabsf(a-b),0.f)/k;return fminf(a,b)-h*h*k*0.25f;}
static inline float clampf(float x,float a,float b){return x<a?a:(x>b?b:x);}
float sdRoundCone(v3 p,v3 a,v3 b,float r1,float r2){
  v3 ba=sub(b,a); float l2=dot(ba,ba); float rr=r1-r2; float a2=l2-rr*rr; float il2=1.f/l2;
  v3 pa=sub(p,a); float y=dot(pa,ba); float z=y-l2; v3 xv=sub(mul(pa,l2),mul(ba,y)); float x2=dot(xv,xv);
  float y2=y*y*l2; float z2=z*z*l2; float k=(rr>0?1:-1)*rr*rr*x2;
  if((z>0?1:-1)*a2*z2>k) return sqrtf(x2+z2)*il2-r2;
  if((y>0?1:-1)*a2*y2<k) return sqrtf(x2+y2)*il2-r1;
  return (sqrtf(x2*a2*il2)+y*rr)*il2-r1;
}
float sdEll(v3 p,v3 r){float k0=len(V(p.x/r.x,p.y/r.y,p.z/r.z));float k1=len(V(p.x/(r.x*r.x),p.y/(r.y*r.y),p.z/(r.z*r.z)));return k0*(k0-1.f)/k1;}
// rotation matrix (object)
float M[9];
static inline v3 rot(v3 p){return V(M[0]*p.x+M[1]*p.y+M[2]*p.z,M[3]*p.x+M[4]*p.y+M[5]*p.z,M[6]*p.x+M[7]*p.y+M[8]*p.z);}
int NPOD=1; v3 OFF[2]; float RM[2][9];
float podLocal(v3 p,int*mat){
  // head tilted slightly forward relative to the stem (classic AirPods look)
  float ca=cosf(0.32f), sa=sinf(0.32f);
  v3 h=V(p.x, ca*p.y - sa*p.z, sa*p.y + ca*p.z);
  float head=sdEll(h,V(0.74f,0.70f,0.80f));
  float bulb=sdEll(sub(h,V(0.f,0.14f,0.52f)),V(0.47f,0.44f,0.42f));
  float hd=smin(head,bulb,0.28f);
  v3 q=V(p.x*1.12f,p.y,p.z);                       // slightly flattened stem
  float stem=sdRoundCone(q,V(0.f,-0.40f,-0.18f),V(0.f,-2.62f,-0.30f),0.30f,0.245f);
  float cut=-(p.y+2.80f);                            // flat bottom
  stem=fmaxf(stem,cut);
  float d=smin(hd,stem,0.42f);
  if(mat){ *mat=0;
     if(p.y<-2.64f) *mat=2;                          // silver bottom cap
     v3 g=sub(h,V(0.f,0.17f,0.93f)); if(len(V(g.x/0.17f,g.y/0.12f,g.z/0.10f))<1.f) *mat=3;   // speaker mesh
     v3 s2=sub(h,V(0.32f,0.30f,-0.66f)); if(len(V(s2.x/0.12f,s2.y/0.07f,s2.z/0.2f))<1.f) *mat=3; // sensor
     v3 m=sub(p,V(0.f,-2.80f,-0.30f)); if(fabsf(m.y)<0.02f && len(V(m.x/0.13f,0,m.z/0.1f))<1.f) *mat=3; }
  return d;
}
float map(v3 p,int*mat){
  float best=1e9; int bm=0;
  for(int i=0;i<NPOD;i++){ memcpy(M,RM[i],sizeof M); v3 q=rot(sub(p,OFF[i])); int m; float d=podLocal(q,&m); if(d<best){best=d;bm=m;} }
  if(mat)*mat=bm; return best;
}
v3 normal(v3 p){const float e=0.0015f; return nrm(V(map(add(p,V(e,0,0)),0)-map(sub(p,V(e,0,0)),0),map(add(p,V(0,e,0)),0)-map(sub(p,V(0,e,0)),0),map(add(p,V(0,0,e)),0)-map(sub(p,V(0,0,e)),0)));}
void mkrot(float*R,float yaw,float pitch,float roll){
  float cy=cosf(yaw),sy=sinf(yaw),cp=cosf(pitch),sp=sinf(pitch),cr=cosf(roll),sr=sinf(roll);
  // R = Rz(roll)*Rx(pitch)*Ry(yaw), we need inverse for world->local: transpose
  float Ry[9]={cy,0,sy, 0,1,0, -sy,0,cy}; float Rx[9]={1,0,0, 0,cp,-sp, 0,sp,cp}; float Rz[9]={cr,-sr,0, sr,cr,0, 0,0,1};
  float A[9],B[9];
  for(int i=0;i<3;i++)for(int j=0;j<3;j++){A[i*3+j]=0;for(int k=0;k<3;k++)A[i*3+j]+=Rx[i*3+k]*Ry[k*3+j];}
  for(int i=0;i<3;i++)for(int j=0;j<3;j++){B[i*3+j]=0;for(int k=0;k<3;k++)B[i*3+j]+=Rz[i*3+k]*A[k*3+j];}
  for(int i=0;i<3;i++)for(int j=0;j<3;j++)R[i*3+j]=B[j*3+i];
}
int main(int argc,char**argv){
  int W=atoi(argv[1]),H=atoi(argv[2]); FILE*pf=fopen(argv[3],"r"); const char*outdir=argv[4];
  unsigned char*img=malloc(W*H); char line[512]; int fi=0;
  while(fgets(line,sizeof line,pf)){
    // n yaw pitch roll ox oy oz [yaw2 pitch2 roll2 ox2 oy2 oz2] camx camy camz tx ty tz fov sweep expo
    float a[24]={0}; int n=sscanf(line,"%f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f",
      &a[0],&a[1],&a[2],&a[3],&a[4],&a[5],&a[6],&a[7],&a[8],&a[9],&a[10],&a[11],&a[12],&a[13],&a[14],&a[15],&a[16],&a[17],&a[18],&a[19],&a[20],&a[21],&a[22],&a[23]);
    if(n<10) continue;
    NPOD=(int)a[0]; int k=1;
    for(int i=0;i<NPOD;i++){mkrot(RM[i],a[k],a[k+1],a[k+2]);OFF[i]=V(a[k+3],a[k+4],a[k+5]);k+=6;}
    v3 ro=V(a[k],a[k+1],a[k+2]); v3 ta=V(a[k+3],a[k+4],a[k+5]); float fov=a[k+6],sweep=a[k+7],expo=a[k+8];
    v3 fw=nrm(sub(ta,ro)); v3 rt=nrm(cross(fw,V(0,1,0))); v3 up=cross(rt,fw);
    float f=1.f/tanf(fov*0.5f*3.14159f/180.f);
    v3 Lk=nrm(V(0.35f,0.85f,0.55f)), Lr1=nrm(V(-0.75f,0.30f,-0.85f)), Lr2=nrm(V(0.80f,0.10f,-0.85f));
    v3 Ls=nrm(V(sinf(sweep),0.35f,cosf(sweep)));
    #pragma omp parallel for schedule(dynamic,4)
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      float acc=0;
      for(int s=0;s<4;s++){
        float jx=(s&1)?0.25f:-0.25f, jy=(s&2)?0.25f:-0.25f;
        float u=((x+0.5f+jx)*2.f-W)/H, v=-((y+0.5f+jy)*2.f-H)/H;
        v3 rd=nrm(add(add(mul(rt,u),mul(up,v)),mul(fw,f)));
        float t=0; int hit=0; v3 p;
        for(int i=0;i<160;i++){ p=add(ro,mul(rd,t)); float d=map(p,0); if(d<0.0008f*t){hit=1;break;} t+=d*0.9f; if(t>60)break; }
        float c=0;
        if(hit){ int m; map(p,&m); v3 N=normal(p); v3 Vv=mul(rd,-1);
          float alb=m==0?0.94f:(m==1?0.55f:(m==2?0.55f:0.14f));
          float spx=m==1?20.f:(m==2?160.f:70.f); float spi=m==1?0.25f:(m==3?0.08f:(m==2?1.6f:1.0f));
          float dif=0.01f+0.09f*fmaxf(dot(N,Lk),0.f);
          float fr=powf(1.f-fmaxf(dot(N,Vv),0.f),3.f);
          float rim=3.2f*powf(fmaxf(dot(N,Lr1),0.f),1.2f)*(0.05f+2.2f*fr)+2.6f*powf(fmaxf(dot(N,Lr2),0.f),1.2f)*(0.05f+2.2f*fr)+1.2f*powf(fr,2.5f);
          v3 hv=nrm(add(Ls,Vv)); float sp=powf(fmaxf(dot(N,hv),0.f),spx)*2.2f*spi+powf(fmaxf(dot(N,hv),0.f),8.f)*0.35f*spi;
          v3 hk=nrm(add(Lk,Vv)); sp+=powf(fmaxf(dot(N,hk),0.f),spx)*0.15f*spi;
          // ambient occlusion
          float ao=1; for(int j=1;j<=4;j++){float hh=0.06f*j; ao-= (hh-map(add(p,mul(N,hh)),0))*0.9f/j;} ao=clampf(ao,0.25f,1.f);
          c=(alb*(dif+rim*0.55f)*ao+sp)*expo; }
        acc+=c;
      }
      acc*=0.25f; float o=acc/(1.f+acc*0.35f)*1.2f; o=powf(clampf(o,0,1),1/2.2f);
      img[y*W+x]=(unsigned char)(o*255.f+0.5f);
    }
    char fn[600]; snprintf(fn,sizeof fn,"%s/f%05d.pgm",outdir,fi++); FILE*o=fopen(fn,"wb"); fprintf(o,"P5\n%d %d\n255\n",W,H); fwrite(img,1,W*H,o); fclose(o);
  }
  return 0;
}
