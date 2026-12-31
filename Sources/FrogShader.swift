/// Froggo: a wide flat head, two enormous eyes that never agree, and hardly any body. Used when the shader is built with FROG defined.
/// Extra slots in `u`, filled by GooseRig:
/// 24, 28 back feet | 32, 33 hips | 69 mouth, 70 end of the tongue (w = how far out) | 71 where each pupil is: right out, up, left out, up, from the middle of the eye
/// 72 throat puffed out, how much he faces you (1 to -1), is a hand holding something | 73, 77 front feet (right, left) | 81, 82 shoulders | 83, 84 knees
let frogShape = """
constant float3 HEAD = float3(0.42,0.355,0.72), EYE = float3(0.25,0.375,0.27), EYEAT = float3(0.10,0.44,0.255);
// How far in front of the eyelid, which covers the back of the eye. It leans back when he faces you, so only the white shows,
// and slides forward over the top when he faces away, so none does
static float bare(U u, float3 q) { float t = u[72].y; return (q.x+(t > 0 ? 0.075-0.030*t : 0.075+0.125*t)+(t > 0 ? 0.28 : 0.50)*t*q.y)*0.93; }
static float eyes(U u, float3 p) { float3 h = loc(u,8,p), q = float3(h.xy,abs(h.z))-EYEAT; return (ell(q,EYE)-0.014*(1-smoothstep(-0.018,0.0,bare(u,q))))*0.92; }
static float toes(float3 f, float reach, float a, float b) {
    float g = 9; for (int k=-1;k<=1;k++) { float t = 0.62*k; g = smin(g, cap(f,float3(0),float3(cos(t)*reach,-0.008,sin(t)*reach),a,b), 0.03); } return g;
}
static float hand(U u, int i, int from, float3 p) { return smin(cap(p,u[from].xyz,u[i+3].xyz,0.075,0.050), toes(loc(u,i,p),0.085,0.034,0.038), 0.03); }
static float limbs(U u, float3 p) {
    if (RIDES) return u[72].z > 0.5 ? hand(u,73,81,p) : 9;
    float d = 9; for (int n=0;n<2;n++) { int i = 24+4*n; d = min(d, smin(smin(cap(p,u[32+n].xyz,u[83+n].xyz,0.135,0.090), cap(p,u[83+n].xyz,u[i+3].xyz,0.080,0.052), 0.04), toes(loc(u,i,p),0.155,0.045,0.050), 0.04)); }
    return min(d, min(hand(u,73,81,p),hand(u,77,82,p)));
}
static float feathers(U u, float3 p) {
    float3 h = loc(u,8,p), b = loc(u,4,p); float sq = u[12].w, d = ell(h,HEAD); b.y /= sq;
    if (u[72].x > 0.05) d = smin(d, ell(h-float3(0.20,-0.27,0),float3(0.22,0.17,0.32)*u[72].x), 0.06);
    d = smin(d, ell(b,float3(0.26,0.24,0.28))*min(sq,1.0), 0.05);
    return smin(d, limbs(u,p), 0.035)*0.9;
}
static float tongue(U u, float3 p) { return u[70].w < 0.02 ? 9 : smin(cap(p,u[69].xyz,u[70].xyz,0.050,0.036), length(p-u[70].xyz)-0.072, 0.04); }
"""

let frogParts = """
struct Parts { float f, w, ub, lb, l, x; float xc; };
static Parts parts(U u, float3 p) {
    Parts a; a.f = feathers(u,p); a.w = eyes(u,p); a.ub = tongue(u,p); a.lb = 9; a.l = 9;
    float2 e = extras(u,p,a.f); wear(e, held(u,p), 4); wear(e, vehicle(u,p), 5); a.x = e.x; a.xc = e.y; return a;
}
"""

