// Ray-marched volumetric fire, smoke and magic flipbooks for the particle system.
// gcc -O3 -march=native -ffast-math -fopenmp volumetric.c -o volumetric -lm ; ./volumetric OUT_DIR
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static inline unsigned h3(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline float g(int x,int y,int z){return (h3(x,y,z)&0xffff)/32767.5f-1.f;}
static float noise(float x,float y,float z){int X=floorf(x),Y=floorf(y),Z=floorf(z);float a=x-X,b=y-Y,c=z-Z;float u=a*a*a*(a*(a*6-15)+10),v=b*b*b*(b*(b*6-15)+10),w=c*c*c*(c*(c*6-15)+10);
 #define L(p,q,t) ((p)+((q)-(p))*(t))
 return L(L(L(g(X,Y,Z),g(X+1,Y,Z),u),L(g(X,Y+1,Z),g(X+1,Y+1,Z),u),v),L(L(g(X,Y,Z+1),g(X+1,Y,Z+1),u),L(g(X,Y+1,Z+1),g(X+1,Y+1,Z+1),u),v),w);}
static float fbm(float x,float y,float z,int o){float s=0,a=.5f;for(int i=0;i<o;i++){s+=a*noise(x,y,z);x=x*2.03f+11.3f;y=y*2.03f+5.1f;z=z*2.03f+7.7f;a*=.52f;}return s;}
static inline float cl(float x){return x<0?0:x>1?1:x;} static inline float ss(float a,float b,float x){x=cl((x-a)/(b-a));return x*x*(3-2*x);}
typedef struct{float t,seed,R;int fire;}S;
// billow noise gives the cauliflower lobes of real combustion
static float dens(S*s,float x,float y,float z,int o,float*core){float r=sqrtf(x*x+y*y+z*z);if(r>s->R*1.32f)return 0;float ex=1.f+s->t*.55f,k=2.1f/ex;float px=x*k+s->seed,py=y*k-s->t*1.3f,pz=z*k+s->seed*.37f;
 float b=0,a=.5f;float qx=.70f*px+.55f*py-.45f*pz,qy=-.62f*px+.78f*py,qz=.35f*px+.28f*py+.89f*pz;for(int i=0;i<o;i++){b+=a*(3.1f*fabsf(noise(qx,qy,qz))-.55f);float tx=(.36f*qx+.48f*qy-.80f*qz)*2.07f+3.1f,ty=(-.80f*qx+.60f*qy)*2.07f+9.2f;qz=(.48f*qx+.64f*qy+.60f*qz)*2.07f+1.7f;qx=tx;qy=ty;a*=.50f;}
 float edge=s->R*(.74f+.40f*b),d=ss(0,.16f,edge-r);*core=cl((edge-r)/s->R);
 if(s->t>.35f){float e=(s->t-.35f)/.65f;float n=fbm(px*1.7f+4,py*1.7f,pz*1.7f,o)*.9f+.5f;d*=ss(e*1.15f-.18f,e*1.15f+.10f,n*(.55f+.75f**core)+.10f);}return d;}
int main(int c,char**v){const int N=192,F=16,ST=110;for(int kind=0;kind<3;kind++)for(int var=0;var<2;var++)for(int f=0;f<F;f++){
 S s={(f+.5f)/F,3.7f+var*17.3f+kind*41.f,0,kind!=1};s.R=.36f+.58f*(1-powf(1-s.t,3.2f));unsigned char*im=malloc(N*N*4);
 #pragma omp parallel for schedule(dynamic,4)
 for(int j=0;j<N;j++)for(int i=0;i<N;i++){float x=((i+.5f)/N*2-1)*1.06f,y=-((j+.5f)/N*2-1)*1.06f;float A=0,C[3]={0,0,0};float dz=2.f/ST;
  for(int k=0;k<ST&&A<.985f;k++){float z=1-(k+.5f+.25f*g(i,j,k))*dz,core=0;S q=s;float d=dens(&q,x,y,z,5,&core);if(d<.004f)continue;
   float sh=0,dm;for(int l=1;l<=4;l++){float w=l*.10f;sh+=dens(&q,x-.52f*w,y+.66f*w,z+.54f*w,3,&dm);}float light=expf(-sh*.62f);
   float a=1-expf(-d*dz*(s.fire?17:13));float col[3];
   if(s.fire){float heat=cl((core*1.5f+.50f)*(1.16f-s.t*1.02f)-(1-light)*.16f*(1-s.t)+.22f*fbm(x*5+s.seed,y*5-s.t*4,z*5,3));float e=powf(heat,1.25f);
     // black-body ramp: soot, deep red, orange, yellow, white
     float r=ss(.05f,.42f,e)*1.25f,gg=ss(.14f,.80f,e)*1.08f,b=ss(.50f,1.0f,e)*.90f;if(kind==2){float q=.42f+.78f*light;r=(.28f+.66f*ss(.10f,.55f,e))*q+.34f*ss(.55f,.95f,e);gg=(.10f+.26f*ss(.30f,.62f,e))*q+.72f*ss(.52f,.95f,e);b=(.74f+.24f*ss(.0f,.3f,e))*q+.20f*ss(.6f,.95f,e);}float soot=(.16f+.42f*light)*(1-ss(.12f,.4f,e));
     if(kind==2)soot=0;col[0]=r+soot*.62f;col[1]=gg+soot*(kind==2?.30f:.48f);col[2]=b+soot*(kind==2?1.f:.60f);}
   else{float up=.62f+.38f*cl(.5f+.5f*y);col[0]=.55f+.62f*light*up;col[1]=.53f+.63f*light*up;col[2]=.60f+.58f*light*up;}
   for(int q2=0;q2<3;q2++)C[q2]+=(1-A)*a*col[q2];A+=(1-A)*a;}
  float r2=sqrtf(x*x+y*y);A*=1;float fade=1-ss(.97f,1.04f,r2);unsigned char*p=im+(j*N+i)*4;for(int q2=0;q2<3;q2++)p[q2]=255*cl(A>.003f?C[q2]/A:0);p[3]=255*cl(A*1.02f*fade);}
 char nm[300];snprintf(nm,300,"%s/%s%c%02d.rgba",v[1],kind==2?"Magic":kind?"Smoke":"Fire",'A'+var,f);FILE*o=fopen(nm,"wb");fwrite(im,4,N*N,o);fclose(o);free(im);}
 return 0;}
