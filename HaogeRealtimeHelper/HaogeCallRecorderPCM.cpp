// LGPL-2.0-or-later. Same portable engine is built by iOS helper and host tests.
#include "HaogeCallRecorderPCM.h"
#include <algorithm>
#include <stdio.h>
namespace HaogeCallRecorder {
namespace {
constexpr uint64_t MaxStartupDiscard=11025;
constexpr unsigned StartupMinSamples=4;
constexpr uint64_t StartupMinCoverage=8192;
constexpr double SampleTolerance=1.1;
// The 88-frame cadence check was too sensitive to queue timestamp jitter.  These
// bounds are supervision only: sampleTime still controls every logical advance.
constexpr double StartupMaxMAD=512.;
constexpr double StartupMaxOffsetSpread=2048.;
constexpr double HostJumpLimit=4096.;
constexpr double HostMaxDeviation=4096.;
constexpr double PersistentOffsetLimit=512.;
// Separate queues can keep a modest relative host-phase bias after anchoring.
// Keep per-lane drift supervision strict, but don't discard a short valid clip
// merely because the two estimates differ by roughly 15 ms.
constexpr double PersistentCrossOffsetLimit=1024.;
constexpr uint64_t PersistentOffsetDwell=4410;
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
    uint64_t depth[2]={0,0},samples[2]={0,0};

    auto weightedMedian=[](double *values,const uint32_t *weights,unsigned n)->double{
        struct Item{double value;uint32_t weight;};
        Item v[Slots];uint64_t total=0;
        for(unsigned i=0;i<n;i++){v[i]={values[i],weights[i]};total+=weights[i];}
        std::sort(v,v+n,[](const Item &x,const Item &y){return x.value<y.value;});
        uint64_t acc=0;
        for(unsigned i=0;i<n;i++){acc+=v[i].weight;if(acc*2>=total)return v[i].value;}
        return v[n-1].value;
    };
    auto logStartupScan=[&](const char *reason){
        for(unsigned s=0;s<2;s++){
            fprintf(stderr,"[HaogeCallRecorderPCM] startup scan reason=%s stream=%u blocks=%llu frames=%llu\n",
                reason,s,(unsigned long long)depth[s],(unsigned long long)samples[s]);
        }
    };

    for(unsigned s=0;s<2;s++){
        depth[s]=rings[s]->available();
        if(depth[s]>Slots)depth[s]=Slots;
        for(uint64_t i=0;i<depth[s];i++){
            items[s][i]=rings[s]->peekAt(i);
            if(!items[s][i]){depth[s]=i;break;}
            const Block *p=items[s][i];
            samples[s]+=p->count;
            if(i){
                const Block *prev=items[s][i-1];
                double sampleDelta=fabs(p->sampleTime-(prev->sampleTime+prev->count));
                if(sampleDelta>SampleTolerance){
                    fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=startup-sample expected=%.3f actual=%.3f delta=%.3f\n",s,prev->sampleTime+prev->count,p->sampleTime,sampleDelta);
                    failure=31;return false;
                }
                // A single very large host jump is never explained by ordinary
                // queue jitter.  Smaller cadence changes are intentionally kept
                // for robust estimation instead of being treated as gaps.
                double hostStep=(p->hostSeconds-prev->hostSeconds)*Rate;
                double hostResidual=hostStep-(double)prev->count;
                if(!std::isfinite(hostStep) || fabs(hostResidual)>HostJumpLimit){
                    fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=startup-host-jump frames=%.0f residual=%.0f\n",s,hostStep,hostResidual);
                    failure=31;return false;
                }
            }
        }
    }

    if(ended && depth[0]==0 && depth[1]==0){logStartupScan("empty-on-stop");return false;}
    if(ended && ((depth[0]==0)!=(depth[1]==0))){
        logStartupScan("missing-track-on-stop");
        unsigned s=depth[0]?0:1;Ring &r=*rings[s];const Block *p=nullptr;
        while((p=r.peek())){trailing+=p->count;r.pop();if(trailing>4410){failure=32;return false;}}
        return false;
    }

