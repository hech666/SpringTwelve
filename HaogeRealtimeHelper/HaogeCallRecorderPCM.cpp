// LGPL-2.0-or-later. Same portable engine is built by iOS helper and host tests.
#include "HaogeCallRecorderPCM.h"
#include <algorithm>
#include <stdio.h>
namespace HaogeCallRecorder {
namespace {
constexpr uint64_t MaxStartupDiscard=11025;
constexpr int StartupWindowBlocks=3;
constexpr double SampleTolerance=1.1;
}
bool Encoder::initialize(){
    lame=lame_init();
    if(!lame || lame_set_in_samplerate(lame,44100)<0 || lame_set_out_samplerate(lame,44100)<0 ||
       lame_set_num_channels(lame,2)<0 || lame_set_mode(lame,JOINT_STEREO)<0 ||
       lame_set_brate(lame,96)<0 || lame_set_quality(lame,3)<0 || lame_init_params(lame)<0){failure=30;return false;}
    return true;
}
bool Encoder::prepareStartup(bool ended){
    Ring *rings[2]={&a,&b};
    const Block *items[2][Slots]={{nullptr}};
    int64_t mapped[2][Slots]={{0}};
    uint64_t depth[2]={0,0},samples[2]={0,0};
    int stableAt[2]={-1,-1};

    for(unsigned s=0;s<2;s++){
        depth[s]=rings[s]->available();
        if(depth[s]>Slots)depth[s]=Slots;
        for(uint64_t i=0;i<depth[s];i++){
            items[s][i]=rings[s]->peekAt(i);
            if(!items[s][i]){depth[s]=i;break;}
            const Block *p=items[s][i];
            mapped[s][i]=llround(p->hostSeconds*Rate);
            samples[s]+=p->count;
            if(i){
                const Block *prev=items[s][i-1];
                double sampleDelta=fabs(p->sampleTime-(prev->sampleTime+prev->count));
                if(sampleDelta>SampleTolerance){
                    fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=startup-sample expected=%.3f actual=%.3f delta=%.3f\n",s,prev->sampleTime+prev->count,p->sampleTime,sampleDelta);
                    failure=31;return false;
                }
                int64_t hostStep=mapped[s][i]-mapped[s][i-1];
                int64_t residual=hostStep-(int64_t)prev->count;
                if(hostStep<=0 || llabs(residual)>(int64_t)MaxStartupDiscard){
                    fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=startup-host-step frames=%lld residual=%lld\n",s,(long long)hostStep,(long long)residual);
                    failure=31;return false;
                }
            }
        }
        // startup anchor. Every cadence residual must itself stay within 88 frames;
        // a constant large residual is not a stable window.
        for(uint64_t i=0;i+StartupWindowBlocks<=depth[s];i++){
            int64_t r1=(mapped[s][i+1]-mapped[s][i])-(int64_t)items[s][i]->count;
            int64_t r2=(mapped[s][i+2]-mapped[s][i+1])-(int64_t)items[s][i+1]->count;
            if(mapped[s][i+1]>mapped[s][i] && mapped[s][i+2]>mapped[s][i+1] &&
               llabs(r1)<=88 && llabs(r2)<=88){
                stableAt[s]=(int)i;break;
            }
        }
    }

    // Failure-only diagnostics: report timing/cadence aggregates, never PCM samples
    // or absolute host-clock values. Keep this out of all successful-path logs.
    auto logStartupScan=[&](const char *reason){
        for(unsigned s=0;s<2;s++){
            int64_t minResidual=0,maxResidual=0,bestWindow=0;
            bool haveResidual=false,haveWindow=false;
            uint64_t stableWindows=0;
            for(uint64_t i=1;i<depth[s];i++){
                int64_t residual=(mapped[s][i]-mapped[s][i-1])-(int64_t)items[s][i-1]->count;
                if(!haveResidual){minResidual=maxResidual=residual;haveResidual=true;}
                else{minResidual=std::min(minResidual,residual);maxResidual=std::max(maxResidual,residual);}
            }
            for(uint64_t i=0;i+StartupWindowBlocks<=depth[s];i++){
                int64_t r1=(mapped[s][i+1]-mapped[s][i])-(int64_t)items[s][i]->count;
                int64_t r2=(mapped[s][i+2]-mapped[s][i+1])-(int64_t)items[s][i+1]->count;
                int64_t score=std::max(llabs(r1),llabs(r2));
                if(!haveWindow || score<bestWindow){bestWindow=score;haveWindow=true;}
                if(score<=88)stableWindows++;
            }
            fprintf(stderr,"[HaogeCallRecorderPCM] startup scan reason=%s stream=%u blocks=%llu frames=%llu stableAt=%d stableWindows=%llu best3MaxAbsResidual=%lld cadenceResidual=%lld..%lld\n",
                reason,s,(unsigned long long)depth[s],(unsigned long long)samples[s],stableAt[s],
                (unsigned long long)stableWindows,(long long)(haveWindow?bestWindow:-1),
                (long long)(haveResidual?minResidual:0),(long long)(haveResidual?maxResidual:0));
        }
    };

    if(ended && depth[0]==0 && depth[1]==0){logStartupScan("empty-on-stop");return false;} // finish() retains the empty-recording error 37.
    if(ended && ((depth[0]==0)!=(depth[1]==0))){
        logStartupScan("missing-track-on-stop");
        unsigned s=depth[0]?0:1;Ring &r=*rings[s];const Block *p=nullptr;
        while((p=r.peek())){trailing+=p->count;r.pop();if(trailing>4410){failure=32;return false;}}
        return false;
    }
    if(stableAt[0]<0 || stableAt[1]<0){
        if(ended){logStartupScan("ended");failure=51;fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=insufficient-stable-window blocks=%llu/%llu\n",(unsigned long long)depth[0],(unsigned long long)depth[1]);return false;}
        // Allow enough lookahead to prove a window whose first frame is still
        // inside the per-lane 250ms discard budget; never wait unboundedly.
        for(unsigned s=0;s<2;s++)if(samples[s]>MaxStartupDiscard+2ull*BlockFrames){
            failure=34;logStartupScan("lookahead-exhausted");fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=discard-limit stream=%u frames=%llu\n",s,(unsigned long long)samples[s]);return false;
        }
        return false;
    }

    int64_t anchor[2]={mapped[0][stableAt[0]],mapped[1][stableAt[1]]};
    int64_t target=std::max(anchor[0],anchor[1]);
    uint64_t discard[2]={0,0};
    for(unsigned s=0;s<2;s++){
        uint64_t prefix=0;for(int i=0;i<stableAt[s];i++)prefix+=items[s][i]->count;
        int64_t offset=target-anchor[s];
        if(offset<0){failure=31;return false;}
        discard[s]=prefix+(uint64_t)offset;
        if(discard[s]>MaxStartupDiscard){
            failure=34;logStartupScan("discard-over-budget");fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=discard-limit stream=%u frames=%llu max=%llu\n",s,(unsigned long long)discard[s],(unsigned long long)MaxStartupDiscard);return false;
        }
        if(discard[s]>=samples[s]){
            if(ended){failure=51;fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=anchor-not-buffered stream=%u\n",s);return false;}
            return false;
        }
        // Bound candidate displacement from each lane's first host stamp too;
        // stable cadence must not legitimize a huge startup timestamp jump.
        int64_t hostOffset=(anchor[s]-mapped[s][0])-(int64_t)prefix;
        if(llabs(hostOffset)>(int64_t)MaxStartupDiscard){
            failure=31;fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=startup-host-offset frames=%lld\n",s,(long long)hostOffset);return false;
        }
    }

    for(unsigned s=0;s<2;s++){
        Ring &r=*rings[s];uint64_t left=discard[s];
        while(left){
            const Block *p=r.peek();if(!p){failure=51;return false;}
            if(left>=p->count){left-=p->count;r.pop();}
            else{initialCursor[s]=(unsigned)left;left=0;}
        }
        startupDiscard[s]=discard[s];leadingPerStream[s]=discard[s];leading+=discard[s];
    }
    startupReady=true;
    fprintf(stderr,"[HaogeCallRecorderPCM] startup stable-window=3 discarded down=%llu up=%llu frames\n",(unsigned long long)startupDiscard[0],(unsigned long long)startupDiscard[1]);
    return true;
}
bool Encoder::load(unsigned s){
    if(block[s])return true;
    Ring &ring=s?b:a;const Block *p=ring.peek();if(!p)return false;
    int64_t mapped=llround(p->hostSeconds*Rate);
    if(seen[s]){
        // SampleTime is local to THIS queue only. HostTime anchors both queues.
        // Reject gaps and drift; do not silently resample or synthesize missing audio.
        drift[s]=(double)(mapped-expected[s]);
        const double sampleDelta=fabs(p->sampleTime-nextSample[s]);
        const double driftDelta=fabs(drift[s]-previousDrift[s]);
        if(sampleDelta>SampleTolerance){fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=sample expected=%.3f actual=%.3f delta=%.3f\n",s,nextSample[s],p->sampleTime,sampleDelta);failure=31;return false;}
        if(driftDelta>88){fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=host-drift previous=%.3f current=%.3f delta=%.3f frames\n",s,previousDrift[s],drift[s],driftDelta);failure=31;return false;}
        previousDrift[s]=drift[s];
        start[s]=expected[s];
    }else{start[s]=mapped;seen[s]=true;cursor[s]=initialCursor[s];initialCursor[s]=0;}
    expected[s]=start[s]+p->count;nextSample[s]=p->sampleTime+p->count;
    block[s]=p;return true;
}
void Encoder::consume(unsigned s,unsigned n){
    cursor[s]+=n;if(cursor[s]==block[s]->count){(s?b:a).pop();block[s]=nullptr;cursor[s]=0;}
}
int Encoder::pump(bool ended){
    if(error())return -1;
    if(!startupReady){
        bool ready=prepareStartup(ended);
        if(error())return -1;
        if(!ready)return 0;
    }
    bool hasA=load(0),hasB=load(1);if(error())return -1;
    if(!hasA || !hasB){
        if(ended && (hasA || hasB)){
            unsigned s=hasA?0:1,n=block[s]->count-cursor[s];
            trailing+=n;if(trailing>4410){failure=32;return -1;}
            consume(s,n);return (int)n; // Progress only; these frames are NOT encoded.
        }
        return 0;
    }
    int64_t pa=start[0]+cursor[0],pb=start[1]+cursor[1];
    if(pa!=pb){
        if(aligned){failure=33;return -1;}
        unsigned s=pa<pb?0:1;
        unsigned n=(unsigned)std::min<int64_t>(llabs(pa-pb),block[s]->count-cursor[s]);
        if(leadingPerStream[s]+n>MaxStartupDiscard){failure=34;return -1;}
        leadingPerStream[s]+=n;leading+=n;
        consume(s,n);return (int)n;
    }
    if(fabs(drift[0]-drift[1])>88){failure=49;return -1;}
    aligned=true;
    unsigned n=std::min(block[0]->count-cursor[0],block[1]->count-cursor[1]);
    for(unsigned i=0;i<n;i++){
        float vals[2]={0,0};
        for(unsigned s=0;s<2;s++){
            for(unsigned c=0;c<block[s]->channels;c++)vals[s]+=block[s]->pcm[(cursor[s]+i)*block[s]->channels+c];
            vals[s]/=block[s]->channels;
            if(!std::isfinite(vals[s])){failure=35;return -1;}
            vals[s]=std::max(-1.f,std::min(1.f,vals[s]));
        }
        left[i]=vals[0];right[i]=vals[1];
    }
    int bytes=lame_encode_buffer_ieee_float(lame,left,right,(int)n,mp3,sizeof(mp3));
    if(bytes<0 || fwrite(mp3,1,(size_t)bytes,file)!=(size_t)bytes){failure=36;return -1;}
    total+=n;consume(0,n);consume(1,n);return (int)n;
}
bool Encoder::finish(){
    if(error() || !total || !seen[0] || !seen[1]){if(!error())failure=37;return false;}
    if(a.peek()||b.peek()||block[0]||block[1]){failure=38;return false;}
    int bytes=lame_encode_flush(lame,mp3,sizeof(mp3));
    if(bytes<0 || fwrite(mp3,1,(size_t)bytes,file)!=(size_t)bytes){failure=39;return false;}
    lame_mp3_tags_fid(lame,file);
    if(ferror(file)||fflush(file)){failure=40;return false;}
    return true;
}
}
