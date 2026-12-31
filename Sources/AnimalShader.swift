/// The thirty animals. One body on two legs or four, shaped, colored and given ears, noses and markings by the lists in Animals.swift.
/// Extra slots in `u`: 182 head radii, how big things for the head are | 183 eye: round, up, width, height | 184 mouth: up, forward, width, kind
/// 185 body radii, neck melt | 186 leg thickness, foot color, sock height, arm color | 187 arm kind, tail (1 yes), its second color, stripes | 188 coat | 189 blush, how much | 190 eye color | 191 tail color starts at, 1 if it swims and has no legs, 1 for a rabbit's long back feet or 2 for a deep chest, how it stands | 192 to 199 knee and heel (elbow and wrist) of each leg, with how thick they are
/// On four legs the rest is laid out as for Eepysaurus.
let animalShape = """
// Each kind of animal is compiled by itself, so that none is slowed down by what only the others have. GooseRig.Kind has the same numbers
#define PUNKIN (KIND == 1)
#define REXIE (KIND == 2)
#define DAISY (KIND == 3)
#define STRAWBERRY (KIND == 5)
#define FRUIT (KIND == 4 || KIND == 5)
#define SWIMS (KIND == 7)
#define CHILI (KIND == 8 || KIND == 9)      // both doodles
#define MEEPSO (KIND == 9)
// STANCE is how it stands (Animal.Stance), and TAILED is 1 if it has a tail
#define FOUR (KIND == 0 || KIND == 1 || KIND == 3 || CHILI || SWIMS && u[92].x > 0.05)
#define HR u[182].xyz
// Hip or shoulder, knee or elbow, heel or wrist, foot: `j` is where the two in the middle are
static float limb(U u, int i, int hip, int j, float3 p) {
    float3 a = u[hip].xyz, k = u[j].xyz, h = u[j+1].xyz, o = u[i+3].xyz; float far = length(p-0.5*(a+o))-0.42; if (far > 0.30) return far;
    float3 f = loc(u,i,p); int S = STANCE; float T = u[186].x;
    float d = cap(p,a,k,u[hip].w,u[j].w); d = smin(d, cap(p,k,h,u[j].w,u[j+1].w), 0.035); d = smin(d, cap(p,h,o+u[i+1].xyz*0.015,u[j+1].w,u[j+1].w*1.04), 0.025);
    if (S == 2) d = smin(d, cap(f,float3(0.004,0.030,0),float3(0.020,-0.030,0),0.050*T,0.068*T), 0.015);
    else if (S == 3) d = smin(d, cap(f,float3(0.0,0.03,0),float3(0.012,-0.02,0),0.112*T,0.122*T), 0.02);
    else if (S == 4) {      // four long fingers, spread
        d = smin(d, ell(f-float3(0.015,-0.022,0),float3(0.055,0.030,0.050)), 0.025);
        for (int n=0;n<4;n++) { float a = (n-1.5)*0.52; d = smin(d, cap(f,float3(0.02,-0.028,0),float3(0.02+0.125*cos(a),-0.032,0.125*sin(a)),0.022,0.020), 0.014); }
    } else if (S == 5) {      // a flat stout foot with three claws
        d = smin(d, ell(f-float3(0.030,-0.004,0),float3(0.105,0.058,0.098)*T), 0.035);
        for (int n=-1;n<2;n++) { float a = n*0.60; d = smin(d, cap(f,float3(0.03+0.08*cos(a),-0.026,0.08*sin(a)),float3(0.03+0.125*cos(a),-0.034,0.125*sin(a)),0.026,0.012), 0.010); }
    } else if (i > 32 && u[191].z > 0.5 && u[191].z < 1.5) d = smin(d, ell(f-float3(0.070,0.002,0),float3(0.175,0.064,0.074)), 0.035);
    else { float L = S == 0 ? 0.100 : 0.118; d = smin(d, ell(f-float3(L*0.36,0.002,0),float3(L,0.064,0.080)*T), 0.030); }
    return -smin(-d, f.y+0.05, 0.030);
}
static float limbs(U u, float3 p, float k, float d) {
    if (!FOUR || SWIMS) return d;
    if (RIDES) return u[92].z > 0.5 ? smin(d,limb(u,24,32,192,p),k) : d;
    return smin(smin(smin(smin(d,limb(u,24,32,192,p),k),limb(u,28,33,194,p),k),limb(u,73,81,196,p),k),limb(u,77,82,198,p),k);
}
// How far, and how far along (0 to 8)
static float2 tail(U u, float3 p) {
    float far = length(p-u[87].xyz)-0.55; if (far > 0.30) return float2(far,0);
    float best = 99, t = 0; for (int i=0;i<8;i++) { float3 a = u[83+i].xyz, d = u[84+i].xyz-a, q = p-a; float h = saturate(dot(q,d)/dot(d,d)), l = length_squared(q-d*h); if (l < best) { best = l; t = i+h; } }
    int i = clamp(int(t+0.5),1,7); float f = t-i+0.5; float4 a = u[82+i], b = u[83+i], e = u[84+i], c = 0.5*(1-f)*(1-f)*a+(0.5+f*(1-f))*b+0.5*f*f*e;
    float3 v = (f-1)*a.xyz+(1-2*f)*b.xyz+f*e.xyz; t = clamp(t-dot(c.xyz-p,v)/max(dot(v,v),1e-5),0.0,8.0);
    i = clamp(int(t+0.5),1,7); f = t-i+0.5; a = u[82+i]; b = u[83+i]; e = u[84+i]; c = 0.5*(1-f)*(1-f)*a+(0.5+f*(1-f))*b+0.5*f*f*e;
    return float2((length(p-c.xyz)-c.w)*(0.95-0.35*u[92].w), t);
}
// Where on its skin a swimmer's spots are: how far along its spine from the nose, how far round it (0 on top), and how far from the spine.
// Head, body and each bit of tail say where this would be if it lay straight, and only near a joint do they share. So there is one skin, and its spots neither slide over each other nor stretch
static void joins(thread float4& sum, float3 at, float off, float R) { float w = exp(-38*max(off-R*R,-0.03))+1e-12; sum += float4(at,1)*w; }      // a tail that swings close to the head is still not part of it
static float3 pelt(U u, float3 p) {
    float3 h = loc(u,8,p), b = loc(u,4,p); float4 sum = 0;
    joins(sum, float3(0.62-h.x,h.y+0.05,h.z), length_squared(h-float3(clamp(h.x,-0.10,0.62),0,0)), 0.40);
    joins(sum, float3(1.06-b.x,b.yz), length_squared(b-float3(clamp(b.x,-0.40,0.26),0,0)), 0.33);
    for (int i=0;i<4;i++) {
        float3 a = u[83+i*2].xyz, d = u[85+i*2].xyz-a, q = p-a; float len = length(d), k = dot(q,d)/(len*len), on = saturate(k); d /= len;
        float3 side = normalize(cross(u[5].xyz,d)), up = cross(d,side); joins(sum, float3(1.485+0.163*(i+k),dot(q,up)+0.05*(1-0.25*(i+on)),dot(q,side)), length_squared(q-d*len*on), mix(0.24,0.065,0.25*(i+on)));
    }
    float3 k = sum.xyz/sum.w; return float3(k.x, atan2(k.z,k.y), length(k.yz));
}
// Whole spots in staggered rings, fewer and smaller towards the tail; on the head only above the eyes
// Each is measured across the skin as it is now, so it stays round where the skin stretches or bunches up
static float freckle(U u, float3 p, float3 n3) {
    float g = u[187].w; float3 k = pelt(u,p); float row = floor(k.x/g), mid = (row+0.5)*g, R = mid < 0.62 ? 0.40*sqrt(saturate((mid-0.16)/0.46)) : mix(0.36,0.065,smoothstep(0.80,2.05,mid));
    float n = max(round(6.2832*R/(g*1.02)),2.0), odd = 0.5*fmod(row,2.0), cell = round(k.y/6.2832*n-odd), h = fract(sin(cell*7.13+row*3.71)*437.5), at = (cell+odd)/n*6.2832;
    bool head = mid < 0.70; if (mid > 2.10 || abs(at) > (head ? 1.15 : 1.75) || head && (g > 0.17 || mid < 0.33)) return 0;
    float r = g*(0.20+0.12*h)*(0.55+0.45*saturate(R/0.28)); float2 off = float2(k.x-mid-(h-0.5)*0.25*g,(k.y-at)*k.z); if (length(off) > 0.9*g) return 0;
    float3 t1 = normalize(cross(n3,abs(n3.y) < 0.8 ? float3(0,1,0) : float3(1,0,0))), t2 = cross(n3,t1), k1 = pelt(u,p+0.01*t1)-k, k2 = pelt(u,p+0.01*t2)-k; k1.y *= k.z; k2.y *= k.z;
    float turn = k1.x*k2.y-k2.x*k1.y; float even = smoothstep(0.20,0.55,abs(turn)*1e4); turn = (turn < 0 ? -1 : 1)*max(abs(turn),1e-5); r *= even; return even*(1-smoothstep(r-0.004,r+0.004,0.01*length(float2(k2.y*off.x-k2.x*off.y,k1.x*off.y-k1.y*off.x)/turn)));
}
static float3 dye(U u, float i) { return u[int(u[94].y)+int(i+0.5)].xyz; }
static float hash(float2 p) { return fract(sin(dot(p,float2(41.3,289.1)))*45758.5); }
static float noise(float2 p) { float2 i = floor(p), f = fract(p); f = f*f*(3-2*f); return mix(mix(hash(i),hash(i+float2(1,0)),f.x),mix(hash(i+float2(0,1)),hash(i+1),f.x),f.y); }
// Banana Cat's peel: thickness (squared) and how far forward its middle is, at eleven heights from the bottom to the stem, taken from the picture he was made from
constant float PEEL[11] = {0.0,0.0412,0.0686,0.0773,0.0900,0.1037,0.1089,0.0999,0.0824,0.0440,0.0060}, BEND[11] = {0.045,0.018,0.0,-0.030,-0.012,0.010,0.036,0.040,0.052,0.092,0.130};
static float2 peel(float y) {
    float t = clamp((y+0.36)/0.144,0.0,10.0); int i = min(int(t),9), a = max(i-1,0), e = min(i+2,10); float f = t-i, f2 = f*f, f3 = f2*f;
    float4 w = 0.5*float4(-f3+2*f2-f, 3*f3-5*f2+2, -3*f3+4*f2+f, f3-f2); return float2(max(dot(w,float4(PEEL[a],PEEL[i],PEEL[i+1],PEEL[e])),0.0), dot(w,float4(BEND[a],BEND[i],BEND[i+1],BEND[e])));
}
static float banana(U u, float3 p) {
    float3 b = loc(u,4,p); float sq = u[12].w, far = length(b-float3(0.05,0.48,0))-0.96; if (far > 0.25) return far; b.y /= sq;
    float top = u[184].w > 3.5 ? 0.93 : 1.08, y = clamp(b.y,-0.355,top), dy = b.y-y; float2 k = peel(y), k2 = peel(y+0.01);
    if (top < 1.0) { float s = saturate((0.94-y)/0.20), s2 = saturate((0.93-y)/0.20); k.x *= s*(2-s); k2.x *= s2*(2-s2); }      // rounded off under a hat
    float R = sqrt(k.x), slope = (sqrt(k2.x)-R)*100; float2 q = float2(b.x-k.y,b.z); float r = length(q), a = atan2(q.y,q.x);
    float face = smoothstep(0.16,0.26,b.y)*(1-smoothstep(0.70,0.80,b.y))*smoothstep(-0.2,0.5,cos(a));
    R *= 1+0.030*(1-face)*(pow(abs(cos(2.5*a)),3.0)-0.4);      // the five edges of a banana
    float d = (r-R)/sqrt(1+min(slope*slope,60.0)); if (abs(dy) > 0) d = length(float2(max(r-R,0.0),dy));
    if (top > 1.0) { d = smin(d, cap(b,float3(0.120,1.00,0),float3(0.165,1.17,0),0.066,0.050), 0.05); d = smin(d, cap(b,float3(0.165,1.17,0),float3(0.215,1.31,0),0.050,0.064), 0.03); d = max(d, dot(b-float3(0.222,1.335,0),float3(0.32,0.947,0))); }
    return d*0.80*min(sq,1.0);
}
// His peel, with its bruises, and the kitten looking out of it
static float3 bananaSkin(U u, float3 p, bool front) {
    float3 PLUM = float3(0.17,0.09,0.09), b = loc(u,4,p); b.y /= u[12].w; float2 k = peel(clamp(b.y,-0.355,1.08)); float R = sqrt(k.x), a = atan2(b.z,b.x-k.y), w = a*0.33;
    float3 yellow = u[188].xyz, brown = dye(u,5), c = yellow; float grain = noise(float2(w*26,b.y*5)), mottle = noise(float2(w*9+3,b.y*8));
    c = mix(c, yellow*float3(0.84,0.86,0.55), 0.55*smoothstep(0.55,0.95,mottle)); c = mix(c, min(yellow*1.10+0.05,1.0), 0.6*smoothstep(0.35,0.9,abs(sin(2.5*a)))*smoothstep(0.2,0.7,grain));
    c = mix(c, yellow*float3(0.66,0.62,0.30), 0.55*smoothstep(0.965,0.997,abs(cos(2.5*a)))*smoothstep(0.25,0.55,noise(float2(a*3,b.y*7))));      // along the edges
    float2 cell = float2(w,b.y)*17, id = floor(cell), o = fract(cell)-0.5-0.6*(float2(hash(id),hash(id+7))-0.5); float dot1 = 0.05+0.11*hash(id+3); c = mix(c, brown, 0.75*step(0.70,hash(id+11))*(1-smoothstep(dot1*0.6,dot1,length(o*float2(1.0,0.7)))));      // freckles
    float rag = 0.030*(noise(float2(w*30,b.y*30))-0.5);
    // Bruises: the star at the bottom, a long one curling up from it, and a few streaks
    float2 s = float2(w,b.y+0.195); float an = atan2(s.y,s.x), star = 0.082*(1+0.42*cos(5*an-1.57)+0.22*cos(8*an+0.8)); c = mix(c, brown, 0.95*(1-smoothstep(-0.012,0.010,length(s*float2(0.85,1.0))-star+rag*0.5)));
    float bow = 0.055+0.15*smoothstep(-0.20,0.10,b.y); c = mix(c, brown, 0.85*(1-smoothstep(0.004,0.018,abs(w-bow)+rag*0.3-0.013*smoothstep(-0.20,0.05,b.y)))*smoothstep(-0.21,-0.17,b.y)*(1-smoothstep(0.03,0.11,b.y)));
    c = mix(c, brown, 0.8*(1-smoothstep(0.002,0.010,abs(w)-0.003))*smoothstep(-0.02,0.10,b.y)*(1-smoothstep(0.24,0.26,b.y)));
    float2 L = float2(w-0.40,b.y-0.62), M = float2(w+0.62,b.y-0.45), N = float2(abs(w)-0.36,b.y+0.17); L.x += 0.25*L.y; M.x -= 0.2*M.y; N.x -= 0.8*N.y;
    c = mix(c, brown, 0.75*(1-smoothstep(0.6,1.1,length(L/float2(0.018,0.15))+rag*12))); c = mix(c, brown, 0.7*(1-smoothstep(0.6,1.1,length(M/float2(0.020,0.17))+rag*12))); c = mix(c, brown, 0.7*(1-smoothstep(0.6,1.1,length(N/float2(0.026,0.10))+rag*12)));
    float neck = b.y-0.985+0.022*sin(5*a)+0.05*noise(float2(a*4,2)); c = mix(c, brown, smoothstep(-0.05,0.05,neck)); c = mix(c, yellow*float3(0.72,0.74,0.36), 0.5*smoothstep(-0.20,-0.03,neck)*(1-smoothstep(-0.03,0.03,neck))); c = mix(c, brown, 0.9*(1-smoothstep(-0.345,-0.315,b.y)));
    if (b.y > 1.02) { c = brown*(0.80+0.55*noise(float2(a*7,b.y*6))); if (dot(b-float3(0.222,1.335,0),float3(0.32,0.947,0)) > -0.012) c = brown*0.55; }
    if (!front || abs(a) > 1.7) return c;
    // The face
    float y = b.y-0.46; float2 f = float2(w,y); float edge = length(f/float2(0.315-0.05*smoothstep(0.0,-0.25,y),y > 0 ? 0.275 : 0.272)), tuft = 0.055*(noise(float2(atan2(f.y,f.x)*16,1.5))-0.5); edge += tuft;
    if (edge > 1.09) return c; c = mix(c*float3(0.55,0.45,0.34), c, smoothstep(1.0,1.09,edge)); if (edge > 1.0) return c;
    float3 tan = dye(u,2), white = dye(u,1), pink = dye(u,3), dark = tan*float3(0.66,0.50,0.42); float m = abs(w), hair = noise(float2(w*95+y*20,y*16));
    float3 q = mix(tan*0.93, min(tan*1.12,1.0), hair);
    q = mix(q, dark, 0.65*smoothstep(0.075,0.12,y)*(1-smoothstep(0.004,0.013,abs(m-0.035-0.10*(y-0.1))))); q = mix(q, dark, 0.55*smoothstep(0.10,0.15,y)*(1-smoothstep(0.004,0.014,abs(m-0.095-0.16*(y-0.1))))); q = mix(q, dark, 0.5*smoothstep(0.20,0.25,m)*(1-smoothstep(0.004,0.013,abs(y-0.01+0.4*(m-0.2)))));      // tabby stripes
    float pale = max(1-smoothstep(0.018,0.050,m-0.030*smoothstep(0.10,-0.08,y)+0.012*hair+0.4*max(y-0.09,0.0)), max(smoothstep(-0.045,-0.105,y+0.12*max(m-0.12,0.0)), 1-smoothstep(0.85,1.25,length((float2(m,y)-float2(0.155,-0.015))/float2(0.105,0.080)))));
    q = mix(q, white*(0.94+0.06*hair), pale); q = mix(q, pink, 0.38*(1-smoothstep(0.4,1.2,length((f-float2(0,-0.115))/float2(0.045,0.075))))); q = mix(q, q*float3(0.78,0.68,0.66), 0.7*smoothstep(0.84,1.0,edge));
    // Eyes: almond, dark-rimmed, tipped down at the outside, brimming
    float open = u[12].y, tilt = 0.58; float2 e = float2(m-0.150,y+0.026); e = float2(e.x*cos(tilt)-e.y*sin(tilt), e.x*sin(tilt)+e.y*cos(tilt)); float2 E = float2(0.080,0.064);
    if (open > 0.22) {
        float2 g = e/float2(E.x,E.y*open); float lens = length(float2(g.x, g.y/max(1-0.35*g.x*g.x,0.3))); q = mix(q, PLUM, 1-smoothstep(1.02,1.20,lens)); float3 iris = mix(float3(0.10,0.06,0.07),float3(0.36,0.24,0.20),smoothstep(0.15,-0.9,g.y)); q = mix(q, iris, 1-smoothstep(0.84,0.92,lens));
        q = mix(q, float3(0.02,0.01,0.02), 1-smoothstep(0.40,0.52,length(g*float2(0.9,0.75)))); float2 G = float2(w > 0 ? g.x : -g.x, g.y);
        q = mix(q, float3(1), 1-smoothstep(0.8,1.1,length((G-float2(0.28,0.34))/float2(0.23,0.27)))); q = mix(q, float3(1), 0.85*(1-smoothstep(0.7,1.1,length((G-float2(-0.30,-0.36))/float2(0.13,0.13))))); q = mix(q, float3(0.75,0.90,1.0), 0.75*(1-smoothstep(0.0,0.16,abs(g.y+0.66+0.25*g.x*g.x)))*(1-smoothstep(0.55,0.75,abs(g.x))));
        q = mix(q, tan*0.62, 0.7*(1-smoothstep(0.004,0.010,abs(e.y-0.086*open+2.2*e.x*e.x)))*(1-smoothstep(0.045,0.070,abs(e.x))));
    } else { float n = u[12].z*(e.x*e.x/E.x-E.x*0.45)*0.9; q = mix(q, PLUM, (1-smoothstep(0.009,0.014,abs(e.y-n)))*(1-smoothstep(E.x*0.95,E.x*1.08,abs(e.x)))); }
    // Tears well up and run down
    float side = w > 0 ? 0.0 : 0.45, run = fract(u[35].w*0.42+side), ty = -0.095-0.13*run*run; float2 t = float2(m-0.165+0.02*run,y-ty); t.y *= t.y > 0 ? 0.55 : 1.0; float wet = max(0.55*(1-smoothstep(0.006,0.012,abs(m-0.165)))*step(ty,y)*step(y,-0.082), 1-smoothstep(0.015,0.020,length(t)));
    q = mix(q, float3(0.62,0.86,1.0), 0.9*wet); q = mix(q, float3(1), 1-smoothstep(0.004,0.007,length(t-float2(-0.004,0.004))));
    // Whisker dots, the line under the nose, and a small sad mouth
    for (int n=0;n<3;n++) q = mix(q, dark*0.8, 0.8*(1-smoothstep(0.0045,0.0075,length(float2(m,y)-float2(0.065+0.024*n,-0.172-0.012*(n%2))))));
    float j = u[12].x; if (j > 0.12) { float2 r = float2(0.030+0.030*j,0.016+0.062*j), g = (f-float2(0,-0.212))/r; float l = length(g); if (l < 1.0) q = g.y < -0.35 ? float3(0.95,0.52,0.56) : float3(0.38,0.10,0.15); else q = mix(PLUM, q, smoothstep(0.004,0.009,(l-1)*r.y)); }
    else { float lip = abs(y+0.200+9.0*m*m); q = mix(q, PLUM, (1-smoothstep(0.006,0.011,lip))*(1-smoothstep(0.062,0.072,m))); }
    return mix(q, PLUM, 0.8*(1-smoothstep(0.0025,0.006,m))*step(-0.205,y)*step(y,-0.165));
}
// Strawberry Cat: thickness (squared) at eleven heights, from the drawing. All of him shrinks a little to fit in a vehicle: u[183].x
// The kitten inside: a real head with ears and a muzzle, coming out through a hole in the front of the berry
constant float3 KIT = float3(0.235,0.085,0);
static float kittenHead(float3 b) {
    b.y -= 0.045;
    float3 q = float3(b.xy,abs(b.z)); float d = ell(q-KIT,float3(0.325,0.245,0.318));
    d = smin(d, ell(q-float3(0.375,0.025,0.170),float3(0.150,0.115,0.135)), 0.06);      // cheeks
    d = smin(d, ell(q-float3(0.530,0.042,0.034),float3(0.046,0.036,0.046)), 0.035);      // muzzle
    float3 e = float3((q.x-0.425-0.10*(q.y-0.2))/0.55, q.y, q.z); float ear = cap(e,float3(0,0.215,0.165),float3(0,0.345,0.200),0.105,0.018)*0.62;
    ear = -smin(-ear, ell(e-float3(0.125,0.275,0.184),float3(0.085,0.062,0.050))*0.6, 0.02);      // hollow in front
    return smin(d, ear, 0.030);
}
static float kitten(U u, float3 b) {
    float d = kittenHead(b), j = u[12].x, open = u[12].y; if (d > 0.12) return d-0.03;
    b.y -= 0.045; float3 q = float3(b.xy,abs(b.z)); if (open > 0.22) d = min(d, ell(q-float3(0.502,0.082,0.172),float3(0.030,0.036*open,0.032)));      // eyes
    if (open > 0.22 || j > 0.12) d = -smin(-d, ell(b-float3(0.578,-0.008-0.014*j,0),float3(0.060,0.060+0.022*j,0.046+0.008*j)), 0.008);      // open mouth
    return d;
}
static float whiskers(float3 b) { b.y -= 0.045; float3 q = float3(b.xy,abs(b.z)); return min(cap(q,float3(0.400,0.065,0.300),float3(0.400,0.120,0.480),0.012,0.007), cap(q,float3(0.400,0.022,0.300),float3(0.400,0.030,0.490),0.012,0.007)); }
static float stalk(U u, float3 b) { return u[184].w > 5.5 ? 9.0 : max(cap(b,float3(0,0.50,0),float3(0.03,0.86,0),0.044,0.052), b.y-0.86); }
static float3 inBerry(U u, float3 p) { float3 b = loc(u,4,p)/u[183].x; b.y /= u[12].w; return b; }
// The berry with the hole in it, and a puffy lip round the hole
static float hood(float3 b, float head) { float d = berryBody(b); if (b.x < 0 || head > 0.20) return d; float l = (head-0.055)/0.045; return -smin(-(d-0.026*exp(-l*l)), head-0.020, 0.035); }
static float berry(U u, float3 p) {
    float3 b = inBerry(u,p); float far = length(b-float3(0,0.12,0))-0.80; if (far > 0.25) return far*u[183].x;
    float head = b.x > 0 ? kittenHead(b) : 0.3, kit = b.x > 0 ? min(kitten(u,b), whiskers(b)) : 0.3;
    return min(kit, smin(hood(b,head), min(u[184].w > 6.5 ? 9.0 : b.y > 0.2 ? leaves(b).x : 0.12-0.5*(b.y-0.2), stalk(u,b)), 0.010))*0.94*min(u[12].w,1.0)*u[183].x;
}
static float stroke(float2 p, float2 a, float2 b) { float2 d = b-a; return length(p-a-d*saturate(dot(p-a,d)/dot(d,d))); }
static float3 berrySkin(U u, float3 p) {
    float3 b = inBerry(u,p), red = u[188].xyz, white = dye(u,1), green = dye(u,2), black = dye(u,5), seed = dye(u,6), deep = red*float3(0.56,0.34,0.44); float head = b.x > 0 ? kittenHead(b) : 0.3, body = hood(b,head), st = stalk(u,b); float3 L = b.y > 0.2 && u[184].w < 6.5 ? leaves(b) : float3(9);
    if (st < body && st < L.x) { float3 c = mix(green*1.12, green*0.80, smoothstep(-0.006,0.006,b.z+0.010+0.004*sin(b.y*40))); return b.y > 0.848 ? green*0.62 : mix(c, green*0.55, smoothstep(0.60,0.56,b.y)*0.6); }
    if (L.x < body) {      // two-tone leaves with a dark rim and veins
        float m = abs(L.y); float3 c = mix(min(green*1.12,1.0), green*float3(0.72,0.84,0.62), smoothstep(-0.10,0.10,L.y+0.10*sin(L.z*18))); c = mix(c, green*0.66, 0.55*(1-smoothstep(0.02,0.07,m))*smoothstep(0.05,0.2,L.z));
        c = mix(c, green*0.72, 0.45*(1-smoothstep(0.03,0.09,abs(fract(L.z*5-m*1.3)-0.5)))*(1-smoothstep(0.55,0.75,m))); return mix(c, green*float3(0.46,0.52,0.36), max(smoothstep(0.70,0.84,m), smoothstep(0.86,0.92,L.z)));
    }
    float R = sqrt(girth(b.y)), a = atan2(b.z,b.x/0.94), x = -a*0.47, fd = head;      // x: as you see it, facing him
    if (b.x > 0) {
        float kit = kitten(u,b); if (whiskers(b) < min(kit,body)) return black;
        if (kit < body) {
            b.y -= 0.045;
            float z = -b.z, m = abs(z), y = b.y, open = u[12].y, j = u[12].x; bool night = dot(white,float3(0.33)) < 0.5; float3 dark = night ? float3(1.0,0.93,0.72) : black, q3 = float3(b.xy,m);
            float3 q = mix(white*float3(0.91,0.89,0.94), white, smoothstep(-0.12,0.02,y)); q *= 0.985+0.03*noise(float2(z*90,y*18));
            q = mix(q, mix(white,dye(u,4),0.55), (1-smoothstep(0.7,1.1,length((float2(m,y)-float2(0.184,0.278))/float2(0.040,0.050))))*smoothstep(0.40,0.43,b.x));      // inside the ears
            for (int i=0;i<3;i++) { float2 o = float2(-0.070+0.068*i,0.262); q = mix(q, dye(u,3), 1-smoothstep(0.011,0.016,stroke(float2(z,y),o,o+float2(0.022,-0.085)))); }      // stripes
            q = mix(q, dye(u,4), 0.9*(1-smoothstep(0.72,1.08,length((float2(m,y)-float2(0.250,0.030))/float2(0.042,0.032)))));
            if (open > 0.22) { float eye = ell(q3-float3(0.502,0.082,0.172),float3(0.030,0.036*open,0.032)); if (eye < 0.006) return length(float2(z > 0 ? m-0.172 : 0.172-m,y-0.082)-float2(-0.009,0.014)) < 0.0095 ? (night ? black : float3(1)) : dark; }
            else { float2 e = float2(m-0.172,y-0.080); q = mix(q, dark, (1-smoothstep(0.007,0.011,abs(e.y-u[12].z*(e.x*e.x*18-0.012))))*(1-smoothstep(0.034,0.039,abs(e.x)))); }
            if (open > 0.22 || j > 0.12) { float in = ell(b-float3(0.578,-0.008-0.014*j,0),float3(0.060,0.060+0.022*j,0.046+0.008*j)); q = mix(q, mix(black, dye(u,4), 1-smoothstep(0.7,1.0,length((float2(z,y)-float2(0.002,-0.026-0.02*j))/float2(0.026,0.024+0.014*j)))), 1-smoothstep(0.003,0.007,in)); }
            float2 o = float2(m-0.042,y-0.046); float lip = o.y < 0 ? abs(length(o)-0.042) : length(float2(abs(o.x)-0.042,o.y)); q = mix(q, dark, (1-smoothstep(0.007,0.011,lip))*smoothstep(0.40,0.45,b.x));      // the w above it
            return mix(q, mix(deep,black,0.35), 1-smoothstep(0.010,0.026,body));      // shade where he goes into the berry
        }
    }
    float3 c = mix(red*float3(0.80,0.70,0.74), min(red*1.06+float3(0.02,0.05,0.04),1.0), smoothstep(-0.30,0.34,b.y+0.035*sin(a*3+1.0)+0.02*sin(a*7))); c = mix(c, red*float3(0.72,0.55,0.60), 0.5*(1-smoothstep(0.0,0.09,abs(b.y+0.19+0.05*sin(a*2+0.6)))));
    c *= 0.97+0.06*noise(float2(a*20,b.y*34)); c = mix(c, deep, 0.5*smoothstep(0.44,0.53,b.y));
    // Seeds in staggered rows, each in a dimple
    float row = floor((b.y+0.42)/0.108), mid = (row+0.5)*0.108-0.42, n = max(round(6.2832*sqrt(girth(mid))/0.165),3.0), t = a/6.2832*n+0.5*fmod(row,2.0), cell = floor(t); float h = hash(float2(cell,row)); float2 s = float2((fract(t)-0.5-0.22*(h-0.5))*6.2832*R/n, b.y-mid-0.020*(hash(float2(cell+5,row))-0.5)); s.x += (h-0.5)*0.5*s.y;
    float clear = smoothstep(0.070,0.095,fd); c = mix(c, deep, 0.60*clear*(1-smoothstep(0.75,1.35,length((s-float2(0,0.004))/float2(0.021,0.032))))); c = mix(c, seed, clear*(1-smoothstep(0.80,1.05,length(s/float2(0.0115,0.0215))))); c = mix(c, float3(1), 0.7*clear*(1-smoothstep(0.5,1.0,length((s-float2(-0.003,0.008))/float2(0.004,0.006)))));
    if (b.x < 0) return c;
    // Scribbled shine, high on one side
    float3 shine = min(red*float3(1.0,1.0,1.0)+float3(0.10,0.30,0.30),1.0); float z1 = abs(2*fract(x*17)-1)-0.5, z2 = abs(2*fract(x*22)-1)-0.5;
    c = mix(c, shine, 0.8*clear*(1-smoothstep(0.008,0.013,abs(b.y-0.335+0.35*(x-0.30)-0.040*z1)))*smoothstep(0.235,0.245,x)*(1-smoothstep(0.385,0.395,x))); c = mix(c, shine, 0.8*clear*(1-smoothstep(0.008,0.013,abs(b.y-0.225-0.035*z2)))*smoothstep(0.425,0.435,x)*(1-smoothstep(0.50,0.51,x)));
    c = mix(c, min(red*1.10+float3(0.03,0.06,0.05),1.0), 0.5*exp(-(fd-0.065)*(fd-0.065)/0.0006)); return mix(c, deep*0.8, 1-smoothstep(0.022,0.040,fd));      // light on the lip, dark in the gap
}
// Rexie, a toy penguin in a dinosaur hoodie, from photos. The hood has an opening round `front`, and the penguin's own head is inside it
static float opening(U u, float3 h) { return (0.98-acos(clamp(dot(normalize(h/HR),float3(0.9928,0.1197,0)),-1.0,1.0)))*0.36; }
static float hood(U u, float3 h) { return -smin(-ell(h,HR), -opening(u,h), 0.030)*0.92; }
static float rexHead(U u, float3 h) { return ell(h,HR*0.905); }
static float rexBody(U u, float3 b) { return smin(ell(b-float3(0.03,-0.02,0),u[185].xyz), ell(b-float3(0.03,-0.12,0),u[185].xyz*float3(1.02,0.72,1.03)), 0.08)*min(u[12].w,1.0); }
static float hoodie(U u, float3 p, float3 b, float3 h) {
    float d = -smin(-(rexBody(u,b)-0.030), -(-0.125-0.012*sin(atan2(b.z,b.x)*5)-b.y), 0.030);
    d = smin(d, min(cap(p,u[13].xyz,u[14].xyz,u[13].w,u[14].w), cap(p,u[14].xyz,u[15].xyz,u[14].w,u[15].w)), 0.06);
    return smin(smin(d, hood(u,h), 0.05), tail(u,p).x, 0.07);
}
static float rexTorso(U u, float3 p) { float3 b = loc(u,4,p), h = loc(u,8,p); b.y /= u[12].w; return min(min(rexHead(u,h), rexBody(u,b)), hoodie(u,p,b,h)); }
static float3 rexie(U u, float3 p, float3 h) {
    float3 green = u[188].xyz, white = dye(u,1), deep = dye(u,2), pink = dye(u,4), b = loc(u,4,p); b.y /= u[12].w; float inner = rexHead(u,h), under = rexBody(u,b), g = hoodie(u,p,b,h);
    float3 v = hood(u,h) < 0.02 ? h : b; float2 lean = 0.10*float2(noise(v.zy*7),noise(v.xz*7+4)); float tuft = 0.5*(noise((v.xy+lean)*float2(52,24))+noise((v.zy+lean)*float2(52,24)+7)), blot = 0.5*(noise((v.xy+lean)*8+2)+noise((v.zx+lean)*8+9)); tuft = smoothstep(0.2,0.8,tuft); blot = smoothstep(0.2,0.8,blot);
    if (g < min(inner,under)) return mix(mix(green, green*float3(0.76,0.87,0.86), 0.50*smoothstep(0.60,0.05,0.6*blot+0.4*tuft)), min(green*float3(1.13,1.08,1.12)+0.02,1.0), 0.85*smoothstep(0.35,0.95,0.45*blot+0.55*tuft))*(0.94+0.10*tuft);      // two greens, in tufts
    if (under < inner) return mix(mix(pink,white,0.22*tuft), deep, 0.42*smoothstep(0.55,0.95,0.6*blot+0.4*tuft));
    // The face: white round both eyes and under the beak, and pink from the top of the head down between them
    float3 s = normalize(h/HR); float az = atan2(abs(s.z),s.x), el = asin(clamp(s.y,-1.0,1.0)), hair = noise(float2(s.z*34,el*16)), L = length((float2(az,el)-float2(0.66,-0.08))/float2(0.50,0.62))+0.05*(hair-0.5);
    float rosy = smoothstep(0.985,1.030,L)*smoothstep(-0.16,-0.08,el); float3 q = mix(pink, deep, 0.25+0.45*(1-smoothstep(1.0,1.22,L))+0.35*(hair-0.5)); q = mix(q, deep, 0.5*smoothstep(0.62,0.95,el));
    return mix(white*(0.95+0.05*hair), q, rosy)*mix(0.72,1.0,smoothstep(-0.005,0.050,opening(u,h)));
}
// Daisy, a toy koala as round as a loaf, from photos. Her fur fans out from her nose, all the way round to the back
static float stub(U u, int i, int hip, float3 p) { float g = u[182].w/1.35; return cap(p,u[hip].xyz,u[i+3].xyz,0.135*g,(u[92].w > 0.5 ? 0.080 : 0.112)*g); }      // slimmer in boots
static float loaf(U u, float3 p) {
    float3 b = loc(u,4,p); float sq = u[12].w, g = u[182].w/1.35; b.y /= sq;
    float d = smin(ell(b-float3(-0.085*g,0,0),u[185].xyz*g), ell(loc(u,8,p),HR), 0.16)*min(sq,1.0); if (d > 0.35 && u[92].z < 0.5 && u[2].w < 0.01) return d;
    return smin(d, min(min(stub(u,24,32,p),stub(u,28,33,p)), min(stub(u,73,81,p),stub(u,77,82,p))), 0.030);
}
// x: the tufts, 0 between them and 1 on top; y: broader patches
static float2 fluff(U u, float3 p) {
    float3 b = loc(u,4,p)/(u[182].w/1.35)-float3(0.02,-0.03,0); float t = acos(clamp(b.x/max(length(b),1e-3),-1.0,1.0)), a = atan2(b.z,b.y); float wave = noise(float2(a*3.5+9,t*4))-0.5;
    float rows = noise(float2((a+0.12*wave)*17+3,t*9)), fine = noise(float2((a+0.16*wave)*36+5,t*19+2)); float2 q = (3.1416-t)*float2(cos(a),sin(a));
    float back = smoothstep(2.35,2.75,t); rows = mix(rows, noise(q*10+20), back); fine = mix(fine, noise(q*23+31), back);      // short tufts where the strands would all meet
    return float2(smoothstep(0.12,0.88,0.52*rows+0.48*fine), noise(float2(abs(a)*1.6+4,t*3.1)));
}
static float3 daisy(U u, float3 p, float3 raw) {
    float3 dark = dye(u,2), b = loc(u,4,p)/(u[182].w/1.35); float2 f = fluff(u,p); bool white = dot(raw,float3(0.333)) > 0.80;
    if (white) return raw*(0.86+0.14*f.x);
    float3 c = mix(mix(raw,dark,0.48), min(raw*1.12+0.02,1.0), 0.15+0.85*f.x); c = mix(c, c*0.93, smoothstep(0.35,0.75,f.y));
    float seam = (1-smoothstep(0.004,0.022,abs(b.z+0.008*sin(b.x*30))))*smoothstep(0.10,-0.15,b.x)*step(0.0,b.y+0.2); return mix(c, dark, 0.38*seam);      // sewn together down her back
}
// Chili, a real goldendoodle, and Meepso, a shaggy cream one, from photos and from drawings of them from every side
// Their tails: long hair along a chain of joints. x: how far, y: how far along, z: which side of it, as an angle
static float3 plume(U u, float3 p) {
    float far = length(p-u[87].xyz)-(MEEPSO ? 0.60 : 0.72); if (far > 0.08) return float3(far,0,0);
    float best = 99, t = 0; for (int i=0;i<8;i++) { float3 a = u[83+i].xyz, d = u[84+i].xyz-a, q = p-a; float h = saturate(dot(q,d)/dot(d,d)), l = length_squared(q-d*h); if (l < best) { best = l; t = i+h; } }
    if (best > 0.12) return float3((sqrt(best)-0.21)*0.80,t,0);      // not near enough to matter which hair
    int i = clamp(int(t+0.5),1,7); float f = t-i+0.5; float4 a = u[82+i], b = u[83+i], e = u[84+i], c = 0.5*(1-f)*(1-f)*a+(0.5+f*(1-f))*b+0.5*f*f*e; float3 v = (f-1)*a.xyz+(1-2*f)*b.xyz+f*e.xyz;
    t = clamp(t-dot(c.xyz-p,v)/max(dot(v,v),1e-5),0.0,8.0); i = clamp(int(t+0.5),1,7); f = t-i+0.5; a = u[82+i]; b = u[83+i]; e = u[84+i]; c = 0.5*(1-f)*(1-f)*a+(0.5+f*(1-f))*b+0.5*f*f*e; v = (f-1)*a.xyz+(1-2*f)*b.xyz+f*e.xyz;
    float3 off = p-c.xyz, side = u[6].xyz, up = cross(side,normalize(v)); return float3((length(off)-c.w)*0.80, t, atan2(dot(off,side),dot(off,up)));
}
// Its hair: long wavy strands that run along it. 0 between them, 1 on top of one
static float hang(float3 t) { float w = t.z+0.22*sin(t.y*1.1+t.z*2)+0.10*sin(t.y*2.3); return 0.45*noise(float2(w*2.6+20,t.y*0.50))+0.55*noise(float2(w*6.0+50,t.y*0.9)); }
static float hairs(float3 t) { float w = t.z+0.22*sin(t.y*1.1+t.z*2)+0.10*sin(t.y*2.3); return smoothstep(0.25,0.75,0.25*hang(t)+0.40*noise(float2(w*13+9,t.y*0.9+0.3*sin(w*5)))+0.35*noise(float2(w*31+70,t.y*1.4))); }
static float chiliTrunk(U u, float3 p) {
    float3 b = loc(u,4,p); float sq = u[12].w, L = u[92].x; b.y /= sq; b.x /= L; float3 r = u[185].xyz;
    float d = smin(ell(b-float3(0.17,-0.020,0),float3(r.x-0.17,r.y,r.z)), ell(b-float3(-0.17,0.020,0),float3(r.x-0.17,r.y*0.86,r.z*0.95)), 0.16)*min(sq,1.0)*min(L,1.0);
    return smin(d, min(cap(p,u[13].xyz,u[14].xyz,u[13].w,u[14].w), cap(p,u[14].xyz,u[15].xyz,u[14].w,u[15].w)), 0.10);
}
// One curl or lock: how high it stands here (0 to 1), a number of its own, and where in it this is, from its middle
struct Tuft { float high, own; float3 at; float hair; };
static float3 scatter(float3 c) { c = fract(c*float3(0.1031,0.1030,0.0973)); c += dot(c,c.yxz+33.33); return fract((c.xxy+c.yxx)*c.zyx); }
static float noise3(float3 p) { float3 i = floor(p), f = fract(p); f = f*f*(3-2*f); float4 a, b; for (int n=0;n<4;n++) { float3 o = float3(n&1,n>>1,0); a[n] = scatter(i+o).x; b[n] = scatter(i+o+float3(0,0,1)).x; }
    a = mix(a,b,f.z); return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y); }
// Turned, so that the rows they stand in don't show
constant float3x3 ASKEW = float3x3(float3(0.36,0.48,-0.80),float3(-0.80,0.60,0.0),float3(0.48,0.64,0.60)), AROUND = float3x3(float3(0.80,0.0,-0.60),float3(0.30,1.0,0.22),float3(0.60,0.0,0.80));
static Tuft tuft(float3 q) {
    q = (MEEPSO ? AROUND : ASKEW)*q; float3 b = floor(q-0.5); Tuft t; t.high = 9; t.own = 0; t.at = 0; t.hair = 0.5;
    for (int i=0;i<8;i++) { float3 c = b+float3(i&1,(i>>1)&1,i>>2), r = scatter(c), v = q-c-0.5-(r-0.5)*0.62; float d = dot(v,v); if (d < t.high) { t.high = d; t.own = r.x; t.at = v; } }
    if (MEEPSO) t.high = saturate(1-1.55*t.high)*(0.72-0.50*t.at.y); else t.high = saturate(1-1.65*t.high); return t;      // hers lie over each other like thatch, his are little round curls
}
static Tuft coat(float3 q, float size, bool fine) {
    if (fine) {      // to be looked at: the edges of each are the ends of its hairs, which lie side by side along it
        q *= size; q += MEEPSO ? 0.13*sin(q.yzx*0.85+1) : 0.10*sin(q.zxy*1.4); q *= MEEPSO ? float3(1.02,0.36,1.02) : float3(1);
        float3 g = q*(MEEPSO ? float3(6.0,1.5,6.0) : float3(4.5,2.6,4.5)); float a = noise3(g), b = noise3(g*2.1+9); Tuft t = tuft(q+float3(a-0.5,1.2*(b-0.5),b-0.5)*(MEEPSO ? 0.34 : 0.62));
        float3 way = normalize(float3(fract(t.own*7.3)-0.5,-0.55,fract(t.own*13.7)-0.5)), v = t.at; float along = dot(v,way); v -= way*along; v += (fract(t.own*29.1)-0.5)*(MEEPSO ? 0.9 : 2.2)*along*along;
        t.hair = 0.55*noise(float2((v.x+0.8*v.z+0.6*v.y)*9+t.own*57,along*1.6))+0.45*noise(float2((v.x+0.8*v.z+0.6*v.y)*21+t.own*91,along*2.4)); return t;
    }
    if (MEEPSO) { q += 0.030*sin(q.yzx*13+1); return tuft(q*float3(1.0,0.36,1.0)*size*1.02); }
    q += 0.012*sin(q.zxy*23); return tuft(q*size);
}
// Each part of them has its own, which go where it goes
static Tuft curls(U u, float3 p, bool fine) {
    float3 h = loc(u,8,p), b = loc(u,4,p); if (ell(h,HR*1.10) < 0.055) return coat(h+0.7,MEEPSO ? 12.0 : 20.0,fine);
    if (!RIDES && b.y < -0.16+0.035*sin(b.x*37)*sin(b.z*41+1)) {      // the leg on this corner of them
        bool left = b.z < 0, back = b.x < 0; int at = back ? (left ? 77 : 73) : (left ? 28 : 24), g = back ? (left ? 82 : 81) : (left ? 33 : 32);
        if (cap(p,u[g].xyz,u[at+3].xyz,0.13,0.11) < 0.05) return coat(loc(u,at,p)+0.05*at,MEEPSO ? 12.5 : 21.0,fine);
    }
    return coat(b,MEEPSO ? 11.5 : 20.0,fine);
}
static float beard(U u, float3 p) { float3 h = loc(u,8,p)/u[182].w; return smoothstep(0.17,0.27,h.x)*(1-smoothstep(-0.05,0.05,h.y)); }
// The hair of the beard, combed down and out from the nose
static float combed(float3 h) { float2 v = float2(h.y+0.10,abs(h.z)); float a = atan2(v.y,-v.x)+0.10*sin(length(v)*24), r = length(float3(v,h.x-0.42)); return 0.40*noise(float2(a*9+3,r*5))+0.35*noise(float2(a*21,r*9))+0.25*noise(float2(a*43+5,r*12)); }
static float2 eyeAt(U u, float3 h) { float3 n = normalize(h*u[182].w/HR); return float2(atan2(abs(n.z),n.x)-u[183].x, asin(clamp(n.y,-1.0,1.0))-u[183].y); }
static float3 chili(U u, float3 p, float3 raw, float3 k) {
    float3 coat = u[188].xyz, pale = dye(u,1), rust = dye(u,2), h = loc(u,8,p)/u[182].w; float3 t = plume(u,p); Tuft c = curls(u,p,true);
    bool ear = distance(raw,rust) < 0.06; if (ear) { raw = mix(coat,rust,0.42); c.high = 0.65*smoothstep(0.2,0.8,noise(float2(h.x*34+2*sin(h.y*14),h.y*7)))+0.25*c.high; }      // longer and wavy on his ears
    float w = smoothstep(0.25,0.75,c.hair), up = saturate(c.high*1.05+0.30*(w-0.5)); float3 q = mix(mix(rust,raw,0.25), raw, smoothstep(0.0,0.45,up)); q = mix(q, mix(raw,pale,0.75), smoothstep(0.40,1.05,up)*(0.45+0.55*w)); q *= 0.95+0.10*c.own;
    if (t.x < 0.03 && t.y > 0.5) { float w = hairs(t); q = mix(q, mix(mix(coat,rust,0.75), mix(coat,pale,0.35+0.45*smoothstep(2.5,7.5,t.y)), w), smoothstep(0.5,1.6,t.y)*smoothstep(0.03,0.0,t.x)); }
    if (h.x > 0.0 && !ear && h.x < 0.75 && abs(h.z) < 0.35 && h.y > -0.50 && h.y < 0.40) {
        float m = beard(u,p), hair = combed(h); q = mix(q, mix(mix(coat,rust,0.62), mix(coat,pale,0.45), smoothstep(0.25,0.75,hair)), m);
        // Deep shade under his brows, and soft light hair up between his eyes
        float2 e = eyeAt(u,h); q = mix(q, rust*0.62, 0.85*(1-smoothstep(0.65,1.35,length((e-float2(-0.01,0.02))/float2(0.20,0.21))))*(1-0.8*m));
        q = mix(q, rust*0.55, 0.55*smoothstep(-0.31,-0.40,h.y+0.04*(hair-0.5))*m);
    }
    return q;
}
// Light from above and a little to one side, warm shade underneath, and a bright edge on the fur along the top
static float3 lit(U u, float3 c, float3 n, float3 rz) {
    float3 l = normalize(rz*0.62+u[1].xyz*0.72-u[0].xyz*0.30); float d = smoothstep(-0.35,0.95,dot(n,l)), v = saturate(dot(n,rz)), up = 0.5+0.5*upright(u,n).y;
    float3 dark = MEEPSO ? float3(0.79,0.70,0.63) : float3(0.52,0.40,0.36); c = c*mix(dark, float3(1.10,1.08,1.04), d)*(0.86+0.16*up); return c+c*0.30*pow(1-v,2.5)*up;
}
static float chiliBody(U u, float3 p, thread float3& t) { t = plume(u,p); return limbs(u,p,0.075,smin(smin(chiliTrunk(u,p),t.x,0.05),ell(loc(u,8,p),HR),u[185].w)); }
// The plain body, before ears and the like
static float torso(U u, float3 p) {
    if (DAISY) return loaf(u,p);
    if (REXIE) return rexTorso(u,p);
    if (CHILI) { float3 t; return chiliBody(u,p,t); }
    if (STRAWBERRY) return berry(u,p);
    if (FRUIT) return banana(u,p);
    float3 b = loc(u,4,p); float sq = u[12].w; b.y /= sq; float d; const bool four = FOUR;
    if (four) { float L = u[92].x; float3 q = b; q.x /= L; 
        if (u[191].z > 1.5) { float3 r = u[185].xyz; d = smin(ell(q-float3(0.15,-0.012,0),float3(r.x-0.15,r.y,r.z*0.97)), ell(q-float3(-0.17,0.022,0),float3(r.x-0.17,r.y*0.84,r.z*0.90)), 0.13); } else d = ell(q,u[185].xyz);   // deep chest, narrow waist
        d *= min(sq,1.0)*min(L,1.0); if (TAILED) d = smin(d, tail(u,p).x, 0.07); }
    else d = smin(ell(b-float3(0.03,-0.02,0),u[185].xyz), ell(b-float3(0.03,-0.12,0),u[185].xyz*float3(1.02,0.72,1.03)), 0.08)*min(sq,1.0);
    d = smin(d, min(cap(p,u[13].xyz,u[14].xyz,u[13].w,u[14].w), cap(p,u[14].xyz,u[15].xyz,u[14].w,u[15].w)), 0.08);
    d = smin(d, ell(loc(u,8,p),HR), u[185].w);
    return four ? limbs(u,p,0.065,d) : d;
}
static float thin(float d, float w) { return 1-smoothstep(w*0.6,w*1.25,abs(d)); }
static float strand(float2 p, float2 a, float2 b, float w) { float2 d = b-a; float h = saturate(dot(p-a,d)/dot(d,d)); return 1-smoothstep(0.55,1.2,length(p-a-d*h)/(w*(1-0.45*h))); }
// Punkin, a real ginger tabby, from photos. `base`: how far to the plain body; `h`: where on the head
// How far from the opening of his ears, up or pushed aside by a hat. The same shape is taken out of them in Animals.swift
static float earHole(U u, float3 p) { if (!PUNKIN) return 9; float3 h = loc(u,8,p)/u[182].w; h.z = abs(h.z); if (u[94].w > 0.5) h.yz = float2(0.6967*(h.y-0.02)+0.7174*h.z+0.02, 0.6967*h.z-0.7174*(h.y-0.02)); return cap(h,float3(0.050,0.268,0.284),float3(-0.010,0.380,0.324),0.068,0.012); }
static float3 punkin(U u, float3 p, float3 h, float base) {
    float3 coat = u[188].xyz, pale = dye(u,1), rust = dye(u,2), b = loc(u,4,p); b.y /= u[12].w; float m = abs(b.z), r = max(length(b.yz),1e-3), up = b.y/r, grain = noise(float2(b.x*38,atan2(m,b.y)*30)), blot = noise(float2(b.x*13+3,atan2(b.z,b.y)*5)), wob = noise(float2(b.x*9,m*11))-0.5;
    // Pale sides and belly, thin curved stripes, and a dark saddle along the back
    float3 cream = mix(coat,pale,0.56), c = mix(coat, cream, smoothstep(0.62,-0.10,up)); float down = atan2(m,b.y), bow = b.x+0.075*down*down-0.10*down+0.030*wob, line = abs(fract(bow/0.098)-0.5)*0.098;
    c = mix(c, mix(coat,rust,0.68), (1-smoothstep(0.010,0.021,line+0.010*(blot-0.45)))*smoothstep(0.50,0.80,down)*(1-smoothstep(1.95,2.45,down))*(0.55+0.45*blot));
    c = mix(c, mix(coat,rust,0.68), smoothstep(0.66,0.96,up+0.24*(blot-0.5))*(0.66+0.34*grain)); c = mix(c, pale, smoothstep(-0.62,-0.90,up)*0.9);
    // Legs: pale, with rust bands and whiter feet
    for (int i=0;i<4;i++) { int j = i == 0 ? 24 : i == 1 ? 28 : i == 2 ? 73 : 77, g = i == 0 ? 32 : i == 1 ? 33 : i == 2 ? 81 : 82; if (RIDES) break; float near = limb(u,j,g,192+2*i,p); if (near > 0.06) continue;
        float3 f = loc(u,j,p); float on = smoothstep(0.045,0.0,near)*(1-smoothstep(0.24,0.36,f.y)); float3 l = mix(mix(pale,coat,0.22), mix(pale,coat,0.62), smoothstep(0.02,0.24,f.y)); float y = f.y+0.10*f.z*f.z*8+0.012*noise(float2(f.z*24,i)), s = 0;
        s = max(thin(y-0.095,0.012)*0.55, max(thin(y-0.165,0.016), thin(y-0.232,0.015)*0.9)); s = max(s, thin(y-0.292,0.013)*0.7); c = mix(c, mix(l, mix(coat,rust,0.66), s), on); }
    // Tail: orange at the root, then rust bands with the fur between them going white, and a cream tip
    if (TAILED) { float2 t = tail(u,p); float on = smoothstep(0.030,0.002,t.x-min(base,0.02)); if (on > 0 && t.y > 0.25) {
        float k = t.y, gap = smoothstep(2.0,5.2,k); float3 l = mix(coat,pale,gap*0.96); float band = 1-smoothstep(0.23,0.33,abs(fract((k-0.1)*0.80)-0.5)); band *= smoothstep(0.9,2.0,k); float3 q = mix(l, mix(coat,rust,0.45+0.25*gap), band); if (k > 7.25) q = mix(q, mix(pale,coat,0.10), smoothstep(7.25,7.45,k)); c = mix(c, q, on*smoothstep(0.25,0.9,k)); } }
    // Head
    float3 s = normalize(h/HR); float in = 1-smoothstep(-0.01,0.05,ell(h,HR)); if (in > 0) {
        float az = atan2(abs(s.z),s.x), el = asin(clamp(s.y,-1.0,1.0)), z = abs(s.z), n = noise(float2(s.z*30,el*22)); float2 a = float2(az,el); float3 dark = mix(coat,rust,0.90), q = mix(coat, mix(coat,pale,0.35), smoothstep(0.1,-0.35,el));
        float front = smoothstep(-0.25,0.05,s.x);
        // Fine broken streaks up the forehead, spreading over the crown
        float over = atan2(s.y,s.x), w = abs(z*(1-0.28*smoothstep(0.2,1.1,el))+0.030*sin(over*9+z*14)*(noise(float2(over*5,2))-0.1)), top = smoothstep(0.24,0.40,over)*(1-smoothstep(2.5,3.0,over)); float streak = max(max(thin(w-0.0,0.020), thin(w-0.085,0.020)), max(thin(w-0.175,0.021), thin(w-0.275,0.020)*0.8));
        q = mix(q, dark, streak*top*smoothstep(0.34,0.52,noise(float2(floor(w/0.09+0.5)*7+3,over*8))+0.12));
        // The M: from the inner corner of the eye up, and over the brow
        q = mix(q, dark, 0.9*max(strand(a,float2(0.225,0.24),float2(0.20,0.56),0.038), strand(a,float2(0.46,0.31),float2(0.42,0.66),0.040)));
        // White round the eyes, muzzle, chin and lower cheeks
        float2 E = float2((az-u[183].x)/(u[183].z*1.34),(el-u[183].y)/(u[183].w*1.24)); q = mix(q, pale, 0.85*(1-smoothstep(0.92,1.10,length(E)))); q = mix(q, pale, 0.75*(1-smoothstep(0.35,1.15,length((a-float2(0.245,0.06))/float2(0.055,0.13)))));
        q = mix(q, pale, smoothstep(-0.30,-0.46,el+0.05*(n-0.5)-0.06*smoothstep(0.6,1.3,az))*front);
        // Nose: orange down the bridge, rust along both sides of it
        q = mix(q, mix(coat,rust,0.18), (1-smoothstep(0.11,0.16,az))*smoothstep(-0.42,-0.32,el)*(1-smoothstep(0.10,0.24,el))); q = mix(q, dark, 0.85*strand(a,float2(0.245,-0.10),float2(0.185,-0.30),0.032));
        // Lines back from the corner of the eye, and under it across the cheek
        q = mix(q, dark, 0.95*max(strand(a,float2(0.66,0.03),float2(1.80,0.17),0.048), max(strand(a,float2(0.67,-0.17),float2(1.40,-0.26),0.044), strand(a,float2(1.40,-0.26),float2(1.90,-0.08),0.034))));
        q = mix(q, dark, 0.7*strand(a,float2(1.02,-0.40),float2(1.85,-0.38),0.032)); q = mix(q, dye(u,4), 1-smoothstep(0.001,0.006,earHole(u,p))); c = mix(c, q, in);
    }
    return c*(0.955+0.08*grain);
}
// The hair on top of Meepso's head stands up in a mess: soft locks, each bent its own way, shorter toward the sides, none under a hat
static float wisps(U u, float3 p) {
    if (u[34].x > 0.1) return 9; float3 q = loc(u,8,p)/u[182].w-float3(-0.02,0.075,0); float r = length(q), over = r-0.255; if (q.y < 0.02 || over > 0.17 || over < -0.10) return 9;
    float3 n = q/r; float bend = max(over,0.0); n.xz = rot(n.xz,bend*3.2); n = normalize(n+float3(0.9*bend,0.4*bend,0.5*bend))*3.1; float3 b = floor(n-0.5); float best = 9;
    for (int i=0;i<8;i++) { float3 c = b+float3(i&1,(i>>1)&1,i>>2), k = scatter(c+31), at = normalize(c+0.5+(k-0.5)*0.8); float tall = (0.055+0.070*k.y)*smoothstep(0.20,0.75,at.y); if (tall < 0.01) continue; best = min(best, length(n/3.1-at)*r-0.072*(1-over/tall)); }
    return max(best,over-0.16)*0.65*u[182].w;
}
static float feathers(U u, float3 p) {
    float3 t = 0; float d = CHILI ? chiliBody(u,p,t) : torso(u,p); float3 b = bits(u,p,1); d = smin(d, b.x, 0.035)*0.92; if (DAISY && d < 0.05) return (d-0.013*(fluff(u,p).x-0.5))*0.75;
    if (MEEPSO && d < 0.20) d = smin(d, wisps(u,p), 0.08);
    if (CHILI && d < (MEEPSO ? 0.045 : 0.060)) {      // the curls stand up out of it, less round the mouth, and long hair on the tail
        float w = t.x < 0.06 ? smoothstep(0.5,1.8,t.y)*smoothstep(0.06,0.0,t.x) : 0, high = w < 1 && d < 0.030 ? (MEEPSO ? 0.022 : 0.015)*(curls(u,p,false).high-0.35)*(1-(MEEPSO ? 0.7 : 0.75)*beard(u,p)) : 0;
        float m = d < 0.030 ? beard(u,p) : 0; if (m > 0) high += 0.022*m*(combed(loc(u,8,p)/u[182].w)-0.5);
        if (w > 0) high = mix(high, (0.035+(MEEPSO ? 0.060 : 0.150)*smoothstep(2.0,8.0,t.y))*(hang(t)-0.55), w); return (d-high)*0.72;
    }
    return d;
}
static float sleeve(float3 q) { return -smin(-ell(q-float3(0.045,0,0),float3(0.190,0.140,0.100)), 0.150-q.x, 0.022); }
static float arm(U u, int i, float3 p) {
    float3 q = loc(u,i,p); q.x /= u[i].w; if (REXIE) return min(smin(ell(q-float3(0.215,0,0),float3(0.250,0.116,0.058)), ell(q-float3(0.03,0,0),float3(0.09,0.09,0.06)), 0.05), sleeve(q))*0.85;
    if (u[187].x > 0.5) return smin(ell(q-float3(0.17,0,0),float3(0.235,0.115,0.050)), ell(q-float3(0.03,0,0),float3(0.09,0.09,0.06)), 0.05)*0.85;
    return smin(cap(q,float3(0,0,0),float3(0.24,0,0),0.080,0.072), length(q-float3(0.27,0,0))-0.085, 0.03)*0.9*min(u[i].w,1.0);
}
static float leg(U u, int i, int hip, float3 p) {
    float3 f = loc(u,i,p); float T = u[186].x; float d = smin(cap(p,u[hip].xyz,u[i+3].xyz,0.105*T,0.085*T), ell(f-float3(0.050,0.012,0),float3(0.150,0.080,0.098)*T), 0.05); return max(d,-f.y-0.052)*0.9;
}
"""

