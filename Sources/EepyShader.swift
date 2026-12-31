/// Eepysaurus and his strawberry chick. These stand in for the goose's own body when the shader is built with EEPY defined;
/// everything worn, held or driven is shared. Extra slots in `u`, filled by GooseRig:
/// 24, 28, 73, 77 feet (front right, front left, back right, back left) | 32, 33, 81, 82 their hips | 83-91 tail joints (w = radius)
/// 69-72 chick (w = right wing, eyes open, left wing) | 92 body length, head turn, is a paw holding something
let eepyShape = """
static float limb(U u, int i, int hip, float3 p) {
    bool grips = i == 24 && u[92].z > 0.5;   // slimmer when it holds something, so that shows
    float R = i < 32 ? u[92].w : 0;           // front legs are slimmer lying down
    float3 f = loc(u,i,p); float l = cap(p,u[hip].xyz,u[i+3].xyz+u[i+1].xyz*0.065,grips?0.160:0.178-R*0.065,grips?0.078:0.134-R*0.032); return -smin(-l, f.y+0.05, 0.05);
}
static float limbs(U u, float3 p, float k, float d) {
    if (RIDES) return u[92].z > 0.5 ? smin(d,limb(u,24,32,p),k) : d;
    return smin(smin(smin(smin(d,limb(u,24,32,p),k),limb(u,28,33,p),k),limb(u,73,81,p),k),limb(u,77,82,p),k);
}
static float tail(U u, float3 p) {
    float far = length(p-u[87].xyz)-0.55; if (far > 0.30) return far;
    // The nearest place on the joints is only a first guess: the tail is a smooth curve through them, so no joints show
    float best = 99, t = 0; for (int i=0;i<8;i++) { float3 a = u[83+i].xyz, d = u[84+i].xyz-a, q = p-a; float h = saturate(dot(q,d)/dot(d,d)), l = length_squared(q-d*h); if (l < best) { best = l; t = i+h; } }
    float4 c; for (int k=0;k<3;k++) {
        int i = clamp(int(t+0.5),1,7); float f = t-i+0.5; float4 a = u[82+i], b = u[83+i], e = u[84+i];
        c = 0.5*(1-f)*(1-f)*a+(0.5+f*(1-f))*b+0.5*f*f*e; if (k == 2) break;
        float3 v = (f-1)*a.xyz+(1-2*f)*b.xyz+f*e.xyz; t = clamp(t-dot(c.xyz-p,v)/max(dot(v,v),1e-5),0.0,8.0);
    }
    return (length(p-c.xyz)-c.w)*0.95;
}
static float feathers(U u, float3 p) {
    float3 b = loc(u,4,p); float sq = u[12].w, L = u[92].x; b.y /= sq; float3 q = b; q.x /= L;
    float d = ell(q-float3(0,0.0,0), float3(0.55,0.325,0.325)); d = smin(d, ell(q-float3(0.24,-0.02,0), float3(0.30,0.29,0.30)), 0.10);
    d *= min(sq,1.0)*min(L,1.0);
    d = smin(d, tail(u,p), 0.16);
    d = smin(d, min(cap(p,u[13].xyz,u[14].xyz,u[13].w,u[14].w), cap(p,u[14].xyz,u[15].xyz,u[14].w,u[15].w)), mix(0.13,0.07,u[92].w));
    float3 h = loc(u,8,p); float s = smin(ell(h,HR), ell(h-float3(0.265,-0.095,0), float3(0.175,0.100,0.165)), 0.075);
    d = smin(d, s, mix(0.12,0.03,u[92].w));
    return limbs(u,p,mix(0.045,0.022,u[92].w),d)*0.92;
}
static float jaw(U u, float3 p) { float3 h = loc(u,8,p)-float3(0.10,-0.150,0); h.xy = rot(h.xy,-0.8*u[12].x); return ell(h-float3(0.155,-0.010,0), float3(0.165,0.040,0.125)); }
// The chick: distance and which part. 0 berry, 1 leaf, 2 yellow
static float2 chick(U u, float3 p) {
    float3 q = loc(u,69,p); float far = length(q-float3(0,0.19,0))-0.30; if (far > 0.10) return float2(far,0);
    float d = smin(ell(q-float3(0,0.185,0),float3(0.140,0.155,0.140)), ell(q-float3(0,0.125,0),float3(0.165,0.122,0.165)), 0.06);
    float3 w = float3(q.x,q.y-0.185,abs(q.z)-0.115); w.zy = rot(w.zy,q.z > 0 ? u[69].w : u[71].w); d = smin(d, ell(w-float3(0,0.006,0.075),float3(0.036,0.050,0.098)), 0.02);
    float2 r = float2(d,0); float3 l = q-float3(0,0.338,0); float rr = length(l.xz), a = atan2(l.z,l.x); l.y += 2.6*rr*rr;
    add(r, max(rr-(0.068+0.038*cos(a*5)), abs(l.y)-0.010)*0.65-0.004, 1); add(r, cap(q,float3(0,0.335,0),float3(-0.015,0.400,0),0.014,0.017), 1);
    add(r, ell(q-float3(0.150,0.195,0),float3(0.040,0.020,0.030)), 2);
    float3 f = float3(q.x-0.06,q.y-0.012,abs(q.z)-0.080); float t = ell(f,float3(0.055,0.018,0.030)); for (int k=-1;k<=1;k++) t = smin(t, cap(f,float3(0.02,0,0),float3(0.095-0.012*abs(k),0,0.040*k),0.014,0.013), 0.012); add(r, t, 2);
    return float2(r.x*0.8, r.y);
}
"""

