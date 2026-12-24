// Source-only recovered geometry. Compile MRC (-fno-objc-arc).
#import "AxsHomeBackdropGlassTestUIKitNativeBackend.h"
#include <math.h>
#include <stdlib.h>
#if __has_feature(objc_arc)
#error This mesh translation unit requires -fno-objc-arc
#endif
// 0x13de4 local helper: exact NSException-only KVC catch boundary.
static BOOL AxsHomeBackdropGlassTestUIKitNative_GlassBackendSet(id receiver,NSString *key,id value) {
    if (!receiver || !key.length) return NO;
    @try { [receiver setValue:value forKey:key]; return YES; }
    @catch (NSException *exception) { (void)exception; return NO; }
}
// 0x1b83c: return is retained before invocation/signature releases (+0 API).
static id AxsHomeBackdropGlassTestUIKitNative_GlassBackendMesh(NSUInteger vc,const void *vertices,NSUInteger fc,const void *faces) {
    Class cls=NSClassFromString(@"CAMutableMeshTransform");
    SEL sel=NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:");
    if (!cls || !sel || ![cls respondsToSelector:sel]) return nil;
    NSMethodSignature *signature=[[cls methodSignatureForSelector:sel] retain];
    if (!signature) return nil;
    if (signature.numberOfArguments!=7 || signature.methodReturnLength!=sizeof(id)) { [signature release]; return nil; }
    NSInvocation *inv=[[NSInvocation invocationWithMethodSignature:signature] retain];
    inv.target=cls; inv.selector=sel;
    NSString *depth=[@"none" retain];
    [inv setArgument:&vc atIndex:2]; [inv setArgument:&vertices atIndex:3];
    [inv setArgument:&fc atIndex:4]; [inv setArgument:&faces atIndex:5];
    [inv setArgument:&depth atIndex:6];
    @try { [inv invoke]; }
    @catch (NSException *exception) { (void)exception; [depth release]; [inv release]; [signature release]; return nil; }
    id value=nil; [inv getReturnValue:&value];
    if (value) (void)AxsHomeBackdropGlassTestUIKitNative_GlassBackendSet(value,@"subdivisionSteps",@0);
    [value retain]; [depth release]; [inv release]; [signature release];
    return [value autorelease];
}

// 0x1af48/0x1afc8: ordered FCSEL, fminnm, and two-double normal HFA.
static double AxsHomeBackdropGlassTestUIKitNative_GlassBackendDistance(double x,double y,double w,double h,double r) {
#pragma clang fp contract(off)
    double dx=r+(fabs(fma(-w,.5,x))-w*.5),dy=r+(fabs(fma(-h,.5,y))-h*.5);
    double ox=dx<0 ? 0 : dx,oy=dy<0 ? 0 : dy;
    return fmin(dx<dy ? dy : dx,0)+hypot(ox,oy)-r;
}
static CGPoint AxsHomeBackdropGlassTestUIKitNative_GlassBackendNormal(double x,double y,double w,double h,double r) {
#pragma clang fp contract(off)
    double qx=fma(-w,.5,x),qy=fma(-h,.5,y);
    double dx=r+(fabs(qx)-w*.5),dy=r+(fabs(qy)-h*.5),nx,ny;
    if (!(dx>0) || !(dy>0)) { nx=dx>dy ? 1 : 0; ny=dx>dy ? 0 : 1; }
    else { double length=hypot(dx,dy); nx=ny=0; if (length>0) { nx=dx/length; ny=dy/length; } }
    return CGPointMake(qx<0 ? -nx : nx,qy<0 ? -ny : ny);
}