let animalParts = """
struct Parts { float f, w, ub, lb, l, x; float xc; };
// Round his neck: a green strap, a black buckle and a gold ring
static void collar(U u, float3 p, thread float2& e) {
    if (u[94].z < 0.5) return; float3 a = normalize(u[15].xyz-u[13].xyz), q = p-mix(u[13].xyz,u[14].xyz,0.72); float y = dot(q,a); if (abs(y) > 0.09 || length(q) > 0.36) return;
    float d = chiliTrunk(u,p), base = 1000+u[94].y; float3 f = normalize(u[4].xyz-a*dot(u[4].xyz,a)), s = cross(f,a); float w = atan2(dot(q,s),dot(q,f)), R = 0.22;
    wear(e, float2(max(d-0.018,abs(y)-0.036), base+6), 0);
    wear(e, float2(max(d-0.040, max(abs(y)-0.044,abs(w+0.65)*R-0.075)), base+7), 0);
    wear(e, float2((length(float2(length(float2((w+1.25)*R,y+0.012))-0.044,d-0.026))-0.011)*0.8, base+8), 0);
}
#ifdef MESH
// He is drawn from his model, so here are only his things, and a plain shape of him for them to fit round
APART static Parts parts(U u, float3 p) {
    Parts a; a.f = 9; a.w = 9; a.ub = 9; a.lb = 9; a.l = 9; float skin = torso(u,p); float2 e = extras(u,p,skin); wear(e, held(u,p), 4); wear(e, vehicle(u,p), 5); a.x = e.x; a.xc = e.y; return a;
}
#else
APART static Parts parts(U u, float3 p) {
    Parts a; a.f = feathers(u,p); a.ub = 9; a.lb = 9; const bool four = FOUR; a.w = four && !SWIMS ? 9 : min(arm(u,16,p),arm(u,20,p));
    a.l = four || RIDES ? 9 : min(leg(u,24,32,p),leg(u,28,33,p));
    float2 e = extras(u,p,a.f); wear(e, held(u,p), 4); wear(e, vehicle(u,p), 5); if (CHILI && !MEEPSO) collar(u,p,e); a.x = e.x; a.xc = e.y; return a;
}
#endif
"""

