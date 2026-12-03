// Host-only deterministic fixtures; never captures device audio.
// The test binary may use audio-diag61/stub on Alpine: that stub deliberately
// replaces LAME output, so these assertions cover the synchronization/mixer
// logic, not MP3 bitstream validity.
#ifndef HAOGE_CALLRECORDER_PCM_TEST_OBSERVER
#error "Compile every host-test translation unit with HAOGE_CALLRECORDER_PCM_TEST_OBSERVER"
#endif
#include "HaogeCallRecorderPCM.h"
#include <algorithm>
#include <cassert>
#include <cmath>
#include <cstdio>
#include <string>
#include <vector>
using namespace HaogeCallRecorder;

static void fill(float *pcm,unsigned n,unsigned ch,float value){
    for(unsigned i=0;i<n*ch;i++)pcm[i]=value;
}
static bool pushBlock(Ring &r,unsigned n,double host,double sample,float value=.2f,unsigned ch=1){
    float pcm[BlockFrames*2];fill(pcm,n,ch,value);return r.push(pcm,n,ch,host,sample);
}
static float identity(uint64_t logical){return (float)((logical*19)%10007)/10007.f-.5f;}
static bool pushTagged(Ring &r,unsigned n,double host,double sample,uint64_t logical,float tag){
    float pcm[BlockFrames];
    for(unsigned i=0;i<n;i++)pcm[i]=identity(logical+i)+tag;
    return r.push(pcm,n,1,host,sample);
}
static void drain(Encoder &e,bool ended=false){int r=0;while((r=e.pump(ended))>0){}assert(r<=0);}
static FILE *output(const std::string &root,const char *name){FILE *f=fopen((root+"/"+name+".mp3").c_str(),"w+b");assert(f);return f;}
static void closeOutput(const std::string &,const char *,FILE *f){assert(fclose(f)==0);}
static void expectFailure(const std::string &root,const char *name,Encoder &e,int code,FILE *f){
    bool ok=e.finish();assert(!ok);assert(e.error()==code);printf("%s: PASS expected failure error=%d frames=%llu\n",name,code,(unsigned long long)e.frames());closeOutput(root,name,f);assert(remove((root+"/"+name+".mp3").c_str())==0);
}

struct PairCapture { uint64_t frames=0; bool exact=true; float firstL=0,firstR=0,lastL=0,lastR=0; };
static void capturePair(const float *left,const float *right,unsigned n,void *opaque){
    PairCapture &c=*static_cast<PairCapture *>(opaque);
    for(unsigned i=0;i<n;i++){
        if(!c.frames){c.firstL=left[i];c.firstR=right[i];}
        c.lastL=left[i];c.lastR=right[i];
        // Both bounded lanes carry independently checked absolute identities.
        if(fabs(left[i]-identity(c.frames))>.000001f || fabs(right[i]-(identity(c.frames)+.1f))>.000001f)c.exact=false;
        c.frames++;
    }
}