typedef struct { double sampleX,sampleY,gridX,gridY,z; } AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertex;
typedef struct { uint32_t indices[4]; uint64_t zero[2]; } AxsHomeBackdropGlassTestUIKitNative_GlassBackendFace;
typedef struct { AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertex *vertices; CGPoint *points; NSInteger count,capacity; } AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertices;
typedef struct { AxsHomeBackdropGlassTestUIKitNative_GlassBackendFace *faces; NSInteger count,capacity; } AxsHomeBackdropGlassTestUIKitNative_GlassBackendFaces;
_Static_assert(sizeof(AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertex)==40,"original vertex stride");
_Static_assert(sizeof(AxsHomeBackdropGlassTestUIKitNative_GlassBackendFace)==32,"original face stride");
typedef NSInteger (^AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddVertex)(double,double,double);
typedef void (^AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddFace)(NSInteger,NSInteger,NSInteger,NSInteger);
static double AxsHomeBackdropGlassTestUIKitNative_GlassBackendClamp(double x) { if (x>1) x=1; return fmax(x,0); }
// 0x1ab98: vertex block body. Failed second realloc keeps first buffer updated.
static NSInteger AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertexAppend(AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertices *v,double x,double y,double z,
    double w,double h,double r,double edge,double outer,double sx,double sy) {
#pragma clang fp contract(off)
    if (v->count>=v->capacity) {
        NSInteger cap=v->capacity>0 ? v->capacity : 512;
        while (cap<=v->count) cap=(NSInteger)((NSUInteger)cap<<1);
        void *p=realloc(v->vertices,(NSUInteger)cap*40);
        if (!p) return -1;
        v->vertices=p;
        p=realloc(v->points,(NSUInteger)cap*16);
        if (!p) return -1;
        v->points=p; v->capacity=cap;
    }
    double ux=x/w,uy=y/h;
    double baseX=fma(ux,(w+2)/w,-1/w),baseY=fma(uy,(h+2)/h,-1/h);
    double px=fma(ux,w+2,-1),py=fma(uy,h+2,-1);
    double nx=0,ny=0,boost=1;
    {
        double distance=AxsHomeBackdropGlassTestUIKitNative_GlassBackendDistance(px,py,w,h,r);
        if (!(edge<=0)) {
            CGPoint normal=AxsHomeBackdropGlassTestUIKitNative_GlassBackendNormal(px,py,w,h,r);
            double t=AxsHomeBackdropGlassTestUIKitNative_GlassBackendClamp(distance/edge+1);
            nx=-(normal.x*t); ny=-(normal.y*t);
            double length=hypot(nx,ny);
            if (length>0) {
                const double x1=0.816137566137566,x2=0.5806878306878306;
                const double y1=0.20502645502645533,y2=0.873015873015873;
                double a=fma(x1,3,fma(x2,-3,1));
                double b=fma(x2,3,x1*(-6));
                double a3=a*3,b2=b+b,c=x1*3;
                double u=length;
                for (int step=0;step<4;step++) {
                    double derivative=c+fma(a3*u,u,b2*u);
                    if (derivative==0) break;
                    double polynomial=fma(fma(a,u,b),u,c);
                    u=u-(u*polynomial-length)/derivative;
                }
                double ay=fma(y1,3,fma(y2,-3,1));
                double by=fma(y2,3,y1*(-6));
                double curved=u*fma(fma(ay,u,by),u,y1*3);
                // FCSEL ge is ordered; NaN does not select 1.
                if (curved>=0.997) curved=1;
                nx*=curved/length; ny*=curved/length;
            }
        }
        double t=AxsHomeBackdropGlassTestUIKitNative_GlassBackendClamp((outer-fmax(-distance,0))/outer);
        double smooth=(t*t)*fma(t,-2,3);
        double candidate=fma(smooth,.5,1);
        // FCSEL le selects 1 for unordered as well as <= 0.
        boost=!(outer>0) ? 1 : candidate;
    }
    double displacedX=fma(nx*sx,boost,baseX),displacedY=fma(ny*sy,boost,baseY);
    double clampedX=AxsHomeBackdropGlassTestUIKitNative_GlassBackendClamp(displacedX),clampedY=AxsHomeBackdropGlassTestUIKitNative_GlassBackendClamp(displacedY);
    NSInteger index=v->count;
    v->vertices[index]=(AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertex){clampedX,clampedY,baseX,baseY,z};
    v->points[index]=CGPointMake(baseX*w,baseY*h); v->count=index+1;
    return index;
}
// 0x1b07c: reject invalid indices; retain a quad if ANY corner is not > 0.
static void AxsHomeBackdropGlassTestUIKitNative_GlassBackendFaceAppend(AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertices *v,AxsHomeBackdropGlassTestUIKitNative_GlassBackendFaces *f,
    NSInteger a,NSInteger b,NSInteger c,NSInteger d,double w,double h,double r) {
    if ((a|b|c|d)<0 || a>=v->count || b>=v->count || c>=v->count || d>=v->count) return;
    CGPoint p=v->points[a],q=v->points[b],s=v->points[c],t=v->points[d];
    double da=AxsHomeBackdropGlassTestUIKitNative_GlassBackendDistance(p.x,p.y,w,h,r),db=AxsHomeBackdropGlassTestUIKitNative_GlassBackendDistance(q.x,q.y,w,h,r);
    double dc=AxsHomeBackdropGlassTestUIKitNative_GlassBackendDistance(s.x,s.y,w,h,r),dd=AxsHomeBackdropGlassTestUIKitNative_GlassBackendDistance(t.x,t.y,w,h,r);
    if (da>0 && db>0 && dc>0 && dd>0) return;
    if (f->count>=f->capacity) {
        NSInteger cap=f->capacity>0 ? f->capacity : 512;
        while (cap<=f->count) cap=(NSInteger)((NSUInteger)cap<<1);
        void *p2=realloc(f->faces,(NSUInteger)cap*32);
        if (!p2) return;
        f->faces=p2; f->capacity=cap;
    }
    f->faces[f->count]=(AxsHomeBackdropGlassTestUIKitNative_GlassBackendFace){{(uint32_t)a,(uint32_t)b,(uint32_t)c,(uint32_t)d},{0,0}};
    f->count++;
}
// 0x1b23c: allocates n+1 doubles, both endpoints inclusive.
static double *AxsHomeBackdropGlassTestUIKitNative_GlassBackendSamples(NSInteger n) {
    if (n<1) return NULL;
    double *a=malloc((NSUInteger)n*8+8);
    if (a) for (NSUInteger i=0;i!=(NSUInteger)n+1;i++) a[i]=(double)i/(double)(NSUInteger)n;
    return a;
}
// 0x1b2a4: straight edge/central patches. No vertex deduplication.
static void AxsHomeBackdropGlassTestUIKitNative_GlassBackendPatch(AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddVertex vertex,AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddFace face,
    const double *xs,NSInteger xn,const double *ys,NSInteger yn,NSInteger kind,
    double r,double w,double h) {
#pragma clang fp contract(off)
    if (xn<1 || yn<1) return;
    NSInteger *indices=malloc((NSUInteger)xn*(NSUInteger)yn*8);
    if (!indices) return;
    for (NSInteger y=0;y<yn;y++) for (NSInteger x=0;x<xn;x++) {
        double px=xs[x],py=ys[y];
        if (kind==0) { px=fma(fma(r,-2,w),px,r); py=py*r; }
        else if (kind==1) { px=fma(fma(r,-2,w),px,r); py=fma(-r,py,h); }
        else if (kind==2) { px=px*r; py=fma(fma(r,-2,h),py,r); }
        else if (kind==3) { px=fma(-r,px,w); py=fma(fma(r,-2,h),py,r); }
        else { px=fma(fma(r,-2,w),px,r); py=fma(fma(r,-2,h),py,r); }
        indices[y*xn+x]=vertex(px,py,0);
    }
    for (NSInteger y=0;y<yn-1;y++) for (NSInteger x=0;x<xn-1;x++)
        face(indices[y*xn+x],indices[y*xn+x+1],indices[(y+1)*xn+x+1],indices[(y+1)*xn+x]);
    free(indices);
}
// Original ___sincos_stret returns sin in d0 and cos in d1 (a double HFA).
typedef struct { double sine,cosine; } AxsHomeBackdropGlassTestUIKitNative_GlassBackendSinCos;
extern AxsHomeBackdropGlassTestUIKitNative_GlassBackendSinCos AxsHomeBackdropGlassTestUIKitNative_GlassBackendSinCosCall(double) __asm__("___sincos_stret");
// 0x1b558: positive radii only; quad fan includes the original degenerate tail.
static void AxsHomeBackdropGlassTestUIKitNative_GlassBackendCorner(AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddVertex vertex,AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddFace face,
    const double *radial,NSInteger rn,const double *angles,NSInteger an,double radius,
    double cx,double cy,double start,double end) {
#pragma clang fp contract(off)
    double *positive=malloc((NSUInteger)rn*8);
    if (!positive) return;
    NSInteger n=0;
    for (NSInteger i=0;i<rn;i++) if (radial[i]>0) positive[n++]=radial[i];
    if (n) {
        NSInteger *indices=malloc((NSUInteger)n*(NSUInteger)an*8);
        if (indices) {
            for (NSInteger y=0;y<n;y++) for (NSInteger x=0;x<an;x++) {
                double length=radius*positive[y];
                AxsHomeBackdropGlassTestUIKitNative_GlassBackendSinCos trig=AxsHomeBackdropGlassTestUIKitNative_GlassBackendSinCosCall(fma(end-start,angles[x],start));
                indices[y*an+x]=vertex(fma(length,trig.cosine,cx),fma(length,trig.sine,cy),0);
            }
            for (NSInteger y=0;y<n-1;y++) for (NSInteger x=0;x<an-1;x++)
                face(indices[y*an+x],indices[y*an+x+1],indices[(y+1)*an+x+1],indices[(y+1)*an+x]);
            if (an>2) {
                NSInteger *last=indices+(n-1)*an;
                NSInteger center=vertex(cx,cy,-0.02);
                for (NSInteger i=2;i<an;i+=2) face(center,last[i-2],last[i-1],last[i]);
                if ((an-1)&1) face(center,last[an-2],last[an-1],last[an-1]);
            }
            free(indices);
        }
    }
    free(positive);
}