let animalShade = """
constant float3 PLUM = float3(0.30,0.14,0.24), SOFT = float3(0.42,0.24,0.34);
static float3 fur(float3 c, float3 n, float view) { return mix(c*float3(0.74,0.66,0.80)+float3(0.02,0.0,0.05), c, smoothstep(-0.72,0.80,n.y*0.92+0.24*view)); }
// Short fur, with toes from `along` 0 on
static float3 paw(float3 c, float along, float across, float up) { float h = noise(float2(across*60+up*40,along*14)); c *= 0.92+0.14*h; c = mix(c, c*float3(0.74,0.62,0.58), smoothstep(-0.02,0.10,along)*0.55); return mix(c, float3(0.24,0.13,0.13), 0.85*(1-smoothstep(0.004,0.009,abs(abs(across)-0.028)))*smoothstep(-0.005,0.015,along)); }
APART static float4 shade(U u, float3 p, float3 rz) {
    Parts a = parts(u,p); float d = all(a); float2 e = float2(0.0012,-0.0012); if (CHILI && a.f <= d+1e-4) e *= MEEPSO ? 6 : 13;      // light falls softly on fur, not on every hair
    float3 n = normalize(e.xyy*map(u,p+e.xyy)+e.yyx*map(u,p+e.yyx)+e.yxy*map(u,p+e.yxy)+e.xxx*map(u,p+e.xxx));
    float view = saturate(dot(n,rz)); float3 c; const float W = 0.0125; const bool four = FOUR;
    if (a.f <= d+1e-4) {
        float base = torso(u,p); float3 k = bits(u,p,1), h = loc(u,8,p); float3 raw = u[188].xyz;
        if (four && !DAISY && !SWIMS && u[186].z > 0.001) for (int i=0;i<4;i++) { int j = i == 0 ? 24 : i == 1 ? 28 : i == 2 ? 73 : 77, g = i == 0 ? 32 : i == 1 ? 33 : i == 2 ? 81 : 82; if (limb(u,j,g,192+2*i,p) < base+0.012) { float y = loc(u,j,p).y; raw = mix(raw, dye(u,u[186].y), 1-smoothstep(-0.004,0.004,y-u[186].z)); } }
        if (four && TAILED && !SWIMS) { float2 t = tail(u,p); if (t.x < base+0.012 && t.y > 0.5) { float s = u[187].w > 0 ? step(0.5,fract(t.y*u[187].w)) : 1.0; if (t.y > u[191].x) raw = mix(raw, dye(u,u[187].z), s); } }
        if (REXIE) raw = rexie(u,p,h); else if (PUNKIN) raw = punkin(u,p,h,base); else { if (SWIMS && u[187].w > 0) raw = mix(raw, dye(u,2), freckle(u,p,n)); raw = ink(u,p,raw); }
        if (k.x < base) raw = k.z > 1.5 ? u[int(k.y)-1000].xyz : u[int(k.y)-1000].xyz;
        if (DAISY) raw = daisy(u,p,raw); if (CHILI) raw = chili(u,p,raw,k);
        c = CHILI ? lit(u,raw,n,rz) : fur(raw,upright(u,n),view);
        // Toes, or the split in a hoof
        if (four && !DAISY && !SWIMS && float(STANCE) < 3.5 && !RIDES) for (int i=0;i<4;i++) { int j = i == 0 ? 24 : i == 1 ? 28 : i == 2 ? 73 : 77; float3 f = loc(u,j,p); float S = float(STANCE), T = u[186].x; bool longer = i > 1 && u[191].z > 0.5 && u[191].z < 1.5;
            if (abs(f.z) > 0.11 || f.x < 0.0 || f.x > 0.28 || f.y > 0.06 || f.y < -0.049) continue;
            float w = S > 1.5 && S < 2.5 ? abs(f.z) : S > 2.5 && S < 3.5 ? 9 : abs(abs(f.z)-0.024*T), from = S > 1.5 && S < 2.5 ? 0.045 : longer ? 0.165 : S < 0.5 ? 0.085*T : 0.105*T;
            c = mix(c, c*float3(0.50,0.36,0.46), (CHILI ? 0.40 : 0.85)*(1-smoothstep(0.004,0.009,w))*smoothstep(from-0.010,from+0.004,f.x)*(1-smoothstep(0.012,0.028,f.y))); }
        float inHead = 1-smoothstep(DAISY ? 0.05 : 0.0,DAISY ? 0.08 : 0.03,ell(h,HR)); bool front = k.x > base-0.004, sad0 = FRUIT; if (sad0) c = fur(STRAWBERRY ? berrySkin(u,p) : bananaSkin(u,p,true),upright(u,n),view);
        float3 s = normalize(h/HR); float az = atan2(abs(s.z),s.x), el = asin(clamp(s.y,-1.0,1.0)); float4 E = u[183];
        float bl = length(float2((az-E.x-0.42)/0.30,(el-E.y+0.31)/0.20)); c = mix(c, u[189].xyz, inHead*u[189].w*(1-smoothstep(0.35,1.05,bl)));
        if (inHead > 0.5 && front && !sad0) {
            float2 q = float2(-(az-E.x),el-E.y); float open = u[12].y, rx = E.z, ry = E.w;
            if (open > 0.22) {
                float m = length(q/float2(rx,ry*open)); float3 iris = mix(u[190].xyz, u[190].xyz*1.5+0.05, smoothstep(0.05,-0.2,q.y)*smoothstep(1.0,0.4,m));
                if (u[190].w > 0.5) { c = mix(c, float3(1.0,0.99,0.96), 1-smoothstep(1.16,1.22,m)); }
                if (MEEPSO) { iris = mix(iris, float3(0.12,0.09,0.08), max(1-smoothstep(0.85,1.05,m/0.58), 0.75*smoothstep(0.80,0.95,m))); }
                if (PUNKIN) { iris = mix(iris, float3(0.13,0.09,0.09), max(1-smoothstep(0.90,1.0,length(q/float2(rx*0.56,ry*open*0.76))), smoothstep(0.84,0.93,m))); }
                c = mix(c, iris, 1-smoothstep(0.96,1.02,m)); c = mix(c, float3(1), 1-smoothstep(0.85,1.05,length((q-float2(0.20*rx,0.43*ry*open))/float2(0.25*rx,0.24*ry*open))));
                if (KIND < 2 || KIND > 3) c = mix(c, float3(1), 0.8*(1-smoothstep(0.85,1.05,length((q-float2(-0.30*rx,-0.35*ry*open))/float2(0.12*rx,0.12*ry*open)))));
                if (CHILI) {      // a soft upper lid, lower at the outside, with a dark edge to it
                    float lid = q.y-ry*open*(0.74+0.10*q.x/rx-0.34*q.x*q.x/(rx*rx)), in = 1-smoothstep(1.02,1.12,m); c = mix(c, u[188].xyz*(MEEPSO ? float3(0.86,0.72,0.60) : float3(0.55,0.42,0.36)), in*smoothstep(0.0,0.018,lid)); c = mix(c, dye(u,2)*(MEEPSO ? 0.38 : 0.22), in*(1-smoothstep(0.006,0.020,abs(lid)))); }
            } else if (CHILI) {      // shut: a thin soft crease in the fur
                float x = (q.x+0.035)/0.115, y = 0.035+0.022*x*x*u[12].z; c = mix(c, u[188].xyz*(MEEPSO ? float3(0.50,0.36,0.31) : float3(0.42,0.36,0.36)), 0.85*(1-smoothstep(0.010,0.024,abs(q.y-y)))*(1-smoothstep(0.75,1.05,abs(x))));
            } else { float y = u[12].z*(q.x*q.x/rx-rx*0.45)*0.95, m = abs(q.y-y); c = mix(c, PLUM*0.7, (1-smoothstep(0.034,0.044,m))*(1-smoothstep(rx*0.95,rx*1.05,abs(q.x)))); }
        }
        // The mouth is drawn on whatever is there: a muzzle, or the face itself
        float4 M = u[184]; if (M.w > 0.5 && !sad0 && length(h) < 0.62 && h.x > M.y) {
            float2 f = float2(h.z,h.y-M.x)/M.z; float j = u[12].x;
            if (j > 0.12) { float2 r = float2(0.55+0.35*j,0.25+1.25*j), o = f+float2(0,0.75*r.y); float m = length(o/r); if (m < 1.0) c = o.y < -0.35*r.y ? float3(0.98,0.52,0.56) : float3(0.45,0.12,0.18); if (abs(m-1)*r.y*M.z < 0.008) c = PLUM; }
            else if (!DAISY) { float line; float3 PLUM = CHILI ? dye(u,2)*0.35 : ::PLUM; if (M.w < 1.5) { f.x = abs(f.x)-0.5; line = f.y < 0.06 ? abs(length(f)-0.5) : 9; } else line = f.y < 0.0 && abs(f.x) < 0.9 ? abs(length(f-float2(0,0.75))-1.1) : 9; c = mix(c, PLUM, 1-smoothstep(0.008,0.013,line*M.z)); }
        }
        bool covered = REXIE && int(a.xc+0.5) == 1001+int(u[94].y) && hood(u,h) < rexHead(u,h);      // the roots of the teeth, under the hood
        if (a.w < W || a.l < W) c = SOFT; if (a.x < (CHILI ? 0.006 : W) && !covered) c = CHILI ? c*0.45 : PLUM;
    } else if (a.w <= d+1e-4) { float3 coat = dye(u,u[186].w);
        if (REXIE) {      // green to the end of the sleeve, then pink outside and white inside and along the front edge
            bool left = arm(u,20,p) < arm(u,16,p); float3 l = loc(u,left ? 20 : 16,p); l.x /= u[left ? 20 : 16].w; if (left) l.z = -l.z; float tuft = noise(float2(l.x*26,l.y*70)), edge = min(l.z+0.006, 0.034-l.y+0.02*(tuft-0.5));
            if (sleeve(l) < 0.004) coat = mix(coat, min(coat*1.14+0.03,1.0), tuft)*(0.92+0.10*tuft); else coat = mix(dye(u,1), mix(dye(u,4), dye(u,2), 0.25+0.55*(1-smoothstep(0.010,0.050,0.034-l.y))+0.3*(tuft-0.5)), smoothstep(-0.003,0.004,edge));
        } else if (STRAWBERRY) coat = mix(coat, dye(u,3), 0.35*smoothstep(0.1,-0.8,n.y)); else if (FRUIT) { float3 l = loc(u,16,p), r = loc(u,20,p); if (length_squared(r) < length_squared(l)) l = r; l.x /= u[16].w; coat = paw(coat, l.x-0.25, l.y, l.z); } c = fur(coat,upright(u,n),view); if (a.x < W) c = PLUM; }
    else if (a.l <= d+1e-4) { float3 coat = dye(u,u[186].y); if (STRAWBERRY) coat = mix(coat, dye(u,3), 0.35*smoothstep(0.1,-0.8,n.y)); else if (FRUIT) { float3 l = loc(u,24,p), r = loc(u,28,p); if (length_squared(r) < length_squared(l)) l = r; coat = paw(coat, l.x-0.10, l.z, l.y); } c = fur(coat,upright(u,n),view); if (a.x < W) c = PLUM; }
    else c = things(u,a,n,rz,view);
    return float4(saturate(c),1);
}
"""

/// Nothing but things: used to photograph the props of idle activities.
let bareParts = """
struct Parts { float f, w, ub, lb, l, x; float xc; };
APART static Parts parts(U u, float3 p) { Parts a; a.f = 9; a.w = 9; a.ub = 9; a.lb = 9; a.l = 9; float3 b = bits(u,p,0); a.x = b.x; a.xc = b.y; return a; }
"""
let bareShade = """
constant float3 PLUM = float3(0.42,0.15,0.36), SOFT = PLUM;
APART static float4 shade(U u, float3 p, float3 rz) {
    Parts a = parts(u,p); float2 e = float2(0.0012,-0.0012);
    float3 n = normalize(e.xyy*map(u,p+e.xyy)+e.yyx*map(u,p+e.yyx)+e.yxy*map(u,p+e.yxy)+e.xxx*map(u,p+e.xxx));
    return float4(saturate(things(u,a,n,rz,saturate(dot(n,rz)))),1);
}
"""
