/// The goose itself, and everything either character can wear, hold or drive. Its body is a smooth blend of simple shapes, drawn by stepping along a ray for each pixel.
/// Units: the standing goose is about 1.5 tall, feet at y = 0, facing +x. Slots in `u` are filled by GooseRig.
let gooseShader = """
#include <metal_stdlib>
using namespace metal;
struct V { float4 pos [[position]]; float2 uv; };
vertex V vs(uint i [[vertex_id]]) {
    float2 p = float2((i << 1) & 2, i & 2);
    V o; o.pos = float4(p * 2 - 1, 0, 1); o.uv = p; return o;
}
typedef constant float4* U;
#define APART __attribute__((noinline))      // one copy of all this in the program: the doodles draw twice as fast, the others a little faster
#if defined(ANIMAL) && (KIND == 8 || KIND == 9)      // fur with soft shade in it: only real edges need smoothing
#define SMOOTH 0.24
#elif defined(ANIMAL) && KIND == 3
#define SMOOTH 0.11
#else
#define SMOOTH 0.035
#endif
// 0-2 view axes | 3 canvas (size, bottom, pixels) | 4-7 body | 8-11 head | 12 jaw, eye open, eye curve, body squash
// 13-15 neck points (w = radius) | 16-19, 20-23 wings (w of first = length) | 24-27, 28-31 feet | 32-33 hips
// 34 hat, glasses, neck, back (0 for none, numbers from Gear) | 35 boots, height off the ground, in water, clock
// 36-39 what it holds (w of first = kind) | 40 vehicle: kind, size, wheel turn, bounce
// 41-68 skins: seven places of four colours, each rgb and the colour number it replaces. A place times 32 is added to colour numbers.
// Which way a side faces in the world, even when it lies on its back
static float3 upright(U u, float3 n) { float2 k = float2(u[0].w,u[1].w); return float3(n.x*k.y-n.y*k.x, dot(n.xy,k), n.z); }
static float3 loc(U u, int i, float3 p) { float3 q = p - u[i+3].xyz; return float3(dot(q,u[i].xyz), dot(q,u[i+1].xyz), dot(q,u[i+2].xyz)); }
static float ell(float3 p, float3 r) { float a = length(p/r), b = length(p/(r*r)); return a*(a-1)/max(b,1e-4); }
static float smin(float a, float b, float k) { float h = max(k-abs(a-b),0.0)/k; return min(a,b)-h*h*k*0.25; }
static float cap(float3 p, float3 a, float3 b, float ra, float rb) { float3 d = b-a, q = p-a; float h = saturate(dot(q,d)/max(dot(d,d),1e-5)); return length(q-d*h)-mix(ra,rb,h); }
static float2 rot(float2 p, float a) { float c = cos(a), s = sin(a); return float2(c*p.x+s*p.y, -s*p.x+c*p.y); }
#define RIDES (u[40].y > 0.5 && u[40].x != 14 && u[40].x != 114)
#ifndef ANIMAL
constant float3 HR = float3(0.345,0.318,0.315);
#endif
#if defined(ANIMAL) || defined(BARE)
constant float FOOT = 1.25, BACK = 0.0; constant float2 SHADOW = float2(0.70,0.50);
#elif defined(EEPY)
constant float FOOT = 1.50, BACK = 0.15; constant float2 SHADOW = float2(0.86,0.50);
#elif defined(FROG)
constant float FOOT = 1.25, BACK = 0.0; constant float2 SHADOW = float2(0.62,0.74);
#else
constant float FOOT = 1.0, BACK = 0.0; constant float2 SHADOW = float2(0.62,0.44);
#endif

#if defined(ANIMAL) || defined(BARE)
constant float NECK = 0.275, SCARF = -0.20, WINGS = 0.8;
#elif defined(FROG)
constant float NECK = 0.255, SCARF = -0.13, WINGS = 1.2;
#else
constant float NECK = 0.195, SCARF = -0.27, WINGS = 0.8;
#endif

static float cyl(float3 p, float r, float h) { float2 d = float2(length(p.xz)-r, abs(p.y)-h); return min(max(d.x,d.y),0.0)+length(max(d,0.0)); }
// Returns distance and colour number
static float rbox(float3 p, float3 b, float r) { float3 q = abs(p)-b+r; return length(max(q,0.0))+min(max(q.x,max(q.y,q.z)),0.0)-r; }
static void add(thread float2& r, float d, float c) { if (d < r.x) r = float2(d,c); }
// Shapes from lists (Solids.swift). 94: how many clusters, where their colors start, colors of the animal
// From 220, six slots each: frame (w of the first = size), then first shape, how many, turn of wheels, role, then a ball round it all (w = 0: skip)
// A strawberry and its leaves: Strawberry Cat's body, and the strawberry hat
constant float BERRY[11] = {0.0,0.050,0.098,0.152,0.200,0.233,0.250,0.246,0.214,0.150,0.0};
static float girth(float y) {
    float t = clamp((y+0.42)/0.095,0.0,10.0); int i = min(int(t),9), a = max(i-1,0), e = min(i+2,10); float f = t-i, f2 = f*f, f3 = f2*f;
    return max(dot(0.5*float4(-f3+2*f2-f, 3*f3-5*f2+2, -3*f3+4*f2+f, f3-f2), float4(BERRY[a],BERRY[i],BERRY[i+1],BERRY[e])), 0.0);
}
// How far from the leaves, where in a leaf (-1 to 1 across), and how far along it
static float3 leaves(float3 b) {
    float r = length(b.xz), a = atan2(b.z,b.x)+0.25, part = 0.8976, id = round(a/part), l = a-id*part, k = fract(sin((id < -3 ? id+7 : id)*12.99+4.1)*437.5), len = 0.36+0.13*k, along = r*cos(l), across = r*sin(l), q = along/len;
    float wide = 0.185*min(0.30+1.1*q, 1.30*(1-q)), y = b.y-(0.545-0.34*along*along+(0.05+0.06*k)*q*q*q*q-0.9*across*across); float2 g = float2(abs(y)-0.006, max((abs(across)-wide)*0.80, along-len+0.02)); return float3((length(max(g,0.0))+min(max(g.x,g.y),0.0)-0.012)*0.70, across/max(wide,0.01), q);
}
static float berryBody(float3 b) {
    float y = clamp(b.y,-0.416,0.526), dy = b.y-y, R = sqrt(girth(y)), slope = (sqrt(girth(y+0.01))-R)*100; float2 q = float2(b.x/0.94,b.z);
    float r = length(q), d = (r-R)/sqrt(1+min(slope*slope,60.0))*0.92, round = length(float3(q.x,b.y-0.10,q.y))-0.545;      // never further than a ball round the whole of him
    if (abs(dy) > 0) d = length(float2(max(r-R,0.0),dy))*0.92; return round > 0.06 ? min(d,round) : min(d,0.10);
}
// 1 on a seed, 2 in the dimple round it. Staggered rows, flush with the skin
static int seeds(float3 b) {
    float row = floor((b.y+0.42)/0.150), mid = (row+0.5)*0.150-0.42, R = sqrt(girth(b.y)), n = max(round(6.2832*sqrt(girth(mid))/0.24),3.0), t = atan2(b.z,b.x)/6.2832*n+0.5*fmod(row,2.0); if (mid > 0.36) return 0;
    float h = fract(sin(floor(t)*7.13+row*3.7)*437.5); float2 s = float2((fract(t)-0.5-0.14*(h-0.5))*6.2832*R/n, b.y-mid); s.x += (h-0.5)*0.4*s.y; return length(s/float2(0.021,0.036)) < 1 ? 1 : length((s-float2(0,0.004))/float2(0.035,0.052)) < 1 ? 2 : 0;
}
#ifdef BARE
// A grand piano from above: straight along one side, and along the other wide at the keys, then curving in to a round tail
static float grand(float3 q, float3 s, float r) {
    float z = q.z*s.z, t = saturate((q.x+0.30)/0.86), edge = 0.58-0.54*t*t*(3-2*t), slope = 0.54*6*t*(1-t)/0.86;
    float side = (z-edge)/sqrt(1+slope*slope), d = -smin(-side, -(q.x-0.76), 0.40); d = -smin(-d, z+0.58, 0.40*smoothstep(0.0,0.6,q.x)+0.02);
    d = max(d, -(q.x+0.50))+s.x+r; float2 g = float2(d, abs(q.y)-s.y+r); return (length(max(g,0.0))+min(max(g.x,g.y),0.0)-r)*0.90;
}
#endif
static float shape1(constant float4* k, int kind, float3 q) {
    float3 s = k[1].xyz; float r = k[1].w;
    if (kind == 0) return ell(q,s);
    if (kind == 1) return rbox(q,s,r);
    if (kind == 2) return cyl(q,s.x-r,s.y-r)-r;
    if (kind == 3) { float h = clamp(q.y,-s.y,s.y); return (length(float3(q.x,q.y-h,q.z))-mix(s.x,s.z,(h/s.y+1)*0.5))*0.93; }
    if (kind == 4) return length(float2(length(q.xz)-s.x,q.y))-s.y;
    if (kind == 5) return max(ell(q,s),-q.y);
    if (kind == 6) { float a = atan2(q.x,q.y); return max(length(q.xy)-s.x*(0.72+0.28*cos(5*a)), abs(q.z)-s.y)*0.62-0.008; }
    if (kind == 7) { float2 h = float2(abs(q.x),q.y+0.45*s.x)/s.x; float d = h.x+h.y > 1.0 ? length(h-float2(0.25,0.75))-0.3536 : sqrt(min(length_squared(h-float2(0,1)),length_squared(h-0.5*max(h.x+h.y,0.0))))*sign(h.x-h.y); return max((d-0.12)*s.x, abs(q.z)-s.y)*0.8-0.008; }
    if (kind == 9) return berryBody(q/s.x)*s.x;
    if (kind == 10) return leaves(q/s.x).x*s.x;
#ifdef BARE
    if (kind == 11) return grand(q,s,r);
#endif
    float x = q.x-r*q.y; return max(max((abs(x)-s.x*(1-q.y/s.y))*0.8/(1+abs(r)*0.5), max(-q.y,q.y-s.y)), abs(q.z)-s.z)*0.85-0.008;
}
static float3 bits1(U u, constant float4* G, float3 p) {
    float g = G[0].w; float3 d0 = p-G[3].xyz, q = float3(dot(d0,G[0].xyz),dot(d0,G[1].xyz),dot(d0,G[2].xyz))/g; float far = length(q-G[5].xyz)-G[5].w; if (far > 0.10) return float3(far*g,0,9);
    float3 r = float3(9,0,9); int n = int(G[4].y); constant float4* k = u+int(G[4].x);
    for (int i=0;i<n;i++,k+=4) {
        int f = int(k[0].w), pat = int(k[3].x); float3 w = q; if (f & 16) w.z = abs(w.z); w -= k[0].xyz; float3 t = 2*cross(k[2].xyz,w); w += k[2].w*t+cross(k[2].xyz,t);
        if (k[3].w != 0) w.xz = rot(w.xz,G[4].z*k[3].w);
        float d = shape1(k,f&15,w); int c = pat&31, c2 = (pat>>5)&31; pat >>= 10; float z = k[3].y;
        if (f & 32) { if (-d > r.x) { r.x = -d; r.y = c; } continue; }
        if (d < r.x+0.02 && pat == 10) { int m = seeds(w/k[1].x); if (m) c = c2+m-1; }
        else if (d < r.x+0.02 && pat == 11) { float3 l = leaves(w/k[1].x); if (l.y > 0.05 || abs(l.y) > 0.74 || l.z > 0.88) c = c2; }
        else if (d < r.x+0.02 && pat) { bool on = pat == 1 ? fract(w.y*z)<0.5 : pat == 2 ? fract(w.x*z)<0.5 : pat == 3 ? fract(w.z*z)<0.5 : pat == 4 ? fract(atan2(w.z,w.x)*0.15915*z)<0.5 : pat == 5 ? length(fract(w*z)-0.5)<0.33 : pat == 6 ? w.y<z : pat == 7 ? w.x<z : pat == 8 ? length(w.xz)>z : (fract(w.x*z)<0.5)!=(fract(w.z*z)<0.5); if (on) c = c2; }
        if (k[3].z > 0) { float m = smin(r.x,d,k[3].z); if (d < r.x) r.y = c; r.x = m; } else if (d < r.x) { r.x = d; r.y = c; }
    }
    r.y += 1000+G[4].w; r.x *= g; return r;
}
// Distance and color number of everything with this role
static float3 bits(U u, float3 p, int role) {
    float3 r = float3(9,0,9); int n = int(u[94].x);
    for (int i=0;i<n;i++) { constant float4* G = u+220+i*6; if (G[5].w <= 0 || int(G[2].w+0.5) != role) continue; float3 b = bits1(u,G,p); if (b.x < r.x) r = b; }
    return r;
}
// Markings: colors the coat wherever it is inside one of these
static float3 ink(U u, float3 p, float3 c) {
    int n = int(u[94].x);
    for (int i=0;i<n;i++) { constant float4* G = u+220+i*6; if (G[5].w <= 0 || G[2].w < 1.5) continue;
        float g = G[0].w; float3 d0 = p-G[3].xyz, q = float3(dot(d0,G[0].xyz),dot(d0,G[1].xyz),dot(d0,G[2].xyz))/g; int m = int(G[4].y); constant float4* k = u+int(G[4].x);
        for (int j=0;j<m;j++,k+=4) { int f = int(k[0].w); float3 w = q; if (f & 16) w.z = abs(w.z); w -= k[0].xyz; float3 t = 2*cross(k[2].xyz,w); w += k[2].w*t+cross(k[2].xyz,t);
            if (k[3].y > 0 && length(fract(w*k[3].y)-0.5) > 0.30) continue;
            c = mix(c, u[int(G[4].w)+(int(k[3].x)&31)].xyz, 1-smoothstep(-0.005,0.005,shape1(k,f&15,w))); } }
    return c;
}
#ifdef ANIMAL
\(animalShape)
#elif defined(BARE)
#elif defined(EEPY)
\(eepyShape)
#elif defined(FROG)
\(frogShape)
#else
static float feathers(U u, float3 p) {
    float3 b = loc(u,4,p); float sq = u[12].w; b.y /= sq;
    float d = ell(b-float3(0.14,0.02,0), float3(0.33,0.33,0.31));
    d = smin(d, ell(b-float3(-0.16,-0.03,0), float3(0.37,0.29,0.30)), 0.14);
    float3 t = b-float3(-0.46,0.17,0); t.xy = rot(t.xy, -0.5);
    d = smin(d, ell(t, float3(0.16,0.080,0.105)), 0.055); d = smin(d, ell(b-float3(-0.50,0.085,0), float3(0.075,0.075,0.08)), 0.03);
    d *= min(sq,1.0);
    float n = min(cap(p,u[13].xyz,u[14].xyz,u[13].w,u[14].w), cap(p,u[14].xyz,u[15].xyz,u[14].w,u[15].w));
    d = smin(d, n, 0.13);
    return smin(d, ell(loc(u,8,p), HR), 0.075);
}
static float wing(U u, int i, float3 p) {
    float3 q = loc(u,i,p); float L = u[i].w; q.x /= L;
    float d = ell(q-float3(0.17,0,0), float3(0.22,0.155,0.052));
    d = smin(d, ell(q-float3(0.33,0.085,0), float3(0.135,0.062,0.036)), 0.025);
    d = smin(d, ell(q-float3(0.30,-0.01,0), float3(0.125,0.060,0.036)), 0.025);
    d = smin(d, ell(q-float3(0.23,-0.095,0), float3(0.12,0.058,0.036)), 0.025);
    return d*0.85;
}
static float upperBeak(U u, float3 p) {
    float3 h = loc(u,8,p);
    float d = ell(h-float3(0.315,-0.075,0), float3(0.105,0.085,0.115));
    return smin(d, ell(h-float3(0.395,-0.128,0), float3(0.105,0.047,0.092)), 0.07);
}
static float lowerBeak(U u, float3 p) {
    float3 h = loc(u,8,p)-float3(0.25,-0.150,0); h.xy = rot(h.xy, -u[12].x);
    return ell(h-float3(0.085,-0.012,0), float3(0.125,0.036,0.082));
}
static float leg(U u, int i, int hip, float3 p) {
    float3 f = loc(u,i,p);
    float d = cap(p,u[hip].xyz,u[i+3].xyz,0.055,0.045);
    float g = ell(f-float3(0.065,-0.012,0), float3(0.115,0.038,0.078));
    for (int k=-1;k<=1;k++) g = smin(g, length((f-float3(0.150-0.018*abs(k),-0.018,0.052*k))/float3(1,0.75,1))-0.034, 0.03);
    return smin(d,g,0.05)*0.9;
}
#endif
static float2 held2(float3 q, int k) {
    float2 r = float2(9,0); float az = abs(q.z);
    if (k == 5) {          // katana
        float3 b = q; b.y -= 0.13*b.x*b.x; float w = 0.036*saturate((1.0-b.x)/0.10); add(r, max(max(abs(b.y)-w, az-0.016), max(0.09-b.x,b.x-0.99))*0.75-0.005, b.y>0.010 ? 7 : 14);
        add(r, cap(q,float3(-0.19,0.005,0),float3(0.06,0,0),0.033,0.033), abs(fract(q.x*11+q.y*4)-0.5)<0.24 ? 1 : 2); add(r, cyl((q-float3(0.085,0,0)).yxz,0.082,0.010)-0.010, 9);
    } else if (k == 6) {   // laser sword
        add(r, cap(q,float3(0.12,0,0),float3(0.88,0,0),0.040,0.036), 26); add(r, cap(q,float3(-0.15,0,0),float3(0.08,0,0),0.042,0.042), fract(q.x*13)<0.35 ? 19 : 7); add(r, rbox(q-float3(0.0,0.045,0),float3(0.030,0.018,0.016),0.008), 1);
    } else if (k == 7) {   // battle axe
        add(r, cap(q,float3(-0.24,0,0),float3(0.70,0,0),0.028,0.028), q.x<0.06&&fract(q.x*15)<0.5 ? 24 : 10); float ay = abs(q.y); float2 e = float2(q.x-0.56,ay);
        add(r, max(max(length(e-float2(0,0.02))-0.27, abs(e.x)-(0.045+0.62*ay)), az-0.034*saturate(1.25-ay/0.30))*0.7-0.006, length(e-float2(0,0.02))>0.222 ? 14 : 7); add(r, rbox(q-float3(0.56,0,0),float3(0.065,0.050,0.048),0.02), 9);
    } else if (k == 8) {   // baseball bat
        add(r, cap(q,float3(-0.14,0,0),float3(0.16,0,0),0.028,0.034), q.x<0.09 ? 1 : 29); add(r, cap(q,float3(0.16,0,0),float3(0.68,0,0),0.034,0.074), q.x>0.44&&q.x<0.50 ? 1 : 29); add(r, length((q-float3(-0.17,0,0))/float3(0.6,1,1))*0.7-0.032, 29);
    } else if (k == 9) {   // rocket launcher, resting on the shoulder
        float3 t = q-float3(0.10,0.105,0); float R = 0.082+0.035*smoothstep(-0.34,-0.44,t.x); float hole = length(t.yz)-R+0.026;
        add(r, max(cyl(t.yxz,R,0.44), t.x<0 ? -hole : -9.0)*0.8-0.008, abs(t.x-0.36)<0.022||abs(t.x+0.20)<0.016 ? 19 : 12); add(r, ell(q-float3(0.60,0.105,0),float3(0.15,0.066,0.066)), q.x>0.66 ? 18 : 7);
        float3 g = q-float3(0.0,-0.035,0); g.xy = rot(g.xy,-0.2); add(r, rbox(g,float3(0.034,0.085,0.028),0.014), 18); add(r, rbox(q-float3(0.26,-0.005,0),float3(0.028,0.055,0.026),0.012), 18); add(r, rbox(q-float3(0.14,0.215,0.02),float3(0.075,0.032,0.028),0.012), q.x>0.20 ? 14 : 18);
    } else if (k == 10) {  // water blaster
        add(r, rbox(q-float3(0.14,0.060,0),float3(0.23,0.062,0.052),0.035), abs(q.y-0.06)<0.014 ? 4 : 25); add(r, ell(q-float3(0.06,0.185,0),float3(0.155,0.088,0.080)), q.y>0.215 ? 23 : 14);
        add(r, cap(q,float3(0.36,0.065,0),float3(0.50,0.065,0),0.036,0.030), 5); add(r, cyl((q-float3(0.525,0.065,0)).yxz,0.042,0.014)-0.010, 23); add(r, rbox(q-float3(0.245,-0.028,0),float3(0.075,0.026,0.036),0.02), 5);
        float3 g = q-float3(-0.02,-0.070,0); g.xy = rot(g.xy,-0.25); add(r, rbox(g,float3(0.036,0.085,0.032),0.02), 25);
    } else if (k == 11) {  // magic wand
        add(r, cap(q,float3(-0.13,0,0),float3(0.46,0,0),0.024,0.018), fract(q.x*7+atan2(q.z,q.y)*0.159)<0.5 ? 27 : 23); float2 e = q.xy-float2(0.55,0); float a = atan2(e.y,e.x); add(r, max(length(e)-(0.088+0.036*cos(5*a)), az-0.026)*0.7-0.010, 4);
    } else if (k == 12) {  // fishing rod
        add(r, cap(q,float3(-0.22,0,0),float3(0.10,0,0),0.030,0.026), q.x>-0.03&&q.x<0.03 ? 7 : 10); add(r, cap(q,float3(0.10,0,0),float3(1.22,0,0),0.017,0.009), fract(q.x*4.2)<0.10 ? 9 : 1); add(r, cyl((q-float3(0.03,-0.070,0)).xzy,0.055,0.030)-0.008, length(q.xy-float2(0.03,-0.07))<0.026 ? 19 : 7); add(r, cap(q,float3(0.03,-0.07,0.04),float3(0.075,-0.115,0.055),0.010,0.016), 19);
    } else if (k == 13) {  // guitar
        float b = smin(ell(q-float3(-0.17,0,0),float3(0.215,0.200,0.075)), ell(q-float3(0.045,0,0),float3(0.160,0.145,0.075)), 0.07); b = max(b, az-0.050); float2 h = q.xy-float2(0.035,0);
        add(r, b*0.85-0.008, q.z>0.03&&abs(q.y)<0.030&&fract(q.y*50)<0.34&&q.x>-0.21 ? 23 : q.z>0.03&&length(h)<0.056 ? 19 : q.z>0.03&&length(h)<0.076 ? 9 : q.z>0.03&&abs(q.x+0.21)<0.018&&abs(q.y)<0.07 ? 24 : az<0.040 ? 24 : 30);
        add(r, rbox(q-float3(0.36,0,0.030),float3(0.24,0.030,0.022),0.010), q.z>0.045&&fract(q.x*15)<0.16 ? 9 : 24); add(r, rbox(q-float3(0.655,0,0.024),float3(0.070,0.050,0.020),0.014), 10); float3 t = float3(abs(q.x-0.655)-0.034,abs(q.y)-0.066,q.z-0.024); add(r, length(t)-0.017, 7);
    } else if (k == 14) {  // umbrella
        add(r, cap(q,float3(-0.10,0,0),float3(1.10,0,0),0.017,0.015), 7); add(r, cap(q,float3(1.10,0,0),float3(1.22,0,0),0.015,0.010), 9); float2 e = q.xy-float2(-0.12,-0.055); float hook = length(float2(length(e)-0.055,q.z))-0.022; add(r, max(hook,q.x+0.115), 10); add(r, cap(q,float3(-0.13,0,0),float3(0.02,0,0),0.026,0.026), 10);
        float a = atan2(q.z,q.y), seg = a*1.27324; float3 c = q-float3(0.80,0,0); float d = max(abs(ell(c,float3(0.32,0.56,0.56)))-0.012, 0.035*abs(cos(a*4))+0.015-c.x); add(r, d*0.7, fract(seg*0.5+0.25)<0.5 ? 1 : 23);
    } else {               // bubble wand
        add(r, cap(q,float3(-0.13,0,0),float3(0.34,0,0),0.024,0.020), 3); float2 e = q.xy-float2(0.475,0); add(r, length(float2(length(e)-0.115,q.z))-0.024, 3); add(r, max(length(e)-0.100, az-0.006), length(e-float2(0.03,0.04))<0.022 ? 23 : 14);
    }
    return r;
}
// Pointing along +x from the grip, +y is its top
static float2 held(U u, float3 p) {
    float2 r = float2(9,0); int k = int(u[36].w+0.5); if (k == 0) return r;
    float3 q = loc(u,36,p); float far = length(q-float3(k==14||k==12?0.58:0.22,0,0))-(k==14?0.95:0.78); if (far > 0.12) return float2(far,8);
    if (k > 4) return held2(q,k);
    if (k == 1) {          // sword
        float w = 0.062*saturate((0.86-q.x)/0.16); add(r, max(max(abs(q.y)-w, abs(q.z)-0.020*(1-0.6*abs(q.y)/0.062)), max(0.08-q.x,q.x-0.85))*0.8-0.006, abs(q.y)<0.012&&q.x<0.62 ? 14 : 7);
        add(r, cap(q,float3(-0.13,0,0),float3(0.06,0,0),0.034,0.034), fract(q.x*16)<0.5 ? 10 : 2); add(r, length(q-float3(-0.16,0,0))-0.052, 9); add(r, rbox(q-float3(0.085,0,0),float3(0.028,0.145,0.042),0.022), 9);
    } else if (k == 2) {   // knife
        float top = 0.055, low = -0.075+0.12*smoothstep(0.24,0.47,q.x); add(r, max(max(q.y-top,low-q.y), max(abs(q.z)-0.014, max(0.09-q.x,q.x-0.47)))*0.8-0.006, q.y<low+0.028 ? 14 : 7);
        add(r, rbox(q-float3(-0.02,0,0),float3(0.125,0.045,0.036),0.03), length(float2(abs(q.x+0.02)-0.06,q.y))<0.014 ? 9 : 10);
    } else if (k == 3) {   // handgun: long slide, red dot sight, raked grip with a flared base
        q /= 1.2; float2 g = float2(9,0); float back = u[37].w, sx = q.x+back, slant = sx-(q.y-0.158)*0.55;
        bool rear = slant>-0.035&&slant<0.105&&fract((slant+0.035)*28.5)<0.42&&abs(q.y-0.155)<0.026, holes = slant>0.295&&slant<0.425&&fract((slant-0.295)*30.8)<0.62&&abs(q.y-0.155)<0.015;
        bool port = sx>0.145&&sx<0.235&&q.y>0.155&&q.y<0.186;
        add(g, rbox(q-float3(0.230-back,0.158,0),float3(0.280,0.038,0.038),0.010), rear||holes||abs(sx-0.452)<0.004 ? 19 : port ? 20 : 18);
        add(g, rbox(q-float3(0.245,0.104,0),float3(0.262,0.022,0.031),0.008), q.x>0.33&&q.y<0.092&&fract(q.x*22)<0.4 ? 19 : 18);
        add(g, length(q-float3(0.505,0.160,0))-0.017, 19);
        float3 h = q-float3(-0.002,-0.030,0); h.xy = rot(h.xy,-0.27); float2 t = h.xy*float2(38,34); t.x += 0.5*fmod(abs(floor(t.y)),2.0); t = fract(t);
        add(g, rbox(h,float3(0.064+0.010*saturate(-h.y*8),0.140,0.040),0.022), abs(h.x)<0.052&&h.y<0.085&&abs(t.x-0.5)<0.36*(1-t.y)&&t.y>0.12 ? 19 : 18);
        h = q-float3(-0.040,-0.176,0); h.xy = rot(h.xy,-0.17); add(g, rbox(h,float3(0.082-h.y*0.45,0.030,0.050),0.012), h.y>0.012 ? 19 : 18);
        add(g, cap(q,float3(-0.020,0.092,0),float3(-0.118,0.112,0),0.026,0.010), 18); add(g, cap(q,float3(-0.045,0.128,0),float3(-0.080,0.165,0),0.012,0.014), 18);
        h = q-float3(0.150,0.040,0); float ring = abs(rbox(h,float3(0.078,0.050,0.2),0.022))-0.010; add(g, max(ring,abs(q.z)-0.016), 18); add(g, cap(q,float3(0.128,0.075,0),float3(0.136,0.018,0),0.009,0.008), 20);
        add(g, rbox(q-float3(0.020,0.208,0),float3(0.086,0.018,0.034),0.006), 18);
        h = q-float3(0.076,0.246,0); float hood = rbox(h,float3(0.050,0.042,0.038),0.008); hood = max(hood, -(h.x*0.87-h.y*0.50+0.020)); float2 w = float2(abs(h.y-0.001)-0.026,abs(h.z)-0.025); bool glass = max(w.x,w.y)<0;
        add(g, hood, glass ? (length(h.yz)<0.009 ? 1 : 14) : 18);
        add(g, rbox(q-float3(0.480-back,0.206,0),float3(0.019,0.014,0.010),0.004), sx<0.474 ? 1 : 18);
        if (back > 0.01) add(g, cap(q,float3(0.30,0.156,0),float3(0.50,0.156,0),0.020,0.020), 20);   // the barrel shows while the slide is back
        r = float2(g.x*0.9*1.2, g.y);
    } else {               // rifle
        add(r, rbox(q-float3(0.09,0.035,0),float3(0.20,0.058,0.042),0.02), 8); add(r, rbox(q-float3(0.38,0.040,0),float3(0.125,0.046,0.044),0.02), 10);
        add(r, cap(q,float3(0.45,0.045,0),float3(0.68,0.045,0),0.022,0.022), 8); add(r, cap(q,float3(0.66,0.045,0),float3(0.72,0.045,0),0.034,0.034), 19);
        float3 g = q-float3(-0.27,0.005,0); g.xy = rot(g.xy,0.12); add(r, rbox(g,float3(0.155,0.030+0.045*saturate((-g.x+0.1)/0.25),0.036),0.02), 10);
        g = q-float3(-0.02,-0.075,0); g.xy = rot(g.xy,0.35); add(r, rbox(g,float3(0.036,0.075,0.030),0.02), 10);
        g = q-float3(0.17,-0.105,0); g.xy = rot(g.xy,-0.28); add(r, rbox(g,float3(0.042,0.105,0.030),0.016), 8);
        add(r, rbox(q-float3(0.06,0.120,0),float3(0.10,0.026,0.024),0.02), 8); add(r, rbox(q-float3(0.55,0.085,0),float3(0.012,0.034,0.012),0.008), 8);
    }
    return r;
}
// Road vehicles: convertible, jeep, sports car
static float2 car(float3 q, float3 b, int k) {
    float2 r = float2(9,0); bool jeep = k == 2, low = k == 3; float3 z = float3(q.xy,abs(q.z)), bz = float3(b.xy,abs(b.z));
    float hull = low ? rbox(b-float3(-0.02,0.265,0),float3(0.70,0.150,0.405),0.045) : jeep ? rbox(b-float3(-0.06,0.305,0),float3(0.61,0.145,0.385),0.045) : rbox(b-float3(-0.06,0.275,0),float3(0.63,0.125,0.385),0.11);
    if (low) { hull = max(hull, dot(b.xy-float2(0.10,0.395),float2(0.290,0.957))); hull = max(hull, dot(b.xy-float2(-0.45,0.410),float2(-0.25,0.968))); }   // wedge
    else hull = smin(hull, rbox(b-float3(0.36,jeep?0.415:0.365,0),float3(0.20,0.055,jeep?0.33:0.30),0.05), 0.05);
    float seat = rbox(b-float3(-0.19,0.60,0),float3(0.36,0.36,0.300),0.08); hull = max(hull,-seat);
    float paint = seat < 0.012 ? 17 : jeep ? (b.x>0.12&&b.y>0.42&&abs(b.z)<0.07&&abs(b.x-0.36)<0.07 ? 15 : 12)
        : low ? ((bz.z>0.36&&b.x>-0.30&&b.x<-0.05&&abs(b.y-0.27-0.2*(b.x+0.17))<0.045) || (b.x>0.60&&b.y<0.22) || (b.x>0.20&&bz.z>0.10&&bz.z<0.20&&abs(b.x-0.36)<0.10&&fract(b.x*18)<0.4) ? 19 : 21) : (bz.z>0.05&&bz.z<0.12&&b.y>0.30 ? 15 : 1);
    add(r, hull*0.9, paint);
    float3 w = b-float3(low?0.165:0.175,low?0.455:0.545,0); w.xy = rot(w.xy, jeep?0.05:low?-0.95:-0.38); float edge = max(abs(w.y)-0.085,abs(w.z)-0.265); add(r, rbox(w,float3(0.018,0.115,0.300),0.014), edge<0 ? 14 : (jeep?8:low?19:7));
    if (low) { float3 h = bz-float3(0.565,0.275,0.285); h.xz = rot(h.xz,0.35); add(r, rbox(h,float3(0.075,0.018,0.060),0.012), 16); add(r, rbox(b-float3(-0.665,0.490,0),float3(0.070,0.016,0.385),0.012), 19); add(r, rbox(bz-float3(-0.64,0.425,0.27),float3(0.030,0.065,0.014),0.008), 19); add(r, rbox(bz-float3(-0.715,0.315,0.27),float3(0.016,0.022,0.095),0.010), 1); }
    else { add(r, length((bz-float3(0.555,jeep?0.36:0.315,0.255))/float3(0.7,1,1))*0.8-0.052, 16); add(r, rbox(b-float3(0.575,0.185,0),float3(0.032,0.036,0.33),0.03), jeep?8:7); add(r, length((bz-float3(-0.67,0.31,0.27))/float3(0.6,1,1))*0.7-0.032, 1); }
    float3 t = z-float3(0,0.135,low?0.405:0.395); t.x = abs(t.x+(low?0.015:0.045))-(low?0.43:0.375); float rr = length(t.xy); add(r, cyl(t.xzy,jeep?0.125:0.112,0.040)-0.022, low ? (rr<0.085&&fract(atan2(t.y,t.x)*0.796)<0.62 ? 7 : 13) : rr<0.070 ? 15 : 13);
    if (jeep) { float3 s = b-float3(-0.735,0.36,0); add(r, cyl(s.yxz,0.120,0.030)-0.022, length(s.yz)<0.065 ? 15 : 13); }
    return r;
}
static float2 bike(float3 b, float turn) {
    float2 r = float2(9,0); float3 bz = float3(b.xy,abs(b.z)), t = b-float3(-0.02,0.205,0); t.x = abs(t.x)-0.52; float rr = length(t.xy);
    add(r, cyl(t.xzy,0.180,0.038)-0.024, rr<0.115 ? (fract((atan2(t.y,t.x)+turn)*0.955)<0.5&&rr>0.04 ? 19 : 7) : 13);
    add(r, smin(rbox(b-float3(-0.03,0.30,0),float3(0.33,0.085,0.115),0.05), rbox(b-float3(-0.42,0.445,0),float3(0.20,0.040,0.120),0.035), 0.06), b.y>0.36&&b.x<-0.25 ? 19 : 1);
    float3 f = b-float3(0.38,0.47,0); f.xy = rot(f.xy,0.45); add(r, rbox(f,float3(0.115,0.120,0.165),0.06), abs(f.z)<0.035 ? 15 : 1);
    add(r, cap(bz,float3(0.50,0.205,0.080),float3(0.37,0.55,0.095),0.024,0.024), 7); add(r, cap(bz,float3(0.32,0.60,0),float3(0.22,0.66,0.33),0.022,0.026), bz.z>0.22 ? 19 : 7);
    add(r, length((b-float3(0.515,0.485,0))/float3(0.6,1,1))*0.75-0.062, 16); f = b-float3(0.385,0.660,0); f.xy = rot(f.xy,-0.6); add(r, rbox(f,float3(0.014,0.085,0.120),0.012), 14);
    add(r, cap(bz,float3(0.05,0.185,0.150),float3(-0.58,0.235,0.170),0.034,0.044), b.x<-0.52 ? 19 : 7); add(r, length((b-float3(-0.645,0.445,0))/float3(0.6,1,1.6))*0.6-0.030, 1);
    return r;
}
static float2 floats(float3 b, int k, float turn) {
    float2 r = float2(9,0); float3 bz = float3(b.xy,abs(b.z)); float seat = rbox(b-float3(-0.19,0.62,0),float3(0.36,0.36,0.300),0.10);
    if (k == 5) {   // boat
        float n = saturate((b.x+0.10)/0.86), w = 0.405*(1-n*n)*(0.80+0.20*saturate((b.y-0.10)/0.26)), top = 0.395+0.10*n*n;
        float d = max(max((bz.z-w)*0.80, max(b.y-top,0.10-b.y)), max(-b.x-0.70,b.x-0.76)*0.9); add(r, max(d,-seat)*0.85-0.012, seat<0.02 ? 17 : b.y>top-0.055 ? 10 : b.y>0.235 ? 15 : 1);
        add(r, cap(b,float3(-0.62,0.36,0),float3(-0.62,1.02,0),0.022,0.018), 10); float3 f = b-float3(-0.76,0.90-0.02*sin(b.x*14+turn),0); add(r, max(rbox(f,float3(0.13,0.095,0.014),0.008), abs(f.y)*0.8+(-f.x-0.13)*0.75), 5);
        float3 g = bz-float3(-0.12,0.285,0.418); float2 o = float2(length(g.xy)-0.085, g.z); add(r, length(o)-0.030, fract(atan2(g.y,g.x)*0.6366+0.25)<0.5 ? 1 : 15);
    } else {        // submarine
        float hull = ell(b-float3(-0.02,0.285,0),float3(0.76,0.265,0.400)); hull = max(hull,-seat); float port = length((b.xy-float2(clamp(floor((b.x+0.10)/0.24+0.5),-1.0,1.0)*0.24-0.10,0.275)));
        add(r, hull*0.85, seat<0.012 ? 17 : bz.z>0.2&&port<0.052 ? 14 : bz.z>0.2&&port<0.078 ? 10 : b.x>0.56 ? 4 : 21);
        float rim = max(abs(rbox(b-float3(-0.19,0.62,0),float3(0.375,0.375,0.315),0.10))-0.018, abs(hull)-0.026); add(r, rim*0.8, 9);
        add(r, cap(b,float3(-0.61,0.40,0),float3(-0.61,0.93,0),0.034,0.034), 7); add(r, cap(b,float3(-0.61,0.93,0),float3(-0.49,0.93,0),0.034,0.048), b.x>-0.465 ? 14 : 7);
        float3 t = b-float3(-0.835,0.285,0); add(r, length(t)-0.045, 9); t.yz = rot(t.yz,turn); add(r, min(ell(t,float3(0.022,0.170,0.052)),ell(t,float3(0.022,0.052,0.170))), 9);
        add(r, max(rbox(b-float3(-0.62,0.285,0),float3(0.075,0.015,0.36),0.012), -b.x-0.72), 4);
    }
    return r;
}
static float2 flies(float3 b, int k, float turn) {
    float2 r = float2(9,0); float3 bz = float3(b.xy,abs(b.z)); float seat = rbox(b-float3(-0.19,0.62,0),float3(0.36,0.36,0.290),0.10);
    if (k == 7) {   // jet
        float hull = smin(ell(b-float3(-0.12,0.315,0),float3(0.66,0.205,0.365)), cap(b,float3(0.20,0.30,0),float3(0.80,0.285,0),0.150,0.022), 0.14); hull = max(hull,-seat); add(r, hull*0.85, seat<0.012 ? 17 : b.x>0.62 ? 1 : 7);
        float x = b.x+0.12+0.55*bz.z, c = 0.27-0.17*bz.z; add(r, max(max(abs(x)-c, bz.z-0.98), abs(b.y-0.285)-0.018)*0.75, bz.z>0.80 ? 1 : x>c-0.05 ? 20 : 7);
        float3 f = bz-float3(-0.60,0.40,0.20); f.yz = rot(f.yz,-0.25); float fx = f.x+0.42*f.y; add(r, max(max(abs(fx)-(0.15-0.22*f.y), abs(f.z)-0.014), max(-f.y,f.y-0.34))*0.75, f.y>0.25 ? 1 : 7);
        add(r, cyl((bz-float3(-0.72,0.31,0.115)).yxz,0.080,0.070)-0.012, bz.x<-0.77 ? 4 : 19); float3 w = b-float3(0.215,0.505,0); w.xy = rot(w.xy,-0.75); add(r, rbox(w,float3(0.014,0.095,0.215),0.012), 14);
        add(r, cap(bz,float3(-0.30,0.24,0.62),float3(0.02,0.24,0.62),0.034,0.026), b.x>-0.06 ? 1 : 15);
    } else if (k == 8) {   // spaceship
        float hull = ell(b-float3(0.0,0.325,0),float3(0.80,0.245,0.400)); hull = max(hull,-seat); hull = max(hull,-b.x-0.66); float port = length(b.xy-float2(0.02,0.300));
        add(r, hull*0.85, seat<0.012 ? 17 : b.x>0.47 ? 1 : b.x>0.42 ? 9 : bz.z>0.2&&port<0.062 ? 14 : bz.z>0.2&&port<0.092 ? 9 : b.x<-0.52 ? 22 : 15);
        float3 f = b-float3(-0.58,0.50,0); float fx = f.x+0.55*f.y; add(r, max(max(abs(fx)-(0.17-0.16*f.y), abs(f.z)-0.028), max(-f.y-0.1,f.y-0.32))*0.75-0.008, 1);
        f = bz-float3(-0.50,0.25,0.34); fx = f.x+0.75*f.z; add(r, max(max(abs(fx)-(0.17-0.2*f.z), abs(f.y+0.25*f.z)-0.028), max(-f.z-0.1,f.z-0.36))*0.7-0.008, 1);
        add(r, cyl((b-float3(-0.72,0.325,0)).yxz,0.135+0.4*saturate(-b.x-0.70),0.065)-0.014, b.x<-0.775 ? 4 : 8);
    } else if (k == 9) {   // UFO
        float hull = smin(ell(b-float3(-0.08,0.300,0),float3(0.82,0.115,0.82)), ell(b-float3(-0.08,0.300,0),float3(0.52,0.205,0.52)), 0.10), hole = max(length(b.xz-float2(-0.12,0))-0.360, 0.33-b.y); hull = max(hull,-hole);
        add(r, hull*0.8, hole<0.012 ? 17 : b.y<0.18 ? 14 : length(b.xz-float2(-0.08,0))<0.47&&b.y>0.3 ? 22 : 7);
        float a = atan2(b.z,b.x+0.08)+turn*0.12, n = floor(a*1.9099+0.5), da = a-n/1.9099, rad = length(b.xz+float2(0.08,0)); add(r, length(float3(rad-0.665,b.y-0.365,sin(da)*rad))-0.055, fract(n*0.3333+floor(turn*0.25)*0.3333)<0.3 ? 9 : fract(n*0.3333+floor(turn*0.25)*0.3333)<0.6 ? 3 : 14);
    } else {        // hot air balloon
        float hull = rbox(b-float3(-0.14,0.265,0),float3(0.35,0.190,0.385),0.07), hole = rbox(b-float3(-0.14,0.62,0),float3(0.295,0.42,0.325),0.06); hull = max(hull,-hole);
        add(r, hull*0.9, hole<0.012 ? 17 : b.y>0.405 ? 1 : fract(b.y*9)<0.16||fract((b.x+b.z)*7+floor(b.y*9)*0.5)<0.12 ? 11 : 10);
        add(r, cap(bz,float3(-0.14,0.43,0.375),float3(-0.10,1.72,0.36),0.018,0.018), 10);
        float3 e = b-float3(-0.10,1.935,0); float d = ell(e,float3(0.46,0.455,0.46)); float a = fract(atan2(e.z,e.x)*1.2732+0.5); add(r, d, abs(e.y+0.03)<0.055 ? 15 : a<0.5 ? 1 : 21);
    }
    return r;
}
static float2 more(float3 b, int k, float turn) {
    float2 r = float2(9,0); float3 bz = float3(b.xy,abs(b.z)); float seat = rbox(b-float3(-0.19,0.64,0),float3(0.35,0.36,0.290),0.10);
    if (k == 11) {         // helicopter
        float hull = smin(ell(b-float3(-0.06,0.335,0),float3(0.60,0.235,0.385)), cap(b,float3(-0.45,0.40,0),float3(-1.08,0.50,0),0.105,0.040), 0.12); hull = max(hull,-seat); add(r, hull*0.85, seat<0.012 ? 17 : b.x<-0.95 ? 15 : abs(b.y-0.30)<0.035&&b.x>-0.6 ? 15 : 5);
        float3 f = b-float3(-1.09,0.60,0); add(r, max(max(abs(f.x+0.3*f.y)-0.065, abs(f.z)-0.016), abs(f.y)-0.13)*0.8-0.006, 1); f = b-float3(-1.08,0.55,0.055); f.xy = rot(f.xy,turn*1.7); add(r, min(rbox(f,float3(0.15,0.022,0.010),0.008),rbox(f,float3(0.022,0.15,0.010),0.008)), 19);
        add(r, cap(bz,float3(-0.38,0.045,0.30),float3(0.36,0.045,0.30),0.024,0.024), 8); add(r, min(cap(bz,float3(-0.22,0.045,0.30),float3(-0.20,0.20,0.22),0.018,0.018),cap(bz,float3(0.20,0.045,0.30),float3(0.18,0.20,0.22),0.018,0.018)), 8);
        f = b-float3(0.255,0.535,0); f.xy = rot(f.xy,-0.70); add(r, rbox(f,float3(0.014,0.105,0.225),0.012), 14);
        add(r, cap(bz,float3(-0.13,0.40,0.365),float3(-0.13,1.66,0.365),0.020,0.020), 8); add(r, cap(bz,float3(-0.13,1.66,0),float3(-0.13,1.66,0.365),0.026,0.020), 8); add(r, cap(b,float3(-0.13,1.66,0),float3(-0.13,1.77,0),0.045,0.035), 19);
        f = b-float3(-0.13,1.775,0); f.xz = rot(f.xz,turn); add(r, min(rbox(f,float3(0.70,0.010,0.050),0.008),rbox(f,float3(0.050,0.010,0.70),0.008)), max(abs(f.x),abs(f.z))>0.58 ? 1 : 18);
    } else if (k == 12) {  // tank
        float3 t = bz-float3(-0.03,0.170,0.365); float2 e = float2(max(abs(t.x)-0.50,0.0),t.y); float tr = max(length(e)-0.150, abs(t.z)-0.085)*0.95-0.008; float2 w = float2(abs(fract((t.x+0.5)/0.25+0.5)-0.5)*0.25,t.y);
        add(r, tr, t.z>0.06&&length(e)<0.115 ? (length(w)<0.075&&abs(t.x)<0.62 ? (length(w)<0.028 ? 19 : 8) : 19) : fract(t.x*9-turn*0.6)<0.35&&length(e)>0.13 ? 19 : 18);
        float hull = rbox(b-float3(-0.03,0.300,0),float3(0.60,0.120,0.320),0.05); hull = max(hull, dot(b.xy-float2(0.46,0.42),float2(0.75,0.66))); hull = smin(hull, cyl(b-float3(-0.14,0.470,0),0.355,0.085)-0.03, 0.04); float hole = max(length(b.xz-float2(-0.16,0))-0.285, 0.36-b.y); hull = max(hull,-hole);
        float a = atan2(b.y-0.47,b.x+0.14); float2 st = float2(b.x+0.14,b.y-0.465); add(r, hull*0.85, hole<0.012 ? 17 : bz.z>0.30&&length(st)<0.052+0.022*cos(5*a-1.57) ? 15 : 12);
        add(r, cap(b,float3(0.18,0.475,0),float3(0.86,0.530,0),0.056,0.046), 12); add(r, cap(b,float3(0.84,0.528,0),float3(0.93,0.536,0),0.066,0.066), 18); add(r, length((bz-float3(0.545,0.300,0.21))/float3(0.6,1,1))*0.7-0.036, 16); add(r, cap(bz,float3(-0.62,0.33,0.16),float3(-0.74,0.36,0.16),0.035,0.040), 19);
    } else if (k == 13) {  // steam train
        add(r, rbox(b-float3(-0.02,0.205,0),float3(0.70,0.045,0.305),0.02), 1); add(r, cyl((b-float3(0.41,0.445,0)).yxz,0.205,0.265)-0.015, abs(b.x-0.30)<0.020||abs(b.x-0.52)<0.020 ? 9 : b.x>0.665 ? 19 : 28);
        float cab = rbox(b-float3(-0.27,0.415,0),float3(0.42,0.190,0.345),0.05), in = rbox(b-float3(-0.23,0.70,0),float3(0.335,0.38,0.275),0.06); cab = max(cab,-in); add(r, cab*0.9, in<0.012 ? 17 : b.y>0.565 ? 9 : 1);
        add(r, cap(b,float3(0.50,0.62,0),float3(0.50,0.80,0),0.055,0.060), 28); add(r, cyl(b-float3(0.50,0.835,0),0.090,0.028)-0.012, length(b.xz-float2(0.50,0))<0.062&&b.y>0.86 ? 19 : 9); add(r, ell(b-float3(0.27,0.655,0),float3(0.078,0.075,0.078)), 9);
        float3 w = bz-float3(0,0.135,0.345); w.x = b.x < 0.06 ? b.x+0.34 : abs(b.x-0.40)-0.155; float R = b.x < 0.06 ? 0.172 : 0.108; if (b.x < 0.06) w.y -= 0.05; float a = atan2(w.y,w.x)+turn; add(r, cyl(w.xzy,R,0.024)-0.010, length(w.xy)<0.032 ? 9 : length(w.xy)>R-0.030 ? 19 : fract(a*0.955)<0.30 ? 9 : 1);
        float3 c = b-float3(0.735,0.115,0); add(r, max(max(abs(c.x+0.55*(c.y+0.09)+0.5*abs(c.z))-0.075, abs(c.y)-0.090), abs(c.z)-0.26)*0.7-0.008, fract(c.z*11)<0.5 ? 9 : 19); add(r, cyl((b-float3(0.715,0.525,0)).yxz,0.068,0.030)-0.010, b.x>0.735 ? 16 : 9);
    } else if (k == 14) {  // skateboard
        float3 d = b; float tip = max(abs(d.x+0.02)-0.40,0.0); d.y -= 0.42*tip; float2 e = float2(max(abs(d.x+0.02)-0.42,0.0),d.z); add(r, max(length(float2(e.x,d.z))-0.190, abs(d.y-0.175)-0.012)*0.85-0.008, d.y>0.180&&max(length(float2(e.x,d.z))-0.145,abs(abs(d.x+0.02)-0.12)<0.022 ? 1.0 : -1.0)<0.0 ? 19 : 3);
        float3 w = float3(abs(b.x+0.02)-0.32,b.y-0.070,abs(b.z)-0.140); add(r, cyl(w.xzy,0.056,0.026)-0.014, length(w.xy)<0.026 ? 7 : 4); add(r, rbox(float3(w.x,b.y-0.110,b.z),float3(0.045,0.042,0.105),0.02), 7);
    } else {               // magic carpet
        float x = b.x+0.08, wave = 0.045*sin(x*5.5-turn*0.45)+0.02*sin(bz.z*7+turn*0.3); float3 d = float3(x,b.y-0.235-wave,bz.z); float2 e = abs(float2(x,b.z)); float ed = max(e.x-0.66,e.y-0.42);
        float dia = e.x/0.40+e.y/0.26; add(r, rbox(d,float3(0.72,0.020,0.48),0.018)*0.72, ed>0.02 ? 9 : ed>-0.05 ? 27 : ed>-0.085 ? 9 : dia<0.35 ? 9 : dia<0.75 ? 27 : dia<1.0 ? 9 : fract(e.x*6)<0.2&&fract(e.y*7+0.4)<0.25 ? 9 : 1);
        float tz = (fract(b.z*7.5)-0.5)/7.5; if (abs(b.z) < 0.47) add(r, cap(float3(abs(x),d.y,tz),float3(0.72,0,0),float3(0.82,-0.025,0),0.014,0.022)*0.8, 9);
    }
    return r;
}
static float2 vehicle(U u, float3 p) {
    float g = u[40].y; if (u[40].x < 0.5 || u[40].x > 90 || g < 0.05) return float2(9,0);
    int k = int(u[40].x+0.5); float3 q = p/g, b = q; b.y -= u[40].w;
    float far = k == 10 ? max(length(b.xz+float2(0.1,0))-0.62, b.y-2.45) : k == 11 ? max(length(b.xz+float2(0.28,0))-1.02, b.y-1.86) : length(b-float3(-0.05,k==5||k==6?0.45:k==13?0.42:0.34,0))-(k==14 ? 0.75 : k==7||k==8||k==9||k==6||k==5||k>11 ? 1.10 : 0.98); if (far > 0.15) return float2(far*g,8);
    float2 r = k < 4 ? car(q,b,k) : k == 4 ? bike(b,u[40].z) : k < 7 ? floats(b,k,u[40].z) : k < 11 ? flies(b,k,u[40].z) : more(b,k,u[40].z);
    r.x *= g; return r;
}
static float2 hat(float3 h, int k) {
    float2 r = float2(9,0); float3 q = h-float3(-0.03,0.300,0); q.xy = rot(q.xy, 0.08); float rr = length(q.xz), a = atan2(q.z,q.x);
    if (length(q-float3(0,0.08,0)) > 0.80) return float2(length(q-float3(0,0.08,0))-0.70,2);
    if (k == 1) add(r, min(cyl(q,0.215,0.012), cyl(q-float3(0,0.13,0),0.145,0.13))-0.012, q.y>0.025&&q.y<0.085 ? 1 : 2);
    else if (k == 2) { float w = 0.155*(1-saturate(q.y/0.36)); add(r, max((rr-w)*0.9, max(-q.y,q.y-0.36))-0.01, fract(q.y*9+a*0.32)<0.35 ? 4 : 3); add(r, length(q-float3(0,0.37,0))-0.05, 4); }
    else if (k == 3) {     // crown
        float t = abs(fract(a*0.9549+0.25)-0.5)*2, top = 0.055+0.120*t; add(r, max(abs(rr-0.185-0.10*max(q.y,0.0))-0.016, max(-0.050-q.y,q.y-top))*0.65-0.006, q.y<-0.018 ? 21 : 9);
        float n = (floor(a*0.9549+0.25)+0.5-0.25)/0.9549, n2 = round(a*0.9549+0.25-0.0)-0.25; n2 /= 0.9549; float3 o = float3(cos(n2)*0.203,0.195,sin(n2)*0.203); add(r, length(q-o)-0.026, 1); o = float3(cos(n)*0.206,0.022,sin(n)*0.206); add(r, length(q-o)-0.028, 5);
    } else if (k == 4) {   // baseball cap, back to front so the eyes stay clear
        float d = ell(h-float3(-0.015,0.035,0),float3(0.372,0.345,0.345)); d = max(d, 0.150-h.y-0.10*h.x); add(r, d*0.9, h.x>0.20&&h.y<0.225 ? 15 : abs(h.z)<0.010||abs(abs(atan2(h.z,h.x+0.015))-1.05)<0.03 ? 15 : 1);
        float3 b = h-float3(-0.36,0.105,0); b.xy = rot(b.xy,0.22); add(r, max(length(float2(b.x*0.95,b.z))-0.215, abs(b.y+0.9*b.z*b.z)-0.014)*0.8-0.004, 5); add(r, ell(h-float3(-0.015,0.382,0),float3(0.034,0.022,0.034)), 5);
    } else if (k == 5) {   // cowboy hat
        float3 e = q; e.y -= 0.42*q.z*q.z+0.01-0.30*q.x*q.x; add(r, max(length(q.xz/float2(1.22,1.0))-0.315, abs(e.y)-0.012)*0.62-0.006, 10); float c = rbox(q-float3(0,0.150,0),float3(0.165-0.14*max(q.y-0.05,0.0),0.155,0.140-0.16*max(q.y-0.05,0.0)),0.070); c = smin(c,9,0.01); c = max(c, -ell(q-float3(0,0.335,0),float3(0.19,0.062,0.052))); add(r, c*0.85, q.y<0.075 ? 24 : 10); add(r, length((q-float3(0.166,0.052,0))/float3(0.6,1,1))*0.7-0.026, 9);
    } else if (k == 6) {   // wizard hat, with a bent tip
        add(r, max(rr-0.300, abs(q.y-0.015*cos(a*3))-0.010)*0.85-0.008, 27); float3 b = q; b.x += 0.75*q.y*q.y; float w = 0.180*(1-saturate(q.y/0.50)); float d = max((length(b.xz)-w)*0.78, max(-q.y,q.y-0.49))-0.012;
        float2 g = float2(a*1.9+floor(q.y*7.5)*0.5,q.y*7.5); g = fract(g)-0.5; float sa = atan2(g.y,g.x); add(r, d, q.y>0.03&&q.y<0.085 ? 9 : q.y>0.11&&length(g)<0.24+0.10*cos(5*sa) ? 4 : 27);
    } else if (k == 7) {   // beanie
        float d = ell(h-float3(-0.020,0.055,0),float3(0.362,0.350,0.340)); d = max(d, 0.150-h.y); add(r, d*0.9-0.004+0.004*cos(atan2(h.z,h.x)*26), 3); float3 b = h-float3(-0.020,0.170,0); float2 t = float2(length(b.xz/float2(1.04,1.0))-0.325,b.y); add(r, (length(t/float2(0.8,1.15))-0.052)*0.8, fract(atan2(b.z,b.x)*4.8)<0.45 ? 23 : 15); add(r, length(h-float3(-0.020,0.440,0))-0.082-0.006*sin(h.x*60)*sin(h.y*60)*sin(h.z*60), 23);
    } else {               // headphones
        float3 b = h-float3(-0.03,0.01,0); add(r, max(length(float2(length(b.yz)-0.362,b.x))-0.028, -b.y-0.02), 2); float3 e = float3(b.x,b.y+0.01,abs(b.z)-0.345); add(r, cyl(e.xzy,0.100,0.026)-0.022, e.z>0.030&&length(e.xy)<0.062 ? 23 : 1); add(r, cyl(float3(e.x,e.z+0.045,e.y),0.090,0.010)-0.018, 2);
    }
    return r;
}
static float2 boot(U u, int i, float3 p) {
    const float G = FOOT; float3 f = loc(u,i,p)/G; f.y += 0.05-0.05/G; float2 r = float2(9,0); float d = smin(cap(f,float3(-0.012,0.0,0),float3(-0.020,0.145,0),0.080,0.088), ell(f-float3(0.075,-0.004,0),float3(0.155,0.058,0.092)), 0.05); d = max(d, f.y-0.165); d = max(d,-f.y-0.052); add(r, d*0.9*G, f.y>0.130 ? 23 : f.y<-0.030 ? 1 : 21); return r;
}
static void wear(thread float2& r, float2 d, float place) { if (d.x < r.x) r = d+float2(0,32*place); }
static float2 bootsOn(U u, float3 p, float2 r) {
    float3 b = bits(u,p,0); if (b.x < r.x) r = b.xy;
    if (u[35].x > 0.5 && !RIDES) { wear(r, boot(u,24,p), 6); wear(r, boot(u,28,p), 6);
#if defined(EEPY) || defined(ANIMAL)
        if (u[73].x != 0 || u[73].z != 0) { wear(r, boot(u,73,p), 6); wear(r, boot(u,77,p), 6); }
#endif
    }
    return r;
}
#if CAPED
// A cape: cloth hanging from a ring round the neck. 200-206: the line down the middle of it, w is how round it lies across; 207: its length, half its width at the neck and at the hem, how deep the folds are;
// 208: the middle of the body it lies on, 209: that body's size, w is where the ripples are; 210: a ball round it all; 211: the ring, and how big it is; 212: the way the ring faces
static float2 cape(U u, float3 p, thread float& skin) {
    float far = length(p-u[210].xyz)-u[210].w; if (far > 0.12) return float2(far,1);
    float best = 1e9, s = 0; float3 c = 0, t = 0;
    for (int j=1;j<6;j++) {      // smooth pieces of curve from the middle of one stretch to the middle of the next
        float3 A = j == 1 ? u[200].xyz : 0.5*(u[199+j].xyz+u[200+j].xyz), B = u[200+j].xyz, C = j == 5 ? u[206].xyz : 0.5*(u[200+j].xyz+u[201+j].xyz), d = C-A;
        if (length(p-B)-u[207].x/6-0.01 > sqrt(best)) continue;      // too far to be the nearest
        float k = saturate(dot(p-A,d)/max(dot(d,d),1e-5)); float3 at, v;
        for (int i=0;i<3;i++) { at = mix(mix(A,B,k),mix(B,C,k),k); v = 2*mix(B-A,C-B,k); if (i < 2) k = saturate(k+dot(p-at,v)/max(dot(v,v),1e-5)); }
        float e = dot(p-at,p-at); if (e < best) { best = e; s = (j-1+k)/5; c = at; t = v; }
    }
    t = normalize(t); float3 z = normalize(u[6].xyz-t*dot(u[6].xyz,t)), n = cross(t,z), q = p-c;
    float R = mix(mix(u[200].w,u[203].w,saturate(s*2)),u[206].w,saturate(s*2-1)), v = dot(q,z), h = dot(q,n)+R, a = atan2(v,h), across = a*R, along = dot(q,t);
    float wide = mix(u[207].y,u[207].z,smoothstep(0.0,0.75,s)), deep = u[207].w*smoothstep(0.05,0.9,s);
    float fold = deep*(sin(across*15+0.6)+0.4*sin(across*8-s*3+u[209].w*0.6))+deep*0.7*sin(s*7+a*1.2-u[209].w);
    float3 b = p-u[208].xyz; b = float3(dot(b,u[4].xyz),dot(b,u[5].xyz),dot(b,u[6].xyz));
    float sheet = smin(length(float2(v,h))-R, ell(b,u[209].xyz), 0.07)-fold-deep*0.8, rim = max(abs(across)-wide, s > 0.5 ? along+(s-1)*u[207].x : -along-s*u[207].x);      // where the body would come through, it lies on the body
#ifdef ANIMAL
    const float ends = TAILED ? 0.86 : 1.00, high = CHILI ? 0.30 : 0.035, top = FOUR || SWIMS ? 0.50 : 0.05;      // a tail may come out over it
#elif defined(FROG)
    const float ends = 1.00, high = 0.02, top = 0.02;      // his head hangs right over it
#else
    const float ends = 1.00, high = 0.035, top = 0.50;
#endif
    float cut = max(max(rim+0.012,min((s-ends)*u[207].x,0.13-abs(across))), max(max(-sheet-0.020,sheet-mix(high,top,smoothstep(0.22,0.50,s))),(0.02-s)*u[207].x));      // tufts and tail tips stay under it
#ifdef ANIMAL
    if (CHILI) { float3 w = plume(u,p); if (w.y > 0.6) cut = max(cut, 0.085-w.x); }      // their big tails stand up through it
#endif
    skin = max(skin, -cut);
    float2 r = float2(max(abs(sheet)-0.013, rim)*0.68, max(abs(across)-wide, s > 0.5 ? along+(s-1)*u[207].x : -1.0) > -0.040 ? 9 : 1);
    q = p-u[211].xyz; float y = dot(q,u[212].xyz); add(r, length(float2(length(q-u[212].xyz*y)-u[211].w,y))-0.038, 9);
    return r;
}
#endif
// `skin` is the distance to the feathers
static float2 extras(U u, float3 p, thread float& skin) {
    float2 r = float2(9,0); float3 h = loc(u,8,p); int k = int(u[34].x+0.5);
#ifdef FROG
    // Hats sit across the tops of both eyes, and glasses are as big as the eyes are
    if (k > 0) { bool snug = k == 4 || k == 7; float2 t = hat((h-float3(0.11,snug ? 0.43 : 0.375,0))/float3(1.38,1.38,snug ? 1.72 : 1.38),k); wear(r, float2(t.x*1.38,t.y), 0); }
    if (u[34].y > 0.5) { float s = abs(eyes(u,p))-0.024; float3 e = float3(h.xy,abs(h.z))-float3(0.10,0.425,0.275);
        float d = max(max(length(e.yz/float2(0.92,1.0))-0.205, -e.x), s); d = min(d, max(abs(h.y-0.47)-0.017, max(s,-0.10-h.x))); wear(r, float2(d*0.85, length(e.yz-float2(0.065,-0.06))<0.045 && e.x>0 ? 6 : 2), 1); }
#else
#ifdef ANIMAL
    const bool fruit = FRUIT; const float HS = fruit ? u[15].w : u[182].w; const float3 bare = h; h = (h-(fruit ? float3(u[185].xy,0) : float3(0)))/HS;
#else
    const float HS = 1;
#endif
    if (k > 0) { float3 at = h;
#ifdef ANIMAL
        if (CHILI) at.y -= 0.050;      // on top of his curls
        if (DAISY) at.y -= 0.022;      // on top of the fur
#endif
        float2 t = hat(at,k); wear(r, float2(t.x*HS,t.y), 0); }
#ifdef ANIMAL
    if (u[34].y > 0.5 && fruit) {      // glasses that follow the peel
        float s = abs(skin-0.012)-0.016; float2 e = float2(bare.y-u[185].z, abs(bare.z)-u[185].w); float d = max(max(length(e/float2(0.88,1.0))-u[183].y, -bare.x), s); d = min(d, max(abs(bare.y-u[185].z-0.02)-0.013, max(s,-0.05-bare.x))); wear(r, float2(d*0.8, length(e-float2(0.035,-0.03))<0.030 && bare.x>0 ? 6 : 2), 1);
    } else
#endif
#ifdef ANIMAL
    if (DAISY) h /= float3(1.05,1.09,1.18); if (CHILI) h /= float3(1.10,1.10,1.06);
#endif
    if (u[34].y > 0.5) { float s = abs(ell(h,float3(0.345,0.318,0.315)))-0.022; float3 e = float3(h.xy,abs(h.z))-float3(0.215,0.010,0.245);
#ifdef ANIMAL
        if (PUNKIN) e = float3(h.xy,abs(h.z))-float3(0.290,0.010,0.158);      // Punkin's eyes are closer together
        else if (DAISY) e = float3(h.xy,abs(h.z))-float3(0.285,0.018,0.190);
        else if (CHILI) e = float3(h.xy,abs(h.z))-float3(0.232,0.036,0.170);
        else if (REXIE) e = float3(h.xy,abs(h.z))-float3(0.245,0.010,0.212);
#endif
        float d = max((length(e/float3(1,0.86,1))-0.135)*0.86, s); float az = atan2(abs(h.z),h.x);
        if (az < 1.75) d = min(d, max(abs(h.y-0.035)-0.013, s)); wear(r, float2(d*HS, length(e-float3(0.02,0.035,0))<0.036 && az>0.5 ? 6 : 2), 1); }
#endif
    float NG = 1, BX = 0;
#ifdef ANIMAL
    if (fruit) { NG = u[13].w; BX = u[14].w; } else if (DAISY) NG = u[13].w; else if (REXIE) NG = 1.15;      // round all of Daisy; Rexie's hoodie is thick round the neck
#endif
    k = int(u[34].z+0.5); float2 r0 = r;
#ifdef MESH
    NG = 0.86;
#endif
    if (NG != 1) r = float2(9,0);
    if (k > 0) { float3 a = normalize(u[15].xyz-u[13].xyz), q = p-mix(u[14].xyz,u[15].xyz,0.12);
#ifdef MESH
        a = normalize(a+u[5].xyz*0.8); q = p-mix(u[13].xyz,u[15].xyz,0.30); NG = 0.86;      // where his collar is
#endif
        q /= NG; float y = dot(q,a); float2 t = float2(length(q-a*y)-NECK, y);
        if (k == 1) { float d = length(t)-0.062; d = smin(d, cap(float3(q.xy,abs(q.z)),float3(0.06,-0.03,0.20),float3(0.0,SCARF,0.32),0.05,0.062), 0.03); wear(r, float2(d,1), 2); }
        else { wear(r, float2(length(t)-0.026,2), 2); float3 b = float3(q.x-NECK-0.05,q.y+0.005,abs(q.z)); float2 dots = fract(float2(b.z,b.y)*15)-0.5; wear(r, float2(rbox(b-float3(0,0,0.088),float3(0.030,0.022+0.52*b.z,0.082),0.020)*0.72, length(dots)<0.22 ? 23 : 1), 2); wear(r, float2(rbox(b,float3(0.042,0.040,0.034),0.022),1), 2); } }
    if (NG != 1) { r.x *= NG; if (r0.x < r.x) r = r0; }
    k = int(u[34].w+0.5);
#if CAPED
    if (k == 2) { float2 c = cape(u,p,skin); wear(r, c, 3); }
#endif
    if (k > 0 && k != 2) { float3 b = loc(u,4,p); b.y /= u[12].w; b.x -= BACK; b.x += BX;
#ifdef ANIMAL
        if (DAISY) b.y -= 0.135*u[182].w/1.35;
#endif
#ifdef FROG
        // It sits upright, so things on its back hang behind it, under the overhang of the head
        b.xy = k == 1 ? float2(b.y-0.17,-b.x-0.01) : b.xy;
        if (k == 3) b = (h-float3(-0.33,-0.02,0))/1.55+float3(-0.18,0.27,0);      // wings, big enough to carry the head they are on
#endif
#ifdef MESH
        b.xy += float2(-0.10,0.085);      // his back is a little lower
#endif
        if (k == 1) { float3 q = b-float3(-0.20,0.36,0); q.xy = rot(q.xy,-0.15); float3 e = abs(q)-float3(0.10,0.12,0.13); wear(r, float2(length(max(e,0.0))+min(max(e.x,max(e.y,e.z)),0.0)-0.045, abs(q.x)<0.075&&q.y<0.03&&q.y>-0.09 ? 4 : 5), 3); }
        else { float3 q = float3(b.xy,abs(b.z))-float3(-0.18,0.27,0.10); float flap = 0.72+0.10*sin(u[35].w*3.2); float2 o = float2(0.74*q.z-0.67*q.x, 0.74*q.x+0.67*q.z); float2 e = rot(float2(o.x,q.y),flap); float t = o.y;   // angel wings, up and out
            float d = ell(float3(e.x-0.20,e.y-0.02,t),float3(0.235,0.115,0.040)); d = smin(d, ell(float3(e.x-0.36,e.y+0.015,t),float3(0.180,0.062,0.032)),0.02); d = smin(d, ell(float3(e.x-0.27,e.y+0.105,t),float3(0.165,0.060,0.032)),0.02); d = smin(d, ell(float3(e.x-0.17,e.y+0.175,t),float3(0.120,0.052,0.030)),0.02); wear(r, float2(d*WINGS, e.y<-0.035-0.12*e.x ? 14 : 23), 3); } }
    return bootsOn(u,p,r);
}
#ifdef ANIMAL
\(animalParts)
#elif defined(BARE)
\(bareParts)
#elif defined(EEPY)
\(eepyParts)
#elif defined(FROG)
\(frogParts)
#else
struct Parts { float f, w, ub, lb, l, x; float xc; };
static Parts parts(U u, float3 p) {
    Parts a; a.f = feathers(u,p); a.w = min(wing(u,16,p),wing(u,20,p)); a.ub = upperBeak(u,p); a.lb = lowerBeak(u,p);
    a.l = min(leg(u,24,32,p),leg(u,28,33,p)); if (RIDES) a.l = 9;
    float2 e = extras(u,p,a.f); wear(e, held(u,p), 4); wear(e, vehicle(u,p), 5); a.x = e.x; a.xc = e.y; return a;
}
#endif
static float all(Parts a) { return min(min(min(a.f,a.w),min(a.ub,a.lb)),min(a.l,a.x)); }
// One copy, called from everywhere: pasted in at every use, it would be too much code for the GPU to keep at hand
__attribute__((noinline)) static float map(U u, float3 p) { return all(parts(u,p)); }

// Colours of everything worn, held or driven
static float3 things(U u, Parts a, float3 n, float3 rz, float view) {
        const float3 cs[31] = { float3(0), float3(0.90,0.22,0.28), float3(0.17,0.14,0.21), float3(1.0,0.52,0.70), float3(1.0,0.82,0.32), float3(0.36,0.58,0.96), float3(0.62,0.62,0.76),
            float3(0.80,0.85,0.95), float3(0.33,0.31,0.43), float3(1.0,0.76,0.28), float3(0.66,0.38,0.24), float3(0.9,0.2,0.2), float3(0.47,0.66,0.38), float3(0.23,0.19,0.28), float3(0.70,0.90,0.98), float3(1.0,0.93,0.80), float3(1.0,0.90,0.52), float3(1.0,0.93,0.80),
            float3(0.29,0.29,0.33), float3(0.10,0.10,0.13), float3(0.56,0.60,0.66), float3(1.0,0.80,0.12), float3(0.60,0.50,0.92),
            float3(0.98,0.97,1.0), float3(0.45,0.27,0.20), float3(0.36,0.78,0.44), float3(0.45,0.95,1.0), float3(0.46,0.33,0.80), float3(0.20,0.27,0.48), float3(0.93,0.74,0.47), float3(0.96,0.60,0.26) };
        if (a.xc > 999) { float4 t = u[int(a.xc+0.5)-1000]; if (t.w > 0.5 && t.w < 1.5) return mix(t.xyz,float3(1),0.45*view*view);
            float3 c = t.xyz*(0.70+0.38*smoothstep(-0.7,0.8,upright(u,n).y+0.4*view)); if (t.w < 0.5) c += 0.22*pow(saturate(dot(n,normalize(rz+float3(0,1.1,0)))),40.0); return c; }
        int id = int(a.xc+0.5), tint = id%32; float3 base = cs[tint]; for (int i=0;i<4;i++) { float4 k = u[41+(id/32)*4+i]; if (int(k.w+0.5) == tint) base = k.xyz; }
        if (tint == 26) return mix(base,float3(1),0.75*view*view);   // glows
        float3 c = base*(0.70+0.38*smoothstep(-0.7,0.8,upright(u,n).y+0.4*view)); c += 0.25*pow(saturate(dot(n,normalize(rz+float3(0,1.1,0)))),40.0);
        return c;
}
#ifdef ANIMAL
\(animalShade)
#elif defined(BARE)
\(bareShade)
#elif defined(EEPY)
\(eepyShade)
#elif defined(FROG)
\(frogShade)
#else
constant float3 PLUM = float3(0.42,0.15,0.36), SOFT = float3(0.60,0.36,0.62);
static float3 feather(float3 n, float light) {
    float3 cream = float3(1.0,0.972,0.905), lilac = float3(0.675,0.62,0.885);
    return mix(lilac, cream, smoothstep(-0.72,0.98,n.y*0.92+light));
}
static float4 shade(U u, float3 p, float3 rz) {
    Parts a = parts(u,p); float d = all(a); float2 e = float2(0.0012,-0.0012);
    float3 n = normalize(e.xyy*map(u,p+e.xyy)+e.yyx*map(u,p+e.yyx)+e.yxy*map(u,p+e.yxy)+e.xxx*map(u,p+e.xxx));
    float view = saturate(dot(n,rz)); float3 c; const float W = 0.0125;
    if (a.f <= d+1e-4) {
        c = feather(upright(u,n), 0.22*view-0.02);
        float3 h = loc(u,8,p); float inHead = 1-smoothstep(0.0,0.03,ell(h,HR));
        float3 s = normalize(h/HR); float az = atan2(abs(s.z),s.x), el = asin(clamp(s.y,-1.0,1.0));
        float bl = length(float2((az-1.43)/0.46,(el+0.27)/0.34)); c = mix(c, float3(1.0,0.70,0.735), inHead*0.92*(1-smoothstep(0.30,1.05,bl)));
        float2 q = float2(-(az-0.88),el-0.03); float open = u[12].y; const float rx = 0.205, ry = 0.255;
        if (inHead > 0.5) {
            if (open > 0.22) {
                float k = length(q/float2(rx,ry*open)); 
                float3 iris = mix(float3(0.24,0.06,0.13), float3(0.33,0.13,0.13), smoothstep(0.05,-0.2,q.y)*smoothstep(1.0,0.4,k));
                c = mix(c, iris, 1-smoothstep(0.96,1.02,k));
                c = mix(c, float3(1), (1-smoothstep(0.85,1.05,length((q-float2(0.040,0.11*open))/float2(0.050,0.062*open)))));
            } else {
                float y = u[12].z*(q.x*q.x/rx-rx*0.45)*0.95; float k = abs(q.y-y);
                c = mix(c, float3(0.24,0.06,0.13), (1-smoothstep(0.034,0.044,k))*(1-smoothstep(rx*0.95,rx*1.05,abs(q.x))));
            }
        }
        // The tail is tinted so it stands out from behind
        float3 b = loc(u,4,p); c = mix(c, float3(0.80,0.755,0.93), 0.55*smoothstep(-0.40,-0.56,b.x)*(1-inHead));
        if (a.ub < W*0.8 || a.lb < W*0.8) c = float3(0.80,0.33,0.10); else if (a.w < W) c = SOFT;
        else if (a.l < W || a.x < W) c = PLUM;
    } else if (a.w <= d+1e-4) { c = feather(upright(u,n), 0.30*view+0.02); if (a.x < W) c = PLUM; }
    else if (a.ub <= d+1e-4 || a.lb <= d+1e-4) {
        bool up = a.ub <= a.lb; float3 o = mix(float3(0.93,0.37,0.08), float3(1.0,0.63,0.20), smoothstep(-0.7,0.75,upright(u,n).y+0.25*view));
        c = up ? o : o*float3(0.93,0.78,0.7);
        float3 h = loc(u,8,p); 
        if ((up && n.y < -0.35 || !up && n.y > 0.3) && u[12].x > 0.12) c = float3(0.72,0.17,0.10);
        if (abs(a.ub-a.lb) < 0.012) c = float3(0.70,0.17,0.10);
        if (length((float2(h.x,h.y)-float2(0.352,-0.045))/float2(0.016,0.009)) < 1 && up) c = float3(0.83,0.30,0.08);
    } else if (a.l <= d+1e-4) { c = mix(float3(0.86,0.30,0.10), float3(1.0,0.56,0.17), smoothstep(-0.5,0.7,upright(u,n).y+0.35*view)); if (a.f < W) c = PLUM; }
    else {
        c = things(u,a,n,rz,view);
    }
    return float4(saturate(c),1);
}
#endif
#ifdef FROG
constant float OUTSIDE = 0.0215;
#else
#if defined(ANIMAL) && (KIND == 8 || KIND == 9)
constant float OUTSIDE = 0.0105;      // fur has a finer, softer edge
#else
constant float OUTSIDE = 0.0165;
#endif
#endif
// Under the water line only a hint shows through
static float4 wet(U u, float4 c, float3 p) { float w = u[35].z; return w < 0.02 ? c : c*mix(1.0, 0.16, w*(1-smoothstep(0.125,0.155,p.y))); }
// `start` is how far in it is safe to begin, and afterwards how far in something first comes near
#ifdef ANIMAL
// The line round the doodles is a dark shade of their own coat, and as dark as any round their things
static float3 edge(U u, float3 p, float d) { Parts a = parts(u,p); return a.x < a.f ? float3(0.17,0.10,0.11) : (MEEPSO ? dye(u,2)*float3(0.56,0.56,0.62) : dye(u,2)*0.42); }
#endif
#ifdef MESH
#define BEHIND float4 there, float away,
#define THERE there
#else
#define BEHIND
#define THERE float4(0)
#endif
static float4 ray(U u, float2 s, BEHIND thread float& low, thread float& start) {
    float3 rz = u[2].xyz, p0 = u[0].xyz*s.x + u[1].xyz*s.y + rz*2.4, p = p0; float3 pl = p0; float t = start, prev = 9; bool clear = true; bool line = false; const float OUT = OUTSIDE;
    for (int i=0;i<72;i++) {
        p = p0-rz*t; float d = map(u,p); if (clear) { if (d < 0.10) clear = false; start = t; }
        // A near miss is an edge: dark against the desktop, softer in front of the goose itself
        if (d < 0.0012) { if (!line) return wet(u,shade(u,p,rz),p); Parts a = parts(u,p);
            if (CAPED && a.x < 0.002 && int(a.xc)/32 == 3) { Parts b = parts(u,pl); if (b.x <= all(b)+1e-4 && int(b.xc)/32 == 3) return wet(u,shade(u,p,rz),p); }      // the folds of a cape are shaded, not outlined
#ifdef ANIMAL
            if ((DAISY || CHILI) && a.f < 0.002 && length(pl-p) < 0.16) { Parts b = parts(u,pl); if (b.f <= all(b)+1e-4) return wet(u,shade(u,p,rz),p); }      // nor between Daisy's own tufts, or Chili's curls
            if (STRAWBERRY && a.f < 0.002) { Parts b = parts(u,pl); if (b.f <= all(b)+1e-4) return wet(u,shade(u,p,rz),p); }      // Strawberry Cat shades his own folds
            if (earHole(u,p) < 0.006 && a.f < 0.002) return wet(u,shade(u,p,rz),p);      // no lines in the hollow of Punkin's ears
#endif
#if defined(ANIMAL) && !defined(MESH)
            if (CHILI) return wet(u,float4(edge(u,pl,d),1),pl);
#endif
            return wet(u,float4(a.f<0.002||a.w<0.002 ? SOFT : PLUM,1),pl); }
        if (prev < OUT && d > prev && !line) { line = true; pl = p;
#ifdef ANIMAL
            if (PUNKIN) { float3 h = loc(u,8,p)/u[182].w; if (h.x > 0.20 && abs(h.z) > 0.13 && h.y < -0.03 && h.y > -0.30) { Parts a = parts(u,p); if (a.x <= all(a)+1e-4 && u[34].y < 0.5) line = false; } }      // no outline round white whiskers
#endif
        }
        low = min(low,d);
        prev = d; t += max(d*0.9,0.004); if (t > 4.8) break;
#ifdef MESH
        if (t > away) break;
#endif
    }
#if defined(ANIMAL) && !defined(MESH)
    if (CHILI && line) return wet(u,float4(edge(u,pl,0),1),pl);
#endif
    return line ? wet(u,float4(PLUM,1),pl) : THERE;
}
#ifdef MESH
fragment float4 fs(V in [[stage_in]], U u [[buffer(0)]], texture2d<float> model [[texture(0)]], texture2d<float> far [[texture(1)]]) {
#else
fragment float4 fs(V in [[stage_in]], U u [[buffer(0)]]) {
#endif
    float px = u[3].x/u[3].z; float2 s = float2((in.uv.x-0.5)*u[3].x+u[3].w, u[3].y+in.uv.y*u[3].x); 
    // Soft shadow on the ground, fainter and smaller as the goose rises
    float3 o = u[0].xyz*s.x + u[1].xyz*s.y, g = o - u[2].xyz*(o.y/u[2].y); float up = saturate(u[35].y);
    float sh = 0.30*(1-u[35].z)*(1-u[2].w)*(1-0.45*up)*(1-smoothstep(0.35,1.0,length((g.xz-u[7].xz-float2(0.02,0))/(mix(SHADOW,float2(0.92,0.60),u[40].y)*(1-0.2*up)))));
#ifdef BARE
    sh = 0;
#endif
    float4 shadow = float4(float3(0.16,0.09,0.22)*sh, sh);
#ifdef MESH
    // The model was drawn twice as fine: four dots of it to a pixel. Where one of his things is near, each is looked at again
    uint2 at = uint2(in.pos.xy)*2; float low = 9, start = 0; float4 c = 0, d[4]; float t[4], last = 0;
    for (int i=0;i<4;i++) { uint2 a = at+uint2(i&1,1-(i>>1)); d[i] = model.read(a); t[i] = far.read(a).x; c += d[i]; last = max(last,t[i]); }
    for (int i=0;i<5;i++) {
        float k = start; float4 r = ray(u, i == 0 ? s : s+(float2((i-1)&1,(i-1)>>1)-0.5)*0.5*px, i == 0 ? float4(0) : d[i-1], i == 0 ? last : t[i-1], low, k);
        if (i == 0) { start = k; if (low > OUTSIDE+px && r.w == 0) break; c = 0; continue; }
        c += r;
    }
#else
    // The first look covers a pixel in the middle of one color. Where that changes, four more smooth the edge, starting from where the first came near.
    // All from one place: tracing is a lot of code, and the GPU slows down when it is there twice
    float low = 9, start = 0; float4 c = 0, mid = 0, change = 0;
    for (int i=0;i<5;i++) {
        float k = start; float4 r = ray(u, i == 0 ? s : s+(float2((i-1)&1,(i-1)>>1)-0.5)*0.5*px, low, k);
        if (i == 0) { mid = r; start = k; change = fwidth(r); if (low > OUTSIDE+px && r.w == 0) return shadow; continue; }      // nothing near this pixel
        c += r; if (i == 1) { change = max(change,abs(r-mid)); if (max(max(change.x,change.y),max(change.z,change.w)) < SMOOTH) { c = (c+mid)*2; break; } }
    }
#endif
    c *= 0.25;
    return c + shadow*(1-c.a);
}
"""
