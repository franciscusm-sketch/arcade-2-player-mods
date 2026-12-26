// Mini emulador de 1942: nucleo Z80 (superzazu, MIT) + mapa y video copiados de capcom/1942.cpp
#include "z80/z80.h"
#include <string.h>
#include <stdlib.h>
typedef struct { uint16_t pc, addr; uint8_t val, rw, bank, pad; uint16_t tag; uint32_t frame; } Log;
typedef struct { z80 cpu; uint8_t mem[65536]; uint8_t in[8]; uint8_t sx[2], ctl, pal, bank; int line; long linecyc; uint32_t frame; } State;
static State S;
static uint8_t rom[0x20000]; // 0-7fff fija, 10000.. bancos
static uint8_t wf[65536], bp[65536];
static uint64_t prof[0x20000];
static Log *lg; static int nlog, maxlog=4000000;
static Log snd[200000]; static int nsnd;
static uint16_t curpc; static int tagaddr=-1; static int romw; static uint16_t romwpc;
static uint8_t romrd[0x20000]; // 1=ejecutado 2=leido
static uint8_t irqprom[256];
static uint32_t trace[4096]; static int tp; static int CPL=192; void emu_cpl(int v){CPL=v;}
static inline uint32_t phys(uint16_t a){ return a<0x8000?a:0x10000+(S.bank&3)*0x4000+(a-0x8000); }
static int fetching;
uint8_t fetch_op(uint16_t a){ if(a<0xc000){uint32_t p=phys(a);romrd[p]|=1;return rom[p];} return S.mem[a]; }
static void addlog(uint16_t a,uint8_t v,uint8_t rw){ if(nlog<maxlog){Log*l=&lg[nlog++]; l->pc=curpc;l->addr=a;l->val=v;l->rw=rw;l->bank=S.bank;l->frame=S.frame;l->tag=tagaddr>=0?(S.mem[tagaddr]|S.mem[(tagaddr+1)&0xffff]<<8):S.cpu.ix;} }
static uint8_t rb_(void*u,uint16_t a){
  uint8_t v;
  if(a<0xc000){ uint32_t p=phys(a); v=rom[p]; if(curpc>=0x7112&&curpc<=0x7132);else if(a<curpc||a>curpc+3) romrd[p]|=2; else romrd[p]|=1; }
  else if(a<0xc005) v=S.in[a-0xc000];
  else if(a<0xd000) v=0xff;
  else if(a<0xdc00||a>=0xe000&&a<0xf000) v=S.mem[a]; else v=0xff;
  if(wf[a]&1) addlog(a,v,0);
  return v; }
static void wb_(void*u,uint16_t a,uint8_t v){
  if(wf[a]&2) addlog(a,v,1);
  if(a<0xc000||a>=0xf000){ romw++; romwpc=curpc; return; }
  switch(a){
    case 0xc800: if(nsnd<200000){snd[nsnd].pc=curpc;snd[nsnd].val=v;snd[nsnd].frame=S.frame;nsnd++;} break;
    case 0xc802: case 0xc803: S.sx[a&1]=v; break;
    case 0xc804: S.ctl=v; break; case 0xc805: S.pal=v&3; break; case 0xc806: S.bank=v&3; break; }
  S.mem[a]=v; }
static uint8_t pi(z80*z,uint8_t p){return 0xff;} static void po(z80*z,uint8_t p,uint8_t v){}
static void hook(void){ S.cpu.read_byte=rb_; S.cpu.write_byte=wb_; S.cpu.port_in=pi; S.cpu.port_out=po; }
void emu_init(uint8_t*r,uint8_t*p){ memcpy(rom,r,0x20000);
  memcpy(irqprom,p,256); if(!lg) lg=malloc(sizeof(Log)*maxlog);
  memset(&S,0,sizeof S); z80_init(&S.cpu); S.cpu.sp=0; hook(); memset(S.in,0xff,8); S.in[3]=0xf7; nlog=nsnd=romw=0; memset(prof,0,sizeof prof); }
long emu_run(int nframes, long maxcyc){
  uint32_t target=S.frame+nframes; long start=S.cpu.cyc; int first=1;
  while(1){
    curpc=S.cpu.pc;
    if(bp[curpc]&&!first) return curpc; first=0;
    trace[tp++&4095]=curpc|S.bank<<16;
    unsigned long c0=S.cpu.cyc; z80_step(&S.cpu); long d=S.cpu.cyc-c0; if(curpc<0xc000)prof[phys(curpc)]+=d; S.linecyc+=d;
    while(S.linecyc>=CPL){ S.linecyc-=CPL; S.line++; if(S.line==262) S.line=0;
      uint8_t q=irqprom[S.line&0xff]; if(q&8) z80_gen_int(&S.cpu,0xc7|((q<<3)&0x18));
      if(S.line==240){ S.frame++; if(S.frame>=target) return -1; } }
    if(maxcyc && (long)S.cpu.cyc-start>maxcyc) return -2;
  } }
