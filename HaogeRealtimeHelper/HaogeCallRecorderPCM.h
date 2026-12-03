// HaogeCallRecorder realtime engine. LGPL-2.0-or-later; see ../MP3Helper/LAME-COPYING.
#pragma once
#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <lame/lame.h>

namespace HaogeCallRecorder {
static_assert(std::atomic<uint64_t>::is_always_lock_free && std::atomic<int>::is_always_lock_free,"Realtime ring needs lock-free atomics");
constexpr unsigned BlockFrames=4096, Slots=64;
constexpr double Rate=44100.;
struct Block { uint32_t count,channels; double hostSeconds,sampleTime; float pcm[BlockFrames*2]; };
// Each AudioQueue is one producer, encoder is its only consumer. No callback allocation/locks/I/O.
struct Ring {
    Block *blocks=nullptr;
    std::atomic<uint64_t> read{0},write{0};
    std::atomic<int> error{0};
    std::atomic_flag producer=ATOMIC_FLAG_INIT;
    bool allocate() { blocks=(Block*)calloc(Slots,sizeof(Block)); return blocks; }
    ~Ring() { free(blocks); }
    bool push(const float *pcm,unsigned n,unsigned ch,double host,double sample) {
        if(producer.test_and_set(std::memory_order_acquire)){ error.store(22);return false; }
        bool ok=false; auto w=write.load(std::memory_order_relaxed);
        if(!blocks || !pcm || !n || n>BlockFrames || !ch || ch>2 || !std::isfinite(host) || !std::isfinite(sample)) error.store(23);
        else if(w-read.load(std::memory_order_acquire)>=Slots) error.store(24);
        else {
            Block &b=blocks[w%Slots]; b.count=n;b.channels=ch;b.hostSeconds=host;b.sampleTime=sample;
            memcpy(b.pcm,pcm,n*ch*sizeof(float)); write.store(w+1,std::memory_order_release);ok=true;
        }
        producer.clear(std::memory_order_release);return ok;
    }
    const Block *peek() { auto r=read.load(std::memory_order_relaxed); return r<write.load(std::memory_order_acquire)?&blocks[r%Slots]:nullptr; }
    const Block *peekAt(uint64_t offset) const {
        auto r=read.load(std::memory_order_relaxed),w=write.load(std::memory_order_acquire);
        return offset<w-r?&blocks[(r+offset)%Slots]:nullptr;
    }
    uint64_t available() const {
        auto r=read.load(std::memory_order_relaxed),w=write.load(std::memory_order_acquire);
        return w-r;
    }
    void pop() { read.fetch_add(1,std::memory_order_release); }
};
class Encoder {
    Ring &a,&b; FILE *file; lame_t lame=nullptr;
public:
#if defined(HAOGE_CALLRECORDER_PCM_TEST_OBSERVER)
    // Test-only observation point for exact pre-encoder lane comparisons.
    using PairObserver=void (*)(const float *,const float *,unsigned,void *);
#endif
private:
#if defined(HAOGE_CALLRECORDER_PCM_TEST_OBSERVER)
    PairObserver observer=nullptr; void *observerContext=nullptr;
#endif
    const Block *block[2]={nullptr,nullptr}; unsigned cursor[2]={0,0},initialCursor[2]={0,0};
    int64_t start[2]={0,0},expected[2]={0,0}; double nextSample[2]={0,0}; bool seen[2]={false,false};
    // sampleTime supplies the logical frame cursor; host time only estimates and
    // supervises the lane relationship.  It is deliberately not used to step PCM.
    double anchorOffset[2]={0,0},previousHostOffset[2]={0,0},previousHostSample[2]={0,0};
    bool hostSeen[2]={false,false}; uint64_t hostExcessFrames[2]={0,0};
    double drift[2]={0,0},previousCrossDrift=0;
    uint64_t crossExcessFrames=0;
    bool aligned=false,startupReady=false; uint64_t leading=0,trailing=0,total=0,startupDiscard[2]={0,0},leadingPerStream[2]={0,0};
    int failure=0; unsigned char mp3[17440]; float left[BlockFrames],right[BlockFrames];
    bool prepareStartup(bool ended);
    bool load(unsigned s);
    void consume(unsigned s,unsigned n);
public:
#if defined(HAOGE_CALLRECORDER_PCM_TEST_OBSERVER)
    Encoder(Ring &down,Ring &up,FILE *output,PairObserver pairObserver=nullptr,void *context=nullptr):a(down),b(up),file(output),observer(pairObserver),observerContext(context){}
#else
    Encoder(Ring &down,Ring &up,FILE *output):a(down),b(up),file(output){}
#endif
    ~Encoder(){if(lame)lame_close(lame);}
    bool initialize();
    // Returns number of paired frames, 0 when waiting, -1 on failure. Main thread only.
    int pump(bool ended);
    bool finish();
    int error()const{return failure?failure:(a.error.load()?a.error.load():b.error.load());}
    uint64_t frames()const{return total;}
    uint64_t leadingTrim()const{return leading;}
    uint64_t trailingTrim()const{return trailing;}
    uint64_t startupDiscardFrames(unsigned stream)const{return stream<2?startupDiscard[stream]:0;}
};
}