    double estimate[2]={0,0};
    bool usable[2]={true,true};
    unsigned anchorCount[2]={0,0};uint64_t anchorCoverage[2]={0,0};
    for(unsigned s=0;s<2;s++){
        if(depth[s]<StartupMinSamples || samples[s]<StartupMinCoverage){usable[s]=false;continue;}
        // Both lanes use the same minimum logical-media horizon, independent
        // of callback cadence or block size. A callback contributes in
        // proportion to its covered frames, not as one vote per callback.
        unsigned n=0;uint64_t covered=0;uint32_t weights[Slots];
        double offsets[Slots],deviations[Slots];
        while(n<depth[s] && covered<StartupMinCoverage){
            weights[n]=(uint32_t)std::min<uint64_t>(items[s][n]->count,StartupMinCoverage-covered);covered+=weights[n];
            offsets[n]=items[s][n]->hostSeconds*Rate-items[s][n]->sampleTime;n++;
        }
        anchorCount[s]=n;anchorCoverage[s]=covered;
        estimate[s]=weightedMedian(offsets,weights,n);
        for(unsigned i=0;i<n;i++)deviations[i]=fabs(offsets[i]-estimate[s]);
        double mad=weightedMedian(deviations,weights,n),spread=0;
        for(unsigned i=0;i<n;i++)spread=std::max(spread,deviations[i]);
        if(mad>StartupMaxMAD || spread>StartupMaxOffsetSpread){
            fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=untrustworthy-host-anchor stream=%u samples=%u coverage=%llu mad=%.0f spread=%.0f\n",s,n,(unsigned long long)covered,mad,spread);
            failure=31;return false;
        }
    }
    if(!usable[0] || !usable[1]){
        if(ended){logStartupScan("insufficient-anchor-coverage");failure=51;return false;}
        for(unsigned s=0;s<2;s++)if(samples[s]>MaxStartupDiscard+2ull*BlockFrames){
            failure=34;logStartupScan("lookahead-exhausted");
            fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=discard-limit stream=%u frames=%llu\n",s,(unsigned long long)samples[s]);return false;
        }
        // A full ring without enough media coverage cannot produce a trustworthy
        // anchor; do not spin or wait beyond the existing ring/watchdog bounds.
        for(unsigned s=0;s<2;s++)if(depth[s]>=Slots){failure=34;logStartupScan("anchor-ring-full");return false;}
        return false;
    }

