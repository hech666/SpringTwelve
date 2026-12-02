// Host-only deterministic fixtures; never captures device audio.
#include "HaogeCallRecorderPCM.h"
#include <cassert>
#include <cmath>
#include <cstdio>
#include <string>
using namespace HaogeCallRecorder;

static bool push(Ring &r,unsigned n,double host,double sample,float value=.2f){
    float pcm[BlockFrames];for(unsigned i=0;i<n;i++)pcm[i]=value;
    return r.push(pcm,n,1,host,sample);
}
static void drain(Encoder &e,bool ended=false){int r=0;while((r=e.pump(ended))>0){} }
static FILE *output(const std::string &root,const char *name){FILE *f=fopen((root+"/"+name+".mp3").c_str(),"w+b");assert(f);return f;}
static void expectFailure(const std::string &root,const char *name,Encoder &e,int code,uint64_t frames,uint64_t leading,uint64_t trailing,FILE *f){
    bool ok=e.finish();
    assert(!ok);assert(e.error()==code);assert(e.frames()==frames);
    assert(e.leadingTrim()==leading);assert(e.trailingTrim()==trailing);
    printf("%s: PASS expected failure error=%d frames=%llu leading=%llu trailing=%llu\n",name,code,(unsigned long long)e.frames(),(unsigned long long)e.leadingTrim(),(unsigned long long)e.trailingTrim());
    assert(f);assert(fclose(f)==0);assert(remove((root+"/"+name+".mp3").c_str())==0);
}
int main(int argc,char **argv){
    setvbuf(stdout,nullptr,_IONBF,0);
    assert(argc==2);const std::string root=argv[1];const double base=100.;
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"normal");Encoder e(a,b,f);assert(e.initialize());
        uint64_t input=0;
        for(unsigned j=0;j<90;j++){
            const unsigned n=1024;const double h=base+(double)input/Rate;
            assert(push(a,n,h,(double)input,.3f));assert(push(b,n,h,50000.+(double)input,.2f));input+=n;drain(e);
        }
        drain(e,true);assert(e.finish());assert(e.error()==0);assert(e.frames()==input);
        assert(e.leadingTrim()==0&&e.trailingTrim()==0);assert(e.startupDiscardFrames(0)==0&&e.startupDiscardFrames(1)==0);
        printf("normal: PASS frames=%llu trims=0/0\n",(unsigned long long)e.frames());fclose(f);
    }
    {
        // Earliest window must not accept two constant +264-frame cadences;
        // the first truly stable window starts at mic block 2 (host frame 1593).
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"startup-minus264-1593");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<90;j++){
            int64_t af=(int64_t)j*1024,bf=(int64_t)j*1024;
            if(j==0)bf=-191;else if(j==1)bf=833;else bf=(int64_t)j*1024-455;
            assert(push(a,1024,base+(double)af/Rate,(double)j*1024,.3f));
            assert(push(b,1024,base+(double)bf/Rate,70000.+(double)j*1024,.2f));drain(e);
        }
        drain(e,true);assert(e.finish());assert(e.error()==0);
        assert(e.startupDiscardFrames(0)==1593);assert(e.startupDiscardFrames(1)==2048);
        assert(e.leadingTrim()==3641);assert(e.frames()==90112);assert(e.trailingTrim()==455);
        printf("startup-minus264-1593: PASS frames=90112 leading=1593 trailing=455 discard=1593/2048\n");fclose(f);
    }
    {
        // A constant +264 cadence residual is not a stable startup window.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"constant-residual-false-stability");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<12;j++){
            double bh=(double)j*1024.+(j==1?264.:j>=2?528.:0.);
            assert(push(a,1024,base+(double)j*1024/Rate,(double)j*1024));
            assert(push(b,1024,base+bh/Rate,70000.+(double)j*1024));drain(e);
        }
        drain(e,true);assert(e.finish());assert(e.error()==0);assert(e.frames()==9712);
        assert(e.startupDiscardFrames(0)==2576&&e.startupDiscardFrames(1)==2048);
        assert(e.leadingTrim()==4624&&e.trailingTrim()==528);
        printf("constant-residual-false-stability: PASS frames=9712 discard=2576/2048\n");fclose(f);
    }
    {
        // Each lane may use its own 250 ms startup budget; their sum is reporting only.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"per-lane-discard");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<16;j++){
            double jitter=j<6&&(j&1)?200.:0.;
            double ah=(double)j*1024+jitter+(j>=7?10.:0.), bh=(double)j*1024+jitter+1500.;
            assert(push(a,1024,base+ah/Rate,(double)j*1024));
            assert(push(b,1024,base+bh/Rate,50000.+(double)j*1024));drain(e);
        }
        drain(e,true);assert(e.finish());assert(e.error()==0);assert(e.frames()==8740);
        assert(e.startupDiscardFrames(0)==7644&&e.startupDiscardFrames(1)==6144);
        assert(e.leadingTrim()==13798&&e.trailingTrim()==1490);
        printf("per-lane-discard: PASS frames=8740 startup=7644/6144 leading=13798 trailing=1490\n");fclose(f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"late-minus264");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<8;j++){
            int64_t h=(int64_t)j*1024,up=h-(j>=3?264:0);
            assert(push(a,1024,base+(double)h/Rate,(double)j*1024));assert(push(b,1024,base+(double)up/Rate,9000.+(double)j*1024));
            drain(e);if(e.error())break;
        }
        assert(e.error()==31);expectFailure(root,"late-minus264",e,31,3072,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"startup-sample-gap");Encoder e(a,b,f);assert(e.initialize());
        assert(push(a,1024,base,0));assert(push(b,1024,base,1000));drain(e);
        assert(push(a,1024,base+1024/Rate,1024));assert(push(b,1024,base+1024/Rate,2029));drain(e);
        assert(e.error()==31);expectFailure(root,"startup-sample-gap",e,31,0,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"continuous-host-drift");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<8;j++){
            int64_t h=(int64_t)j*1024,up=(int64_t)j*(1024-120);
            assert(push(a,1024,base+(double)h/Rate,(double)j*1024));assert(push(b,1024,base+(double)up/Rate,3000.+(double)j*1024));
            drain(e);if(e.error())break;
        }
        drain(e,true);assert(e.error()==51);expectFailure(root,"continuous-host-drift",e,51,0,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"insufficient-stable-window");Encoder e(a,b,f);assert(e.initialize());
        int64_t h=0;
        for(unsigned j=0;j<8;j++){
            if(j)h+=1024+((j&1)?200:-200);
            assert(push(a,1024,base+(double)h/Rate,(double)j*1024));assert(push(b,1024,base+(double)h/Rate,4000.+(double)j*1024));drain(e);
        }
        drain(e,true);assert(e.error()==51);expectFailure(root,"insufficient-stable-window",e,51,0,0,0,f);
    }
    {
        // Mirrors the device's no-stable-window path: bounded lookahead expires
        // while both streams keep individually valid sample cadence.
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"startup-lookahead-exhausted");Encoder e(a,b,f);assert(e.initialize());
        int64_t h=0;
        for(unsigned j=0;j<24;j++){
            if(j)h+=1024+((j&1)?200:-200);
            assert(push(a,1024,base+(double)h/Rate,(double)j*1024));
            assert(push(b,1024,base+(double)h/Rate,50000.+(double)j*1024));drain(e);
            if(e.error())break;
        }
        assert(e.error()==34);expectFailure(root,"startup-lookahead-exhausted",e,34,0,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"maximum-startup-discard");Encoder e(a,b,f);assert(e.initialize());
        int64_t h=0;
        for(unsigned j=0;j<15;j++){
            if(j){int64_t residual=j<=12?((j&1)?200:-200):0;h+=1024+residual;}
            assert(push(a,1024,base+(double)((int64_t)j*1024)/Rate,(double)j*1024));
            assert(push(b,1024,base+(double)h/Rate,8000.+(double)j*1024));drain(e);
            if(e.error())break;
        }
        assert(e.error()==34);expectFailure(root,"maximum-startup-discard",e,34,0,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"startup-host-jump");Encoder e(a,b,f);assert(e.initialize());
        assert(push(a,1024,base,0));assert(push(b,1024,base,100));drain(e);
        assert(push(a,1024,base+1024/Rate,1024));assert(push(b,1024,base+(1024+12000)/Rate,1124));drain(e);
        assert(e.error()==31);expectFailure(root,"startup-host-jump",e,31,0,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"variable-blocks-origins");Encoder e(a,b,f);assert(e.initialize());
        const unsigned sizes[]={512,1024,768,1536};uint64_t pos=0;
        for(unsigned j=0;j<32;j++){
            unsigned n=sizes[j%4];double h=base+(double)pos/Rate;
            assert(push(a,n,h,123456.+(double)pos,.3f));assert(push(b,n,h,-76543.+(double)pos,.2f));pos+=n;drain(e);
        }
        drain(e,true);assert(e.finish());assert(e.error()==0);assert(e.frames()==pos);
        assert(e.leadingTrim()==0&&e.trailingTrim()==0);assert(e.startupDiscardFrames(0)==0&&e.startupDiscardFrames(1)==0);
        printf("variable-blocks-origins: PASS frames=%llu trims=0/0\n",(unsigned long long)e.frames());fclose(f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"missing-track");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<5;j++)assert(push(a,1024,base+(double)j*1024/Rate,(double)j*1024));
        drain(e,true);assert(e.error()==32);expectFailure(root,"missing-track",e,32,0,0,5120,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"empty-stop");Encoder e(a,b,f);assert(e.initialize());
        drain(e,true);assert(e.error()==0);expectFailure(root,"empty-stop",e,37,0,0,0,f);
    }
    {
        Ring a,b;assert(a.allocate()&&b.allocate());FILE *f=output(root,"abnormal-pcm");Encoder e(a,b,f);assert(e.initialize());
        for(unsigned j=0;j<3;j++){
            assert(push(a,1024,base+(double)j*1024/Rate,(double)j*1024));assert(push(b,1024,base+(double)j*1024/Rate,3000.+(double)j*1024));drain(e);
        }
        assert(e.frames()==3072);float bad[1024];for(float &v:bad)v=NAN;
        assert(a.push(bad,1024,1,base+3072/Rate,3072));assert(push(b,1024,base+3072/Rate,6072));drain(e);
        assert(e.error()==35);expectFailure(root,"abnormal-pcm",e,35,3072,0,0,f);
    }
    {
        Ring overflow;assert(overflow.allocate());float one=0;
        for(unsigned i=0;i<Slots;i++)assert(overflow.push(&one,1,1,(double)i/Rate,i));
        assert(!overflow.push(&one,1,1,2.,Slots));assert(overflow.error.load()==24);
        printf("ring-overflow: PASS exact error=24\n");
    }
    printf("PASS audio startup synchronization regressions\n");
    return 0;
}
