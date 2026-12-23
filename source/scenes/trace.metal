// Light simulation for the product scenes: follows light rays through the 3D set. Loaded by scenes.swift.
#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal; using namespace raytracing;
struct Mat { packed_float3 color; float rough; float metal; float trans; float bump; float scale; int pattern; int layer; float glow; float front; };
struct Cam { float4 eye, right, up, fwd, sun, sunColor, gobo, misc, win; uint w, h, frame, pad; };   // gobo: clear centre x,y, clear radius, cell. misc: tan half fov, lens radius, focus distance, exposure
static uint hash(uint x) { x ^= x >> 16; x *= 0x7feb352d; x ^= x >> 15; x *= 0x846ca68b; x ^= x >> 16; return x; }
struct Rng { uint s; float next() { s = hash(s + 0x9e3779b9); return float(s >> 8) / 16777216.0; } float2 two() { float a = next(); return float2(a, next()); } };
static float h31(float3 p) { p = fract(p * float3(.1031,.1030,.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
static float noise(float3 p) { float3 i = floor(p), f = fract(p); f = f*f*(3-2*f);
    return mix(mix(mix(h31(i),h31(i+float3(1,0,0)),f.x),mix(h31(i+float3(0,1,0)),h31(i+float3(1,1,0)),f.x),f.y),
               mix(mix(h31(i+float3(0,0,1)),h31(i+float3(1,0,1)),f.x),mix(h31(i+float3(0,1,1)),h31(i+float3(1,1,1)),f.x),f.y),f.z); }
static float fbm(float3 p) { float s = 0, a = .5; for (int i = 0; i < 4; i++) { s += a*noise(p); p = p*2.03 + 7.1; a *= .5; } return s; }
static float cells(float3 p) { float3 i = floor(p), f = fract(p); float d = 9; for (int x=-1;x<2;x++) for (int y=-1;y<2;y++) for (int z=-1;z<2;z++) { float3 g = float3(x,y,z), o = float3(h31(i+g),h31(i+g+17.3),h31(i+g+41.7)); float3 r = g+o-f; d = min(d, dot(r,r)); } return d; }
// surface height, used to bend the normal so small relief catches the light
static float height(thread const Mat& m, float3 p, float2 uv) {
    float3 q = p*m.scale;
    switch (m.pattern) {
        case 1: return .5*cells(q) + .10*fbm(q*5);                                   // hand beaten brass
        case 2: return .25*sin(uv.x*170)*sin(uv.y*170) + .35*sin(uv.x*26+fbm(p*1.5)*2)*.12 + .5*fbm(q*3);    // silk
        case 3: return .6*pow(abs(sin(uv.x*17 + sin(uv.y*3)*1.2)), .5)*uv.y + .35*fbm(q*4);    // petal veins
        case 4: return fbm(float3(uv.x*26, uv.y*3, 1)) + .4*fbm(float3(uv.x*90, uv.y*9, 5));    // bark
        case 5: return -.8*smoothstep(.12, .0, cells(q*3)) + .1*fbm(q);              // orange peel pores
        case 6: { float a = atan2(uv.y, uv.x), r = length(uv); float s = abs(fract(a*10/6.28318+.02)-.5)*2; float w = smoothstep(.98,.90,s)*smoothstep(.86,.82,r);
                  return w*(.8+.7*noise(float3(a*26, r*9 + noise(float3(a*9,r*3,2))*2, 3))); }
        case 8: return fbm(q*2) + .8*noise(q*14);                                     // powder
        case 9: return fbm(q) + .35*fbm(q*6);                                         // lime plaster
        case 10: return fbm(q*float3(1,1,1)*3);                                       // clove
        case 11: return .8*pow(abs(sin((uv.y*9 - abs(uv.x)*3)*3.14)), .4) + smoothstep(.06,0.,abs(uv.x));
        case 14: return .5*noise(float3(uv.x*5, uv.y*70, 1)) + .25*noise(float3(uv.x*40, uv.y*190, 4));    // carrot skin
        case 15: return .35*noise(float3(atan2(uv.y,uv.x)*14, length(uv)*3, 2)) + .3*fbm(q*3);        // cut carrot, cut turmeric
        case 16: return .7*fbm(float3(uv.x*22, uv.y*16, 3)) + .5*fbm(q*4);                            // turmeric skin
        case 18: return .5*fbm(float3(uv.x*16, uv.y*2.5, 2));                                         // wood
        case 19: return .5*fbm(float3(uv.x*7, uv.y*2.2, 3));                            // oat flake
        default: return fbm(q);
    }
}
static float3 tint(thread const Mat& m, float3 p, float2 uv, texture2d_array<float> tex, thread float& rough, thread float& metal) {
    constexpr sampler S(filter::linear, mip_filter::linear, address::repeat); float3 c = m.color, q = p*m.scale;
    switch (m.pattern) {
        case 1: { float t = smoothstep(.42,.72, fbm(q*1.3+3)); c = mix(c, c*float3(.62,.50,.38), t*.75); rough += .16*t + .10*fbm(q*4); return c; }
        case 2: { float z = 0; float v = abs(uv.y) ; // zari border woven along both long edges
                  float b0 = m.glow > 0 ? 0 : 1; if (b0 > 0 && v > .0 && uv.y > float(m.layer)/100. ) { float yy = uv.y - float(m.layer)/100.; if (yy < 3.2) { float4 t = tex.sample(S, float2(uv.x/34.6, yy/3.2), 2u, bias(0.)); z = 1-smoothstep(.18,.45,t.b); if (yy < .25 || yy > 2.95) z = 1; } }
                  float butta = 0; if (z < .5) { float2 g = float2(uv.x, uv.y)/5.2; float row = floor(g.y); g.x += .5*fmod(abs(row),2.); float2 f = abs(fract(g)-.5); float2 s = floor(f*46)/46; butta = step(s.x*1.25+s.y, .085) * (1-step(s.x*1.25+s.y, .028)); if (uv.y > float(m.layer)/100.) butta = 0; }
                  float g = max(z, butta); c *= .82+.36*fbm(p*2.2); c = mix(c, float3(.83,.58,.24)*(.8+.4*noise(p*30)), g); metal = g*.85; rough = mix(rough, .36, g); return c; }
        case 3: { float v = saturate(uv.y); c = mix(c*float3(1.25,1.9,1.5)+float3(.10,.07,.03), c, smoothstep(.0,.42,v)); c *= .80 + .4*fbm(q*2); c = mix(c, c*float3(.55,.4,.45), smoothstep(.75,1.,abs(uv.x))*.5*fbm(q*5)); return c; }
        case 4: { float n = fbm(float3(uv.x*20, uv.y*3, 1)); c *= .55+.95*n; if (noise(float3(uv.x*60,uv.y*2,8)) > .78) c *= 1.35; return c; }
        case 5: c *= .86+.28*fbm(q*.8); return c;
        case 6: { float a = atan2(uv.y, uv.x), r = length(uv), s = abs(fract(a*10/6.28318+.02)-.5)*2;
                  float w = smoothstep(.985,.93,s + .05*noise(float3(r*20,a,1)))*smoothstep(.865,.84,r + .02*sin(a*10+1.5))*smoothstep(.05,.10,r);
                  bool lime = m.layer == 1; float3 flesh = mix(lime ? float3(.58,.47,.09) : float3(.74,.165,.008), lime ? float3(.80,.69,.24) : float3(.90,.31,.030), noise(float3(a*24, r*8 + noise(float3(a*9,r*3,2))*2, 3)));
                  c = mix(lime ? float3(.84,.82,.56) : float3(.86,.66,.38), flesh, w); c = mix(c, lime ? float3(.40,.42,.02) : float3(.74,.18,.012), smoothstep(.945,.965,r)); rough = mix(.5,.16,w); return c; }
        case 7: { float4 t = tex.sample(S, uv, uint(m.layer), bias(0.)); c = t.rgb*(.97+.06*noise(p*60)); float gold = m.trans; if (gold < 0) { } return c; }
        case 8: c *= .75+.5*noise(q*10); return c;
        case 9: { float n = fbm(q*.35), k = fbm(q*1.7+9); c = mix(c, c*float3(1.35,1.5,1.45), smoothstep(.45,.75,n)*.55); c *= .72+.5*k; return c; }
        case 10: c *= .5+1.*fbm(q*3); return c;
        case 11: c = mix(c, c*1.7+.03, smoothstep(.05,0.,abs(uv.x))*.6); c *= .75+.5*fbm(q*2); return c;
        case 13: c *= .8+.4*fbm(q); return c;
        case 14: { float n = noise(float3(uv.x*6, uv.y*85, 1)); c *= .82+.34*fbm(float3(uv.x*8, uv.y*22, 6)); c = mix(c, c*float3(.62,.42,.35), smoothstep(.76,.86,n)*.75); c = mix(c, float3(.20,.12,.02), smoothstep(.035,.0,uv.y)*.55); return c; }
        case 15: { float r = length(uv), a = atan2(uv.y,uv.x), k = .46+.035*sin(a*5+1.)+.02*sin(a*11); float core = smoothstep(k+.03, k-.03, r); c = mix(c, c*float3(1.10,1.45,1.6), core*.55); c = mix(c, c*float3(1.12,1.6,2.), smoothstep(.045,.0,abs(r-k))*.5); c *= .86+.28*noise(float3(a*13, r*3, 2)); return c; }
        case 16: { float n = fbm(float3(uv.x*9, uv.y*14, 3)); c = mix(c*float3(.55,.45,.40), c*float3(1.35,1.4,1.2), smoothstep(.28,.66,n)); return c; }
        case 17: { float s = smoothstep(.10,.075, abs(uv.x-.5 + .02*sin(uv.y*9)))*smoothstep(.04,.14,uv.y)*smoothstep(.96,.86,uv.y); c *= .7+.6*fbm(q); c = mix(c, float3(.42,.27,.15)*(.7+.5*fbm(q*4)), s); rough = mix(rough,.75,s); return c; }
        case 18: { float n = fbm(float3(uv.x*18, uv.y*2.5, 2)); c *= .65+.7*n; return c; }
        case 20: c = mix(m.layer == 1 ? c*float3(.80,.72,.7) : c*float3(.50,.30,.25), c, smoothstep(.15,1.,uv.y)); return c;     // honey and oil: darker where deep
        case 21: { float side = 1-smoothstep(1.35,1.62,p.z); c *= .85+.3*fbm(q*.3); c = mix(c, c*float3(.72,.50,.35)*(.75+.6*noise(float3(p.x*4.6,p.y*4.6,p.z*.5))), side); rough = mix(rough,.16,side); return c; }   // comb: honey runs down the cut sides
        case 19: { float n = fbm(float3(uv.x*6, uv.y*2, 1) + floor(p*1.3)*3.1); c *= .74+.52*n; c = mix(c, c*float3(.74,.60,.42), smoothstep(.16,.0,abs(uv.x))*.55); c = mix(c, c*float3(.90,.78,.60), smoothstep(.75,1.,length(uv))*.6); return c; }
        default: return c;
    }
}
static void basis(float3 n, thread float3& t, thread float3& b) { float s = n.z >= 0 ? 1. : -1., a = -1/(s+n.z), k = n.x*n.y*a; t = float3(1+s*n.x*n.x*a, s*k, -s*n.x); b = float3(k, s+n.y*n.y*a, -n.y); }
static float3 cosine(float3 n, float2 u) { float r = sqrt(u.x), a = 6.2831853*u.y; float3 t, b; basis(n,t,b); return normalize(t*r*cos(a)+b*r*sin(a)+n*sqrt(max(0.,1-u.x))); }
static float ggxD(float nh, float a) { float a2 = a*a, d = nh*nh*(a2-1)+1; return a2/(3.14159265*d*d); }
static float smithV(float nv, float nl, float a) { float a2 = a*a; return .5/(nl*sqrt(nv*nv*(1-a2)+a2)+nv*sqrt(nl*nl*(1-a2)+a2)+1e-5); }
static float3 schlick(float3 f, float c) { return f+(1-f)*pow(saturate(1-c),5.); }
static float3 room(float3 d, constant Cam& c) {             // warm room with one tall window and a dim red wall
    float3 e = mix(float3(.13,.075,.05), float3(.42,.31,.23), smoothstep(-.2,1.,d.z));
    float3 w = normalize(c.win.xyz), t, b; t = normalize(cross(float3(0,0,1), w)); b = cross(w,t);
    float k = dot(d,w); if (k > 0) { float2 q = float2(dot(d,t), dot(d,b))/k; float2 s = smoothstep(float2(.62,.80), float2(.55,.72), abs(q)); float bars = smoothstep(.02,.045,abs(q.x))*smoothstep(.02,.045,abs(q.y-.1)); e += float3(1.0,.86,.68)*c.win.w*s.x*s.y*bars; }
    float3 w2 = normalize(float3(-c.win.x, -c.win.y-.6, .5)); e += float3(.9,.55,.35)*1.3*smoothstep(.72,.95,dot(d,w2));
    return e; }
static float jaali(float3 p, float3 l, constant Cam& c) {   // sun through a carved stone screen, left open over the soap
    float2 q = p.xy + l.xy*((38.-p.z)/max(l.z,.05)), o = l.xy*(38./max(l.z,.05)); float2 g = (q-o)/c.gobo.w*6.2831853; float2 r = float2(g.x+g.y, g.x-g.y)*.5;
    float hole = smoothstep(-.10,.16, cos(r.x)+cos(r.y) - .28 + .22*cos(r.x*2)*cos(r.y*2)); float open = smoothstep(c.gobo.z*1.12, c.gobo.z*.95, length((q-o-c.gobo.xy)*float2(1,1)));
    return max(mix(.28, 1., hole), open); }
kernel void trace(uint2 id [[thread_position_in_grid]], constant Cam& c [[buffer(0)]], const device packed_float3* P [[buffer(1)]], const device packed_float3* N [[buffer(2)]], const device packed_float2* UV [[buffer(3)]],
                  const device uint* I [[buffer(4)]], const device uint* MI [[buffer(5)]], const device Mat* M [[buffer(6)]], device float4* acc [[buffer(7)]], device float4* aux [[buffer(8)]],
                  primitive_acceleration_structure as [[buffer(9)]], texture2d_array<float> tex [[texture(0)]]) {
    Rng r { hash(id.x + id.y*8192u) ^ hash(c.frame*7919u + 13u) }; float2 j = r.two();
    float2 s = (((float2(id)+j)/float2(c.w,c.h)*2-1)*float2(1,-1)+float2(c.right.w,c.up.w))*c.misc.x;   // right.w, up.w: lens shift
    float3 d = normalize(c.fwd.xyz + s.x*c.right.xyz + s.y*c.up.xyz), o = c.eye.xyz; { float2 u = r.two(); float a = 6.2831853*u.y, rr = sqrt(u.x)*c.misc.y; float3 f = o + d*(c.misc.z/dot(d,c.fwd.xyz)); o += (c.right.xyz*cos(a)+c.up.xyz*sin(a))*rr; d = normalize(f-o); }
    float3 L = 0, T = 1; float front = 0, proxy = 0; bool soft = false; int skips = 0; float3 proxyL = 0; bool soap = false;
    intersector<triangle_data> X; X.assume_geometry_type(geometry_type::triangle); X.force_opacity(forced_opacity::opaque);
    for (int b = 0; b < 6; b++) {
        ray ry(o, d, 1e-3, 1e5); auto h = X.intersect(ry, as);
        if (h.type == intersection_type::none) { L += T*min(room(d,c), b == 0 ? 1e3 : soft ? 2.6 : 12.); break; }
        uint t = h.primitive_id; uint3 i(I[t*3],I[t*3+1],I[t*3+2]); float2 bc = h.triangle_barycentric_coord; float3 w(1-bc.x-bc.y, bc.x, bc.y);
        float3 a0 = P[i.x], a1 = P[i.y], a2 = P[i.z], p = a0*w.x+a1*w.y+a2*w.z, ng = normalize(cross(a1-a0,a2-a0)), n = normalize(float3(N[i.x])*w.x+float3(N[i.y])*w.y+float3(N[i.z])*w.z);
        float2 uv = float2(UV[i.x])*w.x+float2(UV[i.y])*w.y+float2(UV[i.z])*w.z; Mat m = M[MI[t]];
        if (b == 0 && c.pad == 0 && m.pattern == 12 && skips < 6) { o = p + d*2e-3; skips++; proxy = 1; b--; continue; }     // the stand-in is only seen in shadows and reflections; the photo goes here
        if (dot(ng,d) > 0) ng = -ng; if (dot(n,ng) < 0) n = -n;
        if (b == 0 && c.pad == 1 && m.pattern == 12) { proxy = 1; }
        if (b == 0) { front = m.front; soap = m.pattern == 12;  }
        if (m.pattern != 2 && m.glow > 0) { L += T*float3(m.color)*m.glow; break; }
        if (m.bump > 0) { const float e = .006; float3 tt, bb; basis(n,tt,bb); float3 e1 = a1-a0, e2 = a2-a0; float2 u1 = float2(UV[i.y])-float2(UV[i.x]), u2 = float2(UV[i.z])-float2(UV[i.x]);
            float3 c1 = cross(e2,ng), c2 = cross(ng,e1); float det = dot(e1,c1); det = abs(det) < 1e-9 ? 1e-9 : det;
            float2 dt = (u1*dot(tt,c1)+u2*dot(tt,c2))/det, db = (u1*dot(bb,c1)+u2*dot(bb,c2))/det; float h0 = height(m,p,uv);
            float3 g = tt*(height(m,p+tt*e,uv+dt*e)-h0)/e + bb*(height(m,p+bb*e,uv+db*e)-h0)/e; g *= m.bump; float gl = length(g); if (gl > .9) g *= .9/gl; n = normalize(n - g); if (dot(n,-d) < .02) n = normalize(n - d*(.04+max(0.,dot(n,d)))); }
        float ro = m.rough, me = m.metal; float3 col = saturate(tint(m,p,uv,tex,ro,me)); ro = clamp(ro,.09,1.); float al = ro*ro; float3 f0 = mix(float3(.04),col,me), v = -d; float nv = max(dot(n,v),1e-3); float tr = m.pattern == 7 ? 0 : m.trans;
        { float2 u = r.two(); float3 l, tt, bb; basis(c.sun.xyz,tt,bb); float rr = sqrt(u.x)*c.sun.w, an = 6.2831853*u.y; l = normalize(c.sun.xyz + rr*(cos(an)*tt+sin(an)*bb));
          float nl = dot(n,l), gl = dot(ng,l); bool thru = gl < 0; if (l.z > 0 && (!thru || tr > 0)) { float g = jaali(p,l,c); if (g > .003) { ray sr(p + (thru ? -ng : ng)*2e-3, l, 1e-3, 1e4); X.accept_any_intersection(true); auto sh = X.intersect(sr, as); X.accept_any_intersection(false);
              if (sh.type == intersection_type::none) { float3 f = 0; if (thru) f = col*tr/3.14159*abs(nl); else if (nl > 0) { float3 hh = normalize(l+v); float3 F = schlick(f0,dot(hh,v)); f = (col*(1-me)*(1-F)*(1-tr)/3.14159 + F*min(ggxD(saturate(dot(n,hh)),al)*smithV(nv,nl,al),30.))*nl; }
                float3 q = T*f*c.sunColor.xyz*g; if (b > 0) q = min(q, 6.); L += q; } } } }
        float3 F = schlick(f0,nv); float ps = me > .5 ? 1. : clamp((F.x+F.y+F.z)/3.*(1-me)+me,.08,.95);
        if (r.next() < ps) { float2 u = r.two(); float3 tt, bb; basis(n,tt,bb); float ct = sqrt((1-u.x)/(1+(al*al-1)*u.x)), st = sqrt(max(0.,1-ct*ct)), an = 6.2831853*u.y; float3 hh = normalize(tt*st*cos(an)+bb*st*sin(an)+n*ct), l = reflect(d,hh); float nl = dot(n,l); if (nl <= 0 || dot(l,ng) <= 0) { l = ro > .4 ? cosine(ng, r.two()) : reflect(d, ng);   // cloth and powder scatter, only smooth things mirror
            nl = max(dot(n,l),.05); }
            float vh = saturate(dot(v,hh)), nh = saturate(dot(n,hh)); T *= min(schlick(f0,vh)*smithV(nv,nl,al)*4*nl*vh/max(nh,.05), 2.)/ps; soft = ro > .5; d = l; o = p + ng*2e-3; }
        else { soft = true; bool th = r.next() < tr; float3 nn = th ? -n : n; d = cosine(nn, r.two()); float3 gg = th ? -ng : ng; if (dot(d,gg) < 0) d = reflect(d,gg); T *= col*(1-me)*(1-F)/(1-ps); o = p + gg*2e-3; }
        if (b > 2) { float q = min(max(T.x,max(T.y,T.z)),.95); if (r.next() > q) break; T /= q; }
    }
    if (soap) proxyL = L; if (any(isnan(L)) || any(isinf(L))) L = 0; L = min(L, 40.);
    acc[id.y*c.w+id.x] += float4(L,1); aux[id.y*c.w+id.x] += float4(proxy, front, dot(proxyL,float3(.3333)), 0);
}