    // Anchor each local sample-time origin to its own robust host estimate.
    // The target is a host-frame position, never a host cadence increment.
    int64_t first[2];
    for(unsigned s=0;s<2;s++)first[s]=llround(items[s][0]->sampleTime+estimate[s]);
    int64_t target=std::max(first[0],first[1]);
    uint64_t discard[2]={0,0};
    for(unsigned s=0;s<2;s++){
        int64_t displacement=target-first[s];
        if(displacement<0 || displacement>(int64_t)MaxStartupDiscard){
            failure=34;logStartupScan("discard-over-budget");
            fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=discard-limit stream=%u frames=%lld max=%llu\n",s,(long long)displacement,(unsigned long long)MaxStartupDiscard);
            return false;
        }
        discard[s]=displacement;
        if(discard[s]>=samples[s]){
            if(ended){failure=51;fprintf(stderr,"[HaogeCallRecorderPCM] startup failed kind=anchor-not-buffered stream=%u\n",s);return false;}
            return false;
        }
        anchorOffset[s]=estimate[s];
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
    fprintf(stderr,"[HaogeCallRecorderPCM] startup sync=sampleTime-v3 anchor-samples=%u/%u coverage=%llu/%llu discarded down=%llu up=%llu frames\n",anchorCount[0],anchorCount[1],(unsigned long long)anchorCoverage[0],(unsigned long long)anchorCoverage[1],(unsigned long long)startupDiscard[0],(unsigned long long)startupDiscard[1]);
    return true;
}
bool Encoder::load(unsigned s){
    if(block[s])return true;
    Ring &ring=s?b:a;const Block *p=ring.peek();if(!p)return false;
    const int64_t sampleMapped=llround(p->sampleTime+anchorOffset[s]);
    const double currentHostOffset=p->hostSeconds*Rate-p->sampleTime;
    if(!std::isfinite(currentHostOffset)){
        failure=31;return false;
    }
    if(seen[s]){
        const double sampleDelta=fabs(p->sampleTime-nextSample[s]);
        if(sampleDelta>SampleTolerance){
            fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=sample expected=%.3f actual=%.3f delta=%.3f\n",s,nextSample[s],p->sampleTime,sampleDelta);
            failure=31;return false;
        }
        // sampleTime is the logical clock.  A rounded projection is only a
        // continuity guard; it must never advance or trim the PCM cursor.
        if(llabs(sampleMapped-expected[s])>1){
            fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=sample-frame expected=%lld actual=%lld\n",s,(long long)expected[s],(long long)sampleMapped);
            failure=31;return false;
        }
        start[s]=expected[s];
    }else{
        start[s]=sampleMapped;seen[s]=true;cursor[s]=initialCursor[s];initialCursor[s]=0;
    }

    if(hostSeen[s]){
        double delta=currentHostOffset-previousHostOffset[s];
        if(fabs(delta)>HostJumpLimit || fabs(currentHostOffset-anchorOffset[s])>HostMaxDeviation){
            fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=host-drift delta=%.0f offset=%.0f\n",s,delta,currentHostOffset-anchorOffset[s]);
            failure=31;return false;
        }
        // A bounded timestamp excursion is tolerated.  Only an offset that
        // remains outside the envelope for media time (not callback count) is
        // rejected, so 256-frame and 4096-frame queues have the same policy.
        const double offset=currentHostOffset-anchorOffset[s];
        const double previous=previousHostOffset[s]-anchorOffset[s];
        if(fabs(offset)>PersistentOffsetLimit && fabs(previous)>PersistentOffsetLimit && offset*previous>0)
            hostExcessFrames[s]+=(uint64_t)llround(p->sampleTime-previousHostSample[s]);
        else hostExcessFrames[s]=0;
        if(hostExcessFrames[s]>=PersistentOffsetDwell){
            fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity stream=%u kind=persistent-host-offset frames=%.0f dwell=%llu\n",s,fabs(offset),(unsigned long long)hostExcessFrames[s]);
            failure=31;return false;
        }
    }
    previousHostOffset[s]=currentHostOffset;previousHostSample[s]=p->sampleTime;
    hostSeen[s]=true;
    drift[s]=currentHostOffset-anchorOffset[s];
    const int64_t logicalEnd=start[s]+p->count;
    expected[s]=logicalEnd;nextSample[s]=p->sampleTime+p->count;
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
    aligned=true;
    unsigned n=std::min(block[0]->count-cursor[0],block[1]->count-cursor[1]);
    // Both observations are projected onto this SAME paired-media interval:
    // hostOffset is held across the originating PCM block, not compared once
    // per callback.  A stale stamp can cover at most BlockFrames (<100 ms), so
    // it cannot alone prove the 100 ms dwell. Unequal blocks and partial trims
    // still contribute exactly n paired frames, without requiring coincident
    // callback boundaries or counting one observation repeatedly as new proof.
    const double cross=drift[0]-drift[1];
    if(fabs(cross)>PersistentCrossOffsetLimit){
        if(cross*previousCrossDrift<=0)crossExcessFrames=0;
        crossExcessFrames+=n;
    }else crossExcessFrames=0;
    previousCrossDrift=cross;
    if(crossExcessFrames>=PersistentOffsetDwell){
        fprintf(stderr,"[HaogeCallRecorderPCM] discontinuity kind=persistent-cross-host-offset frames=%.0f dwell=%llu\n",cross,(unsigned long long)crossExcessFrames);
        failure=49;return -1;
    }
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
#if defined(HAOGE_CALLRECORDER_PCM_TEST_OBSERVER)
    if(observer)observer(left,right,n,observerContext);
#endif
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
