// The Color Bomb, modelled and lit in three dimensions: a midnight ball set with polished stones in gold mounts.
// gcc -O3 -march=native -ffast-math -fopenmp color_bomb.c -o color_bomb -lm && ./color_bomb 2048 out.rgba
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
typedef struct{float x,y,z;}V; static V v(float a,float b,float c){V r={a,b,c};return r;} static V add(V a,V b){return v(a.x+b.x,a.y+b.y,a.z+b.z);} static V mul(V a,float k){return v(a.x*k,a.y*k,a.z*k);}
static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static V nrm(V a){return mul(a,1/sqrtf(dot(a,a)+1e-12f));} static float cl(float a){return a<0?0:a>1?1:a;} static float mx(float a,float b){return a>b?a:b;}
#define N 34
static V C[N]; static int H[N]; static float R0=.80f, RS=.172f;
static float smin(float a,float b,float k){float h=cl(.5f+.5f*(b-a)/k);return b+(a-b)*h-k*h*(1-h);}
static float map(V p,int*id,int*st){float l=sqrtf(dot(p,p)); V d=mul(p,1/l); int b=0; float m=-2; for(int i=0;i<N;i++){float q=dot(d,C[i]); if(q>m){m=q;b=i;}} *st=b;
  float body=l-R0; V c=mul(C[b],R0-.016f); V q=add(p,mul(c,-1)); float h=dot(q,C[b]); V t=add(q,mul(C[b],-h)); float r=sqrtf(dot(t,t));
  float e=sqrtf(r*r/(RS*RS)+h*h/(.118f*.118f)); float stone=(e-1)*.085f;           // a low dome
  float ring=sqrtf((r-RS*1.03f)*(r-RS*1.03f)+(h-.018f)*(h-.018f))-.0235f;            // its gold mount
  float o=smin(body,ring,.012f); *id=ring<body?1:0; if(stone<o){o=stone;*id=2;} return o;}
static V sky(V d){ // a studio: big soft window upper left, warm bounce below, cool rim right
  float a=cl(1-(fabsf(d.x+.45f)+fabsf(d.y-.62f))*1.5f); a=a*a*(3-2*a); float w=powf(cl(dot(d,nrm(v(-.45f,.70f,.62f)))),18); float b=powf(cl(dot(d,nrm(v(.85f,-.30f,.25f)))),5); float g=.16f+.30f*cl(d.y*.5f+.5f); V o=v(g*.95f,g*.85f,g*1.25f); o=add(o,mul(v(1,.97f,.95f),a*1.3f+w*1.6f)); o=add(o,mul(v(1,.45f,.80f),b*.9f)); o=add(o,mul(v(1,.66f,.30f),powf(cl(-d.y),3)*.55f)); return o;}