let eepyParts = """
struct Parts { float f, w, ub, lb, l, x; float xc; };
static Parts parts(U u, float3 p) {
    Parts a; a.f = feathers(u,p); a.w = chick(u,p).x; a.ub = 9; a.lb = jaw(u,p); a.l = 9;
    float2 e = extras(u,p,a.f); wear(e, held(u,p), 4); wear(e, vehicle(u,p), 5); a.x = e.x; a.xc = e.y; return a;
}
"""

let eepyShade = """
constant float3 PLUM = float3(0.27,0.17,0.17), SOFT = float3(0.36,0.42,0.52);
static float lit(float3 n, float view) { return smoothstep(-0.75,0.95,n.y*0.92+0.24*view); }
static float hexagon(float2 p, float r) { p = abs(p); return max(p.x*0.866+p.y*0.5, p.y)-r; }
// How far inside the white, in model units: one stripe from the chin straight down the throat and chest, between the legs, along the belly and under the tail
static float pale(U u, float3 p, float3 n) {
    float3 a = u[15].xyz-u[13].xyz; float len = length(a); a /= len; float3 q = p-u[13].xyz; float along = dot(q,a), t = saturate(along/len); q -= a*dot(q,a);
    // The throat faces the way the head does at the top, and the way the body does at the bottom
    float turn = u[92].y*smoothstep(0.0,0.8,t); float3 f = u[4].xyz*cos(turn)-u[6].xyz*sin(turn)-float3(0,0.35,0); f = normalize(f-a*dot(f,a));
    float3 h = loc(u,8,p), b = loc(u,4,p); float W = mix(0.060,0.175,smoothstep(-0.24,0.08,b.y));   // narrows to pass between the legs
    float throat = min(mix(W,0.25,smoothstep(0.45,1.0,t))-abs(dot(q,cross(a,f))), dot(q,f)), chin = -0.128-h.y;
    float under = min(W-abs(b.z), 0.2*dot(n,normalize(0.5*u[4].xyz-0.85*u[5].xyz))); if (b.x < -0.42*u[92].x) under = 0.10*(-0.45-n.y);
    if (length(h) < 0.42 || u[92].w > 0.2) under = -1;
    return min(min(max(min(min(throat,chin),along+0.10), under), 0.25-u[92].w), max(limbs(u,p,0.001,1.0)-0.004, b.y+0.20));   // the legs stay blue
}
static float3 berry(U u, float3 p, float3 n, float view) {
    float2 k = chick(u,p); float l = lit(upright(u,n),view); float3 q = loc(u,69,p);
    if (k.y > 1.5) return mix(float3(0.88,0.62,0.12),float3(1.0,0.88,0.36),l);
    if (k.y > 0.5) return mix(float3(0.28,0.50,0.16),float3(0.55,0.78,0.30),l);
    float3 c = mix(float3(0.80,0.20,0.27),float3(1.0,0.47,0.46),l); if (abs(q.z) > 0.150) return c;
    float3 s = normalize((q-float3(0,0.165,0))/float3(0.155,0.17,0.155)); float az = atan2(abs(s.z),s.x), el = asin(clamp(s.y,-1.0,1.0));
    c = mix(c, float3(1.0,0.66,0.66), 1-smoothstep(0.75,1.0,length(float2((az-0.86)/0.17,(el-0.06)/0.09))));
    float2 e = float2(az-0.37,el-0.36); float open = u[70].w, R = length(e)/0.34;
    if (open > 0.3) { if (R < 1.12) c = R > 1 ? PLUM : float3(1); float m = length((e+float2(0.07,0.02))/float2(0.225,0.25)); if (m < 1) c = length(e+float2(0.0,-0.10))<0.07 ? float3(1) : float3(0.20,0.08,0.08); }
    else if (abs(e.y+0.9*e.x*e.x*2-0.03) < 0.045 && abs(e.x) < 0.25) c = PLUM;
    float2 g = az < 0.30 ? float2(az,el+0.62) : float2(az-0.62,el+0.24); float w = 0.075*saturate((0.13-g.y)/0.2); float sd = max(abs(g.x)-w, abs(g.y)-0.11);
    if (sd < 0.030) c = sd < 0 ? float3(1.0,0.83,0.32) : float3(0.62,0.22,0.16);
    return c;
}
static float4 shade(U u, float3 p, float3 rz) {
    Parts a = parts(u,p); float d = all(a); float2 e = float2(0.0012,-0.0012);
    float3 n = normalize(e.xyy*map(u,p+e.xyy)+e.yyx*map(u,p+e.yyx)+e.yxy*map(u,p+e.yxy)+e.xxx*map(u,p+e.xxx));
    float view = saturate(dot(n,rz)), l = lit(upright(u,n),view); float3 c; const float W = 0.0125;
    float3 snow = mix(float3(0.80,0.84,0.95), float3(1.0,1.0,1.0), l);
    if (a.f <= d+1e-4) {
        c = mix(float3(0.545,0.735,0.945), float3(0.800,0.935,1.0), l);
        float3 h = loc(u,8,p), b = loc(u,4,p); float w = pale(u,p,n); 
        // Measured along the skin, so the outline is as thin where the edge is shallow as where it is steep
        if (abs(w) < 0.03) { const float s = 0.004; float3 g = (float3(pale(u,p+float3(s,0,0),n),pale(u,p+float3(0,s,0),n),pale(u,p+float3(0,0,s),n))-w)/s; g -= n*dot(g,n); w /= clamp(length(g),0.08,4.0); }
        c = mix(c, snow, smoothstep(-0.003,0.003,w)); c = mix(c, PLUM, 0.75*(1-smoothstep(0.004,0.008,abs(w))));
        float inHead = 1-smoothstep(0.0,0.03,ell(h,HR));
        // Three hexagons on each hip
        if (inHead < 0.5 && abs(b.z) > 0.10) { float2 q = float2(b.x+0.215*(u[92].x-1),b.y); float x = min(hexagon(q-float2(-0.245,0.130),0.052), min(hexagon(q-float2(-0.275,-0.005),0.060), hexagon(q-float2(-0.125,0.045),0.044)));
            c = mix(c, mix(float3(0.50,0.72,0.62),float3(0.70,0.88,0.75),l), 1-smoothstep(-0.002,0.002,x)); c = mix(c, PLUM, 0.8*(1-smoothstep(0.004,0.008,abs(x)))); }
        if (inHead > 0.5) {
            float3 s = normalize(h/HR); float az = atan2(abs(s.z),s.x), el = asin(clamp(s.y,-1.0,1.0));
            float bl = length(rot(float2(az-1.47,el+0.13),0.12)/float2(0.21,0.09)); c = mix(c, float3(0.97,0.61,0.62), 1-smoothstep(0.94,1.0,bl)); c = mix(c, PLUM, 0.55*(1-smoothstep(0.05,0.10,abs(bl-1.02))));
            float2 q = float2(-(az-0.96),el-0.10); float open = u[12].y; const float R = 0.215;
            if (open > 0.22) { float k = length(q/float2(R,R*1.05*open)); c = mix(c, float3(0.20,0.09,0.07), 1-smoothstep(0.96,1.02,k)); c = mix(c, float3(1), 1-smoothstep(0.85,1.05,length((q-float2(0.030,0.085*open))/float2(0.045,0.055*open)))); }
            else { float y = u[12].z*(q.x*q.x/R-R*0.45)*0.95; c = mix(c, PLUM, (1-smoothstep(0.030,0.040,abs(q.y-y)))*(1-smoothstep(R*0.95,R*1.05,abs(q.x)))); }
        }
        if (a.w < W || a.x < W) c = PLUM; else if (a.lb < W*0.6 && u[12].x > 0.08) c = PLUM;
    } else if (a.w <= d+1e-4) { c = berry(u,p,n,view); if (a.x < W) c = PLUM; }
    else if (a.lb <= d+1e-4) c = n.y > 0.3 && u[12].x > 0.10 ? float3(0.90,0.42,0.46) : snow;
    else c = things(u,a,n,rz,view);
    return float4(saturate(c),1);
}
"""