static void adversarialRegressions(const std::string &root){
    const double base=100.;
    {
        Ring a,b;assert(a.allocate()&&b.allocate());PairCapture cap;FILE *f=output(root,"bounded-common-wave");Encoder e(a,b,f,capturePair,&cap);assert(e.initialize());
        const int jitter[]={0,0,0,0,100,200,300,400,300,200,100,0};
        for(unsigned j=0;j<24;j++){
            uint64_t pos=j*1024;double h=base+((double)pos+(j<12?jitter[j]:0))/Rate;
            assert(pushTagged(a,1024,h,pos,pos,0));assert(pushTagged(b,1024,h,70000+pos,pos,.1f));drain(e);assert(!e.error());
        }
        drain(e,true);assert(e.finish()&&cap.exact&&cap.frames==24576&&e.leadingTrim()==0);closeOutput(root,"bounded-common-wave",f);puts("bounded-common-wave: PASS no false drift rejection and exact PCM");
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());PairCapture cap;FILE *f=output(root,"tiny-startup-bias");Encoder e(a,b,f,capturePair,&cap);assert(e.initialize());uint64_t ap=0,bp=0;
        for(unsigned j=0;j<30;j++){
            assert(pushTagged(a,1024,base+ap/Rate,ap,ap,0));ap+=1024;unsigned n=j<4?1:1024;
            assert(pushTagged(b,n,base+((double)bp+(j<4?300:0))/Rate,70000+bp,bp,.1f));bp+=n;drain(e);assert(!e.error());
        }
        while(bp<ap){unsigned n=(unsigned)std::min<uint64_t>(1024,ap-bp);assert(pushTagged(b,n,base+bp/Rate,70000+bp,bp,.1f));bp+=n;drain(e);assert(!e.error());}
        drain(e,true);assert(e.finish()&&e.leadingTrim()==0&&cap.exact&&cap.frames==ap);closeOutput(root,"tiny-startup-bias",f);puts("tiny-startup-bias: PASS four 1-frame stamps cannot lock a wrong offset; every PCM sample checked");
    }
    {
        // Same physical clock excursion sampled at unequal block boundaries.
        // Host-only estimation is not a proof of zero physical alignment error.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"asymmetric-common-wave");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<30;j++){
            uint64_t ap=j*4096;double ja=(j%2)*600.;assert(pushBlock(a,4096,base+(ap+ja)/Rate,ap));
            for(unsigned k=0;k<16;k++){uint64_t bp=ap+k*256;double jb=600.*(double)(bp%8192)/4096.;if(j%2)jb=1200.-jb;assert(pushBlock(b,256,base+(bp+jb)/Rate,70000+bp));drain(e);assert(!e.error());}
        }
        drain(e,true);assert(e.finish()&&e.leadingTrim()<=512&&e.frames()+e.leadingTrim()==122880);closeOutput(root,"asymmetric-common-wave",f);puts("asymmetric-common-wave: PASS bounded jitter does not become stale cross-lane drift");
    }
    {
        // Reproduce the device's ~647-frame differential host offset while both
        // per-lane deviations remain under 512. Exact sampleTime pairing must
        // finish the short clip instead of failing error 49.
        Ring a,b;assert(a.allocate()&&b.allocate());PairCapture cap;FILE *f=output(root,"bounded-persistent-cross-offset");Encoder e(a,b,f,capturePair,&cap);assert(e.initialize());
        for(unsigned j=0;j<28;j++){
            double bias=j<12?0.:323.5;uint64_t pos=j*1024;
            assert(pushTagged(a,1024,base+(pos+bias)/Rate,pos,pos,0));
            assert(pushTagged(b,1024,base+(pos-bias)/Rate,70000+pos,pos,.1f));
            drain(e);assert(!e.error());
        }
        drain(e,true);assert(e.finish()&&cap.exact&&cap.frames==28672&&e.leadingTrim()==0);
        closeOutput(root,"bounded-persistent-cross-offset",f);puts("bounded-persistent-cross-offset: PASS 647-frame relative host bias preserves complete paired PCM");
    }
    for(unsigned mode=0;mode<2;mode++){
        const char *name=mode?"oscillating-net-drift":"persistent-host-plateau";Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,name);Encoder e(a,b,f);assert(e.initialize());double offset=0;
        for(unsigned j=0;j<80;j++){
            if(j>=12){if(mode)offset+=((j-12)%3==2?-1:120);else offset=1000;}
            assert(pushBlock(a,1024,base+j*1024/Rate,j*1024));assert(pushBlock(b,1024,base+(j*1024+offset)/Rate,70000+j*1024));drain(e);if(e.error())break;
        }
        assert(e.error()==31||e.error()==49);expectFailure(root,name,e,e.error(),f);
    }
}