let frogShade = """
constant float3 PLUM = float3(0.055,0.065,0.040), SOFT = PLUM;
static float line2(float2 p, float2 a, float2 b) { float2 d = b-a, q = p-a; return length(q-d*saturate(dot(q,d)/dot(d,d))); }
static float4 shade(U u, float3 p, float3 rz) {
    Parts a = parts(u,p); float d = all(a); float2 e = float2(0.0012,-0.0012);
    float3 n = normalize(e.xyy*map(u,p+e.xyy)+e.yyx*map(u,p+e.yyx)+e.yxy*map(u,p+e.yxy)+e.xxx*map(u,p+e.xxx));
    float view = saturate(dot(n,rz)), l = smoothstep(-0.75,0.95,upright(u,n).y*0.92+0.24*view); float3 c; const float W = 0.017;
    float3 green = mix(float3(0.300,0.460,0.165), float3(0.505,0.705,0.285), l), h = loc(u,8,p);
    float2 f = float2(-h.z,h.y);   // the face from the front, as you see it
    if (a.f <= d+1e-4) {
        c = green;
        if (h.x > 0 && ell(h,HEAD) < 0.03) {
            for (int s=-1;s<=1;s+=2) for (int k=0;k<2;k++) { float2 at = float2(s*0.56+(k-0.5)*0.090,0.088); c = mix(c, float3(0.98,0.60,0.51), 1-smoothstep(0.017,0.023,line2(f,at-float2(0.022,0.050),at+float2(0.022,0.050)))); }
            float j = u[12].x; if (j > 0.12) {
                float2 r = float2(0.085+0.10*j,0.030+0.20*j), m = (f-float2(0,-0.055-0.05*j))/r; float k = length(m);
                if (k < 1) c = length((f-float2(0,-0.055-0.17*j))/(r*float2(0.72,0.55))) < 1 ? float3(0.95,0.52,0.52) : float3(0.40,0.12,0.13);
                if (abs(k-1)*min(r.x,r.y) < 0.012) c = PLUM;
            } else { float2 m = f-float2(0,-0.020); if (m.y < 0.004) c = mix(c, PLUM, 1-smoothstep(0.011,0.016,abs(length(m)-0.060))); }
        }
        if (a.w < W || a.ub < W || a.x < W) c = PLUM;
    } else if (a.w <= d+1e-4) {
        c = mix(float3(0.86,0.80,0.72), float3(1.0,0.965,0.895), l);
        float3 q = float3(h.xy,abs(h.z))-EYEAT; float open = u[12].y, happy = u[12].z; float2 g = h.z > 0 ? u[71].xy : u[71].zw;
        if (open < 0.25 && happy < 0) { if (q.x > 0) { float y = 0.10-3.2*q.z*q.z; c = mix(c, PLUM, (1-smoothstep(0.016,0.022,abs(q.y-y)*0.75))*(1-smoothstep(0.165,0.175,abs(q.z)))); } }
        else {
            if (q.x > 0) c = mix(c, float3(0.02), 1-smoothstep(0.94,1.04,length((float2(q.z,q.y)-g)/float2(0.056,0.096))));
            float lid = open > 0.9 ? 1.0 : 0.40*(2*open-1)+0.02; if (happy < 0) lid = 1;   // the lids are green and come down from the top
            if (open < 0.12) { c = green; float y = -0.10+2.2*q.z*q.z; if (q.x > 0) c = mix(c, PLUM, (1-smoothstep(0.013,0.018,abs(q.y-y)*0.85))*(1-smoothstep(0.165,0.175,abs(q.z)))); }
            else if (q.y > lid) c = q.y < lid+0.024 ? PLUM : green;
        }
        float b = bare(u,q); if (b < 0.0) c = green; if (abs(b) < 0.010) c = PLUM;
        if (abs(h.z) < 0.011 || a.f < W || a.x < W || a.ub < W) c = PLUM;
    } else if (a.ub <= d+1e-4) c = mix(float3(0.80,0.33,0.38), float3(1.0,0.62,0.62), l);
    else c = things(u,a,n,rz,view);
    return float4(saturate(c),1);
}
"""