int main(int c,char**a){int S=atoi(a[1]); float gold=2.399963f; for(int i=0;i<N;i++){float y=1-2*(i+.5f)/N,r=sqrtf(1-y*y),t=gold*i; V d=v(cosf(t)*r,y,sinf(t)*r); float A=.62f,B=.35f; V e=v(d.x*cosf(A)+d.z*sinf(A),d.y,-d.x*sinf(A)+d.z*cosf(A)); C[i]=nrm(v(e.x,e.y*cosf(B)-e.z*sinf(B),e.y*sinf(B)+e.z*cosf(B)));}
  V pal[7]={{1,.10f,.22f},{1,.42f,.04f},{1,.80f,.06f},{.10f,.86f,.24f},{.06f,.48f,1},{.66f,.16f,1},{1,.18f,.66f}};
  for(int i=0;i<N;i++){int used=0; for(int j=0;j<i;j++) if(dot(C[i],C[j])>.70f) used|=1<<H[j]; H[i]=(i*3)%7; for(int k=0;k<7&&(used>>H[i]&1);k++) H[i]=(H[i]+1)%7;}
  unsigned char*o=malloc((size_t)S*S*4);
  #pragma omp parallel for schedule(dynamic,8)
  for(int y=0;y<S;y++) for(int x=0;x<S;x++){ float P[4]={0,0,0,0}; int SS=3; for(int k=0;k<SS*SS;k++){ float u=((x+(k%SS+.5f)/SS)/S*2-1)*1.02f, w=(1-(y+(k/SS+.5f)/SS)/S*2)*1.02f; if(u*u+w*w>.98f*.98f*1.03f) continue;
      V p=v(u,w,1.2f); V dir=v(0,0,-1); int id,st; float h=1; int i; for(i=0;i<90;i++){h=map(p,&id,&st); if(h<.0006f)break; p.z-=h*.8f; if(p.z<-.2f)break;} if(h>.003f) continue;
      float E=.0012f; int q,s2; V n=nrm(v(map(v(p.x+E,p.y,p.z),&q,&s2)-map(v(p.x-E,p.y,p.z),&q,&s2),map(v(p.x,p.y+E,p.z),&q,&s2)-map(v(p.x,p.y-E,p.z),&q,&s2),map(v(p.x,p.y,p.z+E),&q,&s2)-map(v(p.x,p.y,p.z-E),&q,&s2)));
      V r=add(dir,mul(n,-2*dot(dir,n))), L=nrm(v(-.48f,.66f,.58f)); float fre=powf(1-cl(n.z),4), dif=cl(dot(n,L)), ao=cl(map(add(p,mul(n,.06f)),&q,&s2)/.06f); ao=.45f+.55f*ao; V e=sky(r), col;
      if(id==0){V b=v(.075f,.012f,.235f); col=add(mul(b,.55f+1.5f*dif),v(0,0,0)); float g=powf(cl(dot(r,L)),22); col=add(col,mul(v(.62f,.46f,1),g*.42f)); col=add(col,mul(e,.05f+.45f*fre)); col=mul(col,ao);} 
      else if(id==1){V b=v(1,.52f,.05f); float shade=.16f+.95f*dif; col=v(b.x*shade,b.y*shade,b.z*shade); col=add(col,v(e.x*.80f,e.y*.52f,e.z*.10f)); col=add(col,mul(v(1,.95f,.75f),powf(cl(dot(r,L)),40)*1.2f)); col=mul(col,ao);} 
      else {V b=pal[H[st]]; V cc=mul(C[st],R0); V t=add(p,mul(cc,-1)); V tl=add(t,mul(C[st],-dot(t,C[st]))); float fall=dot(tl,L)/RS; // light enters above and gathers below
        float glow=cl(.52f-.62f*fall); V deep=mul(b,.22f); col=add(deep,mul(b,.70f*dif+1.55f*glow*glow)); V pale=add(mul(b,.45f),v(.30f,.30f,.30f)); col=add(col,mul(pale,powf(cl(-fall*1.15f),3)*.55f)); col=add(col,mul(e,.05f+.50f*fre)); float g=powf(cl(dot(r,L)),70); col=add(col,mul(v(1,1,1),g*1.5f+powf(cl(dot(r,nrm(v(.55f,-.62f,.56f)))),40)*.35f)); }
      float rim=powf(1-cl(n.z),3)*cl(.6f+n.x*.8f-n.y*.2f); col=add(col,mul(v(.85f,.40f,1),rim*(id==0?.75f:.25f)));
      P[0]+=1-expf(-col.x*1.45f);P[1]+=1-expf(-col.y*1.45f);P[2]+=1-expf(-col.z*1.45f);P[3]+=1; }
    unsigned char*z=o+4*((size_t)y*S+x); if(P[3]>0){float g=(P[0]*.30f+P[1]*.59f+P[2]*.11f); for(int k=0;k<3;k++) P[k]=mx(0,g+(P[k]-g)*1.42f); for(int k=0;k<3;k++){float t=cl(P[k]/P[3]*1.08f); z[k]=(unsigned char)(255*powf(t,.86f)+.5f);} z[3]=(unsigned char)(255*P[3]/(SS*SS)+.5f);} else z[0]=z[1]=z[2]=z[3]=0; }
  FILE*f=fopen(a[2],"wb"); fwrite(o,4,(size_t)S*S,f); fclose(f); return 0;}