int main(int argc,char **argv){
    setvbuf(stdout,nullptr,_IONBF,0);assert(argc==2);const std::string root=argv[1];
    const double base=100., R=Rate;
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"normal");Encoder e(a,b,f);assert(e.initialize());
        uint64_t pos=0;for(unsigned j=0;j<20;j++){assert(pushBlock(a,1024,base+pos/R,pos,.3f));assert(pushBlock(b,1024,base+pos/R,50000+pos,.2f));pos+=1024;}
        drain(e,true);assert(e.finish()&&e.error()==0&&e.frames()==pos);assert(!e.leadingTrim());printf("normal: PASS frames=%llu\n",(unsigned long long)e.frames());closeOutput(root,"normal",f);
    }
    {
        // Alternating +/-200-frame host timestamp jitter is deliberately over
        // the retired 88-frame cadence gate, but is not sustained drift.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"alternating-jitter-over-88");Encoder e(a,b,f);assert(e.initialize());
        uint64_t pos=0;for(unsigned j=0;j<24;j++){double jolt=(j&1)?200.:0.;assert(pushBlock(a,1024,base+(pos+jolt)/R,pos));assert(pushBlock(b,1024,base+(pos+jolt)/R,70000+pos));pos+=1024;}
        drain(e,true);assert(e.finish()&&e.error()==0&&e.frames()==pos);assert(e.leadingTrim()<1024);printf("alternating-jitter-over-88: PASS no seconds discarded\n");closeOutput(root,"alternating-jitter-over-88",f);
    }
    {
        // A constant +264 lane offset is an anchor difference, not jitter;
        // it is safely trimmed once and then remains stable.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"persistent-offset-264");Encoder e(a,b,f);assert(e.initialize());
        uint64_t pos=0;for(unsigned j=0;j<16;j++){assert(pushBlock(a,1024,base+pos/R,pos));assert(pushBlock(b,1024,base+(pos+264)/R,9000+pos));pos+=1024;}
        drain(e,true);assert(e.finish()&&e.error()==0&&e.startupDiscardFrames(0)==264);printf("persistent-offset-264: PASS anchor trim=264\n");closeOutput(root,"persistent-offset-264",f);
    }
    {
        // Monotonic +120 cadence residual is real drift, not a jitter label.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"continuous-drift");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<18;j++){double h=(j*1024.+j*120.)/R;assert(pushBlock(a,1024,base+h,(double)j*1024));assert(pushBlock(b,1024,base+h,30000.+(double)j*1024));}
        drain(e,true);assert(e.error()==31||e.error()==49);expectFailure(root,"continuous-drift",e,e.error(),f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"startup-sample-gap");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<6;j++){assert(pushBlock(a,1024,base+j*1024/R,j*1024));assert(pushBlock(b,1024,base+j*1024/R,10000+(j==2?7:0)+j*1024));}
        drain(e,false);assert(e.error()==31);expectFailure(root,"startup-sample-gap",e,31,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"post-startup-sample-gap");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<10;j++){assert(pushBlock(a,1024,base+j*1024/R,j*1024));assert(pushBlock(b,1024,base+j*1024/R,20000+j*1024));}drain(e,false);assert(!e.error()&&e.frames()==10240);
        assert(pushBlock(a,1024,base+10*1024/R,10*1024));assert(pushBlock(b,1024,base+10*1024/R,20000+10*1024+2));drain(e,false);assert(e.error()==31);expectFailure(root,"post-startup-sample-gap",e,31,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"startup-host-jump");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<6;j++){double h=j?((j*1024+(j==2?12000:0))/R):0.;assert(pushBlock(a,1024,base+h,j*1024));assert(pushBlock(b,1024,base+h,30000+j*1024));}
        drain(e,false);assert(e.error()==31);expectFailure(root,"startup-host-jump",e,31,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"excessive-initial-offset");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<8;j++){assert(pushBlock(a,1024,base+j*1024/R,j*1024));assert(pushBlock(b,1024,base+(j*1024+12000)/R,50000+j*1024));}
        drain(e,false);assert(e.error()==34);expectFailure(root,"excessive-initial-offset",e,34,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"variable-asymmetric-blocks");Encoder e(a,b,f);assert(e.initialize());
        const unsigned na[]={512,1536,768,2048,1024},nb[]={1024,512,2048,768,1536};unsigned ia=0,ib=0;double host=base;
        for(unsigned j=0;j<24;j++){unsigned n=na[j%5];assert(pushBlock(a,n,host,123456+ia));ia+=n;host+=n/R; n=nb[j%5];assert(pushBlock(b,n,base+(double)ib/R,-76543+ib));ib+=n;}
        drain(e,true);assert(e.finish()&&e.error()==0);assert(e.frames()>0);printf("variable-asymmetric-blocks: PASS frames=%llu\n",(unsigned long long)e.frames());closeOutput(root,"variable-asymmetric-blocks",f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());PairCapture cap;FILE *f=output(root,"pcm-pairing");Encoder e(a,b,f,capturePair,&cap);assert(e.initialize());
        uint64_t pos=0;for(unsigned j=0;j<12;j++){assert(pushTagged(a,1024,base+pos/R,pos,pos,0));assert(pushTagged(b,1024,base+pos/R,40000+pos,pos,.1f));pos+=1024;}
        drain(e,true);assert(e.finish()&&e.error()==0&&cap.frames==e.frames()&&cap.exact);printf("pcm-pairing: PASS captured=%llu exact lane identity\n",(unsigned long long)cap.frames);closeOutput(root,"pcm-pairing",f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"short-stop");Encoder e(a,b,f);assert(e.initialize());for(unsigned j=0;j<2;j++){assert(pushBlock(a,512,base+j*512/R,j*512));assert(pushBlock(b,512,base+j*512/R,9000+j*512));}drain(e,true);expectFailure(root,"short-stop",e,51,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"missing-track");Encoder e(a,b,f);assert(e.initialize());for(unsigned j=0;j<5;j++)assert(pushBlock(a,1024,base+j*1024/R,j*1024));drain(e,true);assert(e.error()==32);expectFailure(root,"missing-track",e,32,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"empty-stop");Encoder e(a,b,f);assert(e.initialize());drain(e,true);expectFailure(root,"empty-stop",e,37,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"abnormal-pcm");Encoder e(a,b,f);assert(e.initialize());for(unsigned j=0;j<10;j++){assert(pushBlock(a,1024,base+j*1024/R,j*1024));assert(pushBlock(b,1024,base+j*1024/R,5000+j*1024));}drain(e,false);assert(e.frames()==10240);float bad[1024];for(float &v:bad)v=NAN;assert(a.push(bad,1024,1,base+10*1024/R,10240));assert(pushBlock(b,1024,base+10*1024/R,15240));drain(e,false);assert(e.error()==35);expectFailure(root,"abnormal-pcm",e,35,f);
    }
    {
        Ring r;assert(r.allocate());float one=0;for(unsigned i=0;i<Slots;i++)assert(r.push(&one,1,1,1,(double)i));assert(!r.push(&one,1,1,2,Slots));assert(r.error.load()==24);assert(!r.push(nullptr,1,1,3,Slots+1));assert(r.error.load()==23);printf("ring-overflow-and-input-checks: PASS\n");
    }
    adversarialRegressions(root);
    printf("PASS audio startup synchronization regressions\n");printf("PASS sampleTime-driven startup synchronization and PCM pairing regressions\n");return 0;
}