int emu_size(void){return sizeof(State);}
void emu_save(void*p){memcpy(p,&S,sizeof S);} void emu_load(void*p){memcpy(&S,p,sizeof S);hook();}
uint8_t*emu_mem(void){return S.mem;} uint8_t*emu_in(void){return S.in;} uint8_t*emu_wf(void){return wf;} uint8_t*emu_bp(void){return bp;}
uint64_t*emu_prof(void){return prof;} Log*emu_log(void){return lg;} int emu_nlog(void){return nlog;} void emu_clearlog(void){nlog=0;}
Log*emu_snd(void){return snd;} int emu_nsnd(void){return nsnd;} void emu_clearsnd(void){nsnd=0;}
uint8_t*emu_rom(void){return rom;} uint8_t*emu_romrd(void){return romrd;} int emu_romw(void){return romw;} int emu_romwpc(void){return romwpc;}
void emu_tag(int a){tagaddr=a;} uint32_t emu_frame(void){return S.frame;} int emu_line(void){return S.line;} int emu_bank(void){return S.bank;} int emu_ctl(void){return S.ctl;} long emu_cyc(void){return S.cpu.cyc;}
uint8_t*emu_scr(void){return S.sx;}
void emu_regs(uint16_t*o){z80*z=&S.cpu;o[0]=z->pc;o[1]=z->sp;o[2]=z->a;o[3]=z->b<<8|z->c;o[4]=z->d<<8|z->e;o[5]=z->h<<8|z->l;o[6]=z->ix;o[7]=z->iy;o[8]=z->iff1;o[9]=z->zf|z->cf<<1;}
void emu_setreg(int i,int v){z80*z=&S.cpu;switch(i){case 0:z->pc=v;break;case 1:z->sp=v;break;case 2:z->a=v;break;case 3:z->b=v>>8;z->c=v;break;case 4:z->d=v>>8;z->e=v;break;case 5:z->h=v>>8;z->l=v;break;case 6:z->ix=v;break;case 7:z->iy=v;break;case 8:z->iff1=z->iff2=v;break;}}
int emu_trace(uint32_t*o){int n=tp<4096?tp:4096;for(int i=0;i<n;i++)o[i]=trace[(tp-n+i)&4095];return n;}
static uint8_t gc[0x2000],gt[0xc000],gs[0x10000];
void emu_gfx(uint8_t*c,uint8_t*t,uint8_t*s){memcpy(gc,c,0x2000);memcpy(gt,t,0xc000);memcpy(gs,s,0x10000);}
#define B(p,bit) (((p)[(bit)>>3]>>(7-((bit)&7)))&1)
int emu_sprpix(int code,int x,int y){ static int xo[16]={0,1,2,3,8,9,10,11,256,257,258,259,264,265,266,267}; int o=code*512+y*16+xo[x]; int h=0x8000*8;
  return B(gs,h+4+o)<<3|B(gs,h+o)<<2|B(gs,4+o)<<1|B(gs,o); }
// salida: indice de pluma (0-255 chars, 256+ tiles con banco, 1280+ sprites)
void emu_draw(uint16_t*o,int layers){
  int sx=S.sx[0]|S.sx[1]<<8; memset(o,0,65536*2);
  if(layers&1) for(int y=0;y<256;y++)for(int x=0;x<256;x++){ int X=(x+sx)&511,Y=y&255; int i=(X>>4)*32+(Y>>4); int at=S.mem[0xd810+i],co=S.mem[0xd800+i]+((at&0x80)<<1);
    int px=X&15,py=Y&15; if(at&0x20)px=15-px; if(at&0x40)py=15-py; int b=co*256+py*8+(px>7?128+px-8:px); int p=B(gt,b)<<2|B(gt,0x4000*8+b)<<1|B(gt,0x8000*8+b); o[y*256+x]=256+S.pal*256+(at&31)*8+p; }
  if(layers&2) for(int y=16;y<240;y++){ uint8_t v=y-1; for(int k=23;k>=0;k--){ int idx=k<16?k:(v&128?k+8:k); uint8_t*s=S.mem+0xcc00+idx*4;
      int code=(s[0]&0x7f)|(s[1]>>5&1)<<7|(s[0]>>7)<<8, col=s[1]&15, X=s[3]-((s[1]&16)<<4), sy=s[2]; int vl=s[1]>>6,row=vl==3?16:1<<vl; code&=~(row-1);
      uint8_t valpha=sy,lv=(uint8_t)((uint8_t)~v+0xff)+valpha,vb=~lv; int vleq=vb<=(~valpha&0xff); int m=vl==0?0xf0:vl==1?0xe0:vl==2?0xc0:0; if(!(vleq&&(lv&m)==m)) continue;
      int d=y-sy; if(d<0||d>=16*row) continue;
      for(int x=0;x<16;x++){int dx=X+x; if(dx<0||dx>255)continue; int p=emu_sprpix(code+d/16,x,d&15); if(p!=15)o[y*256+dx]=1280+col*16+p;} } }
  if(layers&4) for(int i=0;i<1024;i++){ int at=S.mem[0xd400+i],co=S.mem[0xd000+i]+((at&0x80)<<1); for(int y=0;y<8;y++)for(int x=0;x<8;x++){ int b=co*128+y*16+(x>3?x+4:x); int p=B(gc,b+4)<<1|B(gc,b); if(p)o[((i>>5)*8+y)*256+(i&31)*8+x]=(at&63)*4+p;}}
}