// 0x1a55c: retained geometry/strength and resolution.
// The four heap blocks capture pointers to live stack buffer descriptors.
id AxsHomeBackdropGlassTestUIKitNativeCreateMesh(double width,double height,double radius,double strength,
    double edge,double outer,NSInteger resolution) {
#pragma clang fp contract(off)
    if (width<=1 || height<=1) return nil; // HI accepts unordered
    double w=fmax(width,1),h=fmax(height,1);
    double half=(w<h ? w : h)*.5;
    double r0=half<radius ? half : radius;
    int useEdge=edge<r0 ? 1 : 0;
    double adjustedEdge=useEdge ? edge : r0;
    double r=r0<half ? r0 : half;
    NSInteger cornerSegments=resolution>3 ? resolution : 3;
    NSInteger radialCount=resolution>2 ? resolution : 2;
    NSInteger halfSegments=resolution/2;
    if (halfSegments<=1) halfSegments=1;
    AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertices vertices={0}; AxsHomeBackdropGlassTestUIKitNative_GlassBackendFaces faces={0};
    AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertices *vp=&vertices; AxsHomeBackdropGlassTestUIKitNative_GlassBackendFaces *fp=&faces;
    AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddVertex vertex=[^NSInteger(double x,double y,double z) {
        return AxsHomeBackdropGlassTestUIKitNative_GlassBackendVertexAppend(vp,x,y,z,w,h,r,adjustedEdge,outer,
            strength/w,strength/h);
    } copy];
    AxsHomeBackdropGlassTestUIKitNative_GlassBackendAddFace face=[^(NSInteger a,NSInteger b,NSInteger c,NSInteger d) {
        AxsHomeBackdropGlassTestUIKitNative_GlassBackendFaceAppend(vp,fp,a,b,c,d,w,h,r);
    } copy];
    double fraction=0;
    if (r>0) { double t=outer/r; if (t>1) t=1; fraction=fmax(t,0); }
    double *radial=malloc((NSUInteger)radialCount*8+8);
    double *reverse=NULL,*angles=NULL,*xs=NULL,*ys=NULL;
    id result=nil;
    if (radial) {
        NSInteger even=cornerSegments+(cornerSegments&1);
        double scale=fmax(1-fraction,0),last=0;
        for (NSUInteger i=0;i!=(NSUInteger)radialCount;i++)
            radial[i]=last=(scale*(double)i)/(double)(NSUInteger)(radialCount-1);
        NSUInteger reverseBytes=(NSUInteger)radialCount*8;
        if (!(fabs(last-1)<=0.0001)) {
            radial[radialCount++]=1; reverseBytes=(NSUInteger)radialCount*8;
        }
        reverse=malloc(reverseBytes);
        angles=AxsHomeBackdropGlassTestUIKitNative_GlassBackendSamples(even);
        xs=AxsHomeBackdropGlassTestUIKitNative_GlassBackendSamples(halfSegments+1); ys=AxsHomeBackdropGlassTestUIKitNative_GlassBackendSamples(halfSegments+1);
        if (reverse && angles && xs && ys) {
            for (NSInteger i=0;i<radialCount;i++) reverse[i]=radial[radialCount-1-i];
            void (^patch)(const double *,NSInteger,const double *,NSInteger,NSInteger)=
                [^(const double *a,NSInteger an,const double *b,NSInteger bn,NSInteger kind) {
                    AxsHomeBackdropGlassTestUIKitNative_GlassBackendPatch(vertex,face,a,an,b,bn,kind,r,w,h);
                } copy];
            patch(xs,halfSegments+2,reverse,radialCount,0);
            patch(xs,halfSegments+2,radial,radialCount,1);
            patch(reverse,radialCount,ys,halfSegments+2,2);
            patch(radial,radialCount,ys,halfSegments+2,3);
            patch(xs,halfSegments+2,ys,halfSegments+2,4);
            void (^corner)(double,double,double,double)=
                [^(double cx,double cy,double start,double end) {
                    AxsHomeBackdropGlassTestUIKitNative_GlassBackendCorner(vertex,face,reverse,radialCount,angles,even+1,r,cx,cy,start,end);
                } copy];
            corner(r,r,3.141592653589793,4.71238898038469);
            corner(w-r,r,4.71238898038469,6.283185307179586);
            corner(w-r,h-r,1.5707963267948966,0);
            corner(r,h-r,3.141592653589793,1.5707963267948966);
            if (vertices.count>0 && faces.count>0)
                result=[AxsHomeBackdropGlassTestUIKitNative_GlassBackendMesh((NSUInteger)vertices.count,vertices.vertices,
                    (NSUInteger)faces.count,faces.faces) retain];
            [corner release]; [patch release];
        }
    }
    free(vertices.vertices); free(vertices.points); free(faces.faces);
    free(radial); free(reverse); free(angles); free(xs); free(ys);
    [face release]; [vertex release];
    return [result autorelease];
}
