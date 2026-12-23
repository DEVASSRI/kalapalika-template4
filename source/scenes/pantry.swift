// Ingredients for the Honey & Oats, Shea Peppermint and Carrot Turmeric pictures. Units are centimetres.
import Foundation
import simd

/// A round stem that follows a curve.
func tube(_ n: Int, _ seg: Int = 20, _ c: (Float) -> V3, _ rad: (Float, Float) -> Float) -> Mesh {
    sheet(seg, n) { u, v in
        let d = normalize(c(min(v+0.01, 1)) - c(max(v-0.01, 0))), s = normalize(cross(d, abs(d.z) > 0.9 ? V3(0,1,0) : V3(0,0,1))), w = cross(s, d), a = u*2 * .pi
        return (c(v) + (s*cos(a) + w*sin(a))*rad(u, v), SIMD2(u, v)) }
}
/// Flat round face, for cut ends. Its uv runs from -1 to 1.
func disc(_ R: Float, dome: Float = 0) -> Mesh { sheet(80, 24) { u, v in let a = u*2 * .pi, r = v*R; return (V3(r*cos(a), r*sin(a), dome*(1-v*v)), SIMD2(cos(a)*v, sin(a)*v)) } }
/// Rough lump: a ball cut by random flat faces, with softened edges.
func chunk(_ R: Float, _ r: inout Rand, faces: Int = 13) -> Mesh {
    var f: [(V3, Float)] = []; for _ in 0..<faces { f.append((normalize(V3(r.f(-1,1), r.f(-1,1), r.f(-1,1))+V3(0.001,0,0)), r.f(0.62,1.0))) }
    return ball(R, 90).map { p in let d = p/R; var s: Float = 1; for (n, h) in f { let k = max(dot(d, n), 0)/h; s += pow(k, 14) }; return p*pow(s, -1/14)*(1+0.012*sin(d.x*19+d.y*13)*sin(d.z*17)) }
}

// ---- honey, oats, honeycomb
/// One rolled oat: a thin oval flake, bent, with a crease along it.
func oat(_ r: inout Rand) -> Mesh { let L = r.f(0.42,0.54), W = L*r.f(0.62,0.78), b = r.f(-0.10,0.16), a = r.f(0,6), k = r.f(-0.08,0.08)
    return sheet(26, 16) { u, v in let t = u*2 * .pi, top = v < 0.5, q = top ? v*2 : (1-v)*2, e = 1+0.05*sin(t*3+a)+0.035*sin(t*7+2*a); let x = W*q*cos(t)*e, y = L*q*sin(t)*e
        let th = 0.045*sqrt(max(1-q*q, 0)); let crease = top ? 0.030*exp(-pow(x/(W*0.10), 2))*(1-q*q) : 0
        return (V3(x, y, (top ? th : -th) - crease + b*(x*x+0.6*y*y) + k*x*y*3), SIMD2(x/W, y/L)) } }
/// Loose pieces dropped one by one: each lies on whatever is already below it, tilted the way that surface slopes.
struct Pile { let n = 420; let cell: Float; let x0: Float, y0: Float; var h: [Float]
    init(x: Float, y: Float, half: Float, floor: (Float, Float) -> Float) { cell = 2*half/420; x0 = x-half; y0 = y-half; h = [Float](repeating: 0, count: 420*420); for j in 0..<n { for i in 0..<n { h[j*n+i] = floor(x0+Float(i)*cell, y0+Float(j)*cell) } } }
    func at(_ x: Float, _ y: Float) -> Float { h[min(max(Int((y-y0)/cell), 0), n-1)*n + min(max(Int((x-x0)/cell), 0), n-1)] }
    mutating func drop(_ m: Mesh, _ x0: Float, _ y0: Float, reach a: Float) -> Mesh { var x = x0, y = y0
        func mean(_ x: Float, _ y: Float) -> Float { (at(x,y)*2+at(x+a*0.7,y)+at(x-a*0.7,y)+at(x,y+a*0.7)+at(x,y-a*0.7))/6 }
        for _ in 0..<40 { var best = mean(x,y)-0.15, to: (Float,Float)? = nil; for k in 0..<8 { let q = Float(k) * .pi/4, u = x+0.22*cos(q), v = y+0.22*sin(q), z = mean(u,v); if z < best { best = z; to = (u,v) } }; guard let g = to else { break }; x = g.0; y = g.1 }    // slides down until it finds a place to stay
        let sx = min(max((at(x+a,y)-at(x-a,y))/(2*a), -0.45), 0.45), sy = min(max((at(x,y+a)-at(x,y-a))/(2*a), -0.45), 0.45)
        let t = m.turned(atan(sy)*180 / .pi, V3(1,0,0)).turned(-atan(sx)*180 / .pi, V3(0,1,0)).moved(x, y, 0); var gap: [Float] = []
        for p in t.p { gap.append(at(p.x,p.y)-p.z) }; gap.sort(); let q = t.moved(0, 0, gap[gap.count*94/100])
        for p in q.p { let i = Int((p.x-x0)/cell), j = Int((p.y-y0)/cell); for dj in -1...1 { for di in -1...1 { let c = i+di, d = j+dj; if c >= 0, c < n, d >= 0, d < n { h[d*n+c] = max(h[d*n+c], p.z) } } } }
        return q }
}
/// Piece of honeycomb. Returns the wax and the honey that fills its cells.
func honeycomb(_ RX: Float, _ RY: Float, _ H: Float, _ r: inout Rand) -> (wax: Mesh, honey: Mesh) {
    var wax = Mesh(), honey = Mesh(); let c: Float = 0.36, dx = c*sqrt(3), a0 = r.f(0,6)
    func corner(_ k: Int, _ s: Float) -> SIMD2<Float> { let a = (Float(k)*60+30) * .pi/180; return SIMD2(cos(a), sin(a))*s }
    func hex(_ u: Float, _ s: Float) -> SIMD2<Float> { let q = u*6, k = min(Int(q), 5), f = q-Float(k); return corner(k,s)*(1-f)+corner(k+1,s)*f }
    for j in -14...14 { for i in -14...14 { let x = Float(i)*dx + (j % 2 == 0 ? 0 : dx/2), y = Float(j)*c*1.5, a = atan2(y/RY, x/RX)
        _ = a; if max(abs(x)-0.30, 0)/RX > 1 || max(abs(y)-0.30, 0)/RY > 1 { continue }
        let top = H+0.05*sin(x*1.3+a0)+0.05*sin(y*1.7)+r.f(-0.015,0.015), fill = r.f() < 0.10 ? r.f(0.5,0.9) : r.f(0.06,0.20)
        let line: [(Float, Float)] = [(1.0,0),(1.0,top-0.10),(0.985,top-0.02),(0.93,top+0.012),(0.86,top-0.01),(0.82,top-0.08),(0.80,top-0.5),(0.80,top-1.0)]
        wax.add(sheet(24, line.count-1) { u, v in let q = line[min(Int((v*Float(line.count-1)).rounded()), line.count-1)], h = hex(u, c*q.0); return (V3(x+h.x, y+h.y, max(q.1,0)), SIMD2(u, v)) })
        honey.add(sheet(24, 6) { u, v in let h = hex(u, c*0.83*v); return (V3(x+h.x, y+h.y, top-fill+0.05*pow(v,6)), SIMD2(u, v)) }) } }
    let cut = { (p: V3) -> V3 in var q = p; q.x += 0.05*sin(p.y*2.3+a0)+0.03*sin(p.x*3.1); q.y += 0.05*sin(p.x*1.9+a0*2)+0.03*sin(p.y*3.7)
        let ex = RX+0.10*sin(q.y*1.1+a0)+0.03*sin(q.y*4+q.z*2), ey = RY+0.10*sin(q.x*0.9+a0)+0.03*sin(q.x*4.3+q.z*2)+0.10*q.x/RX; q.x = min(max(q.x,-ex),ex); q.y = min(max(q.y,-ey),ey); return q }
    return (wax.map(cut), honey.map(cut)) }
/// Honey that has run out under the comb.
func puddle(_ RX: Float, _ RY: Float, _ a: Float) -> Mesh { sheet(120, 24) { u, v in let t = u*2 * .pi, k = pow(pow(abs(cos(t)), 5)+pow(abs(sin(t)), 5), -0.2), w = 1+0.07*sin(t*3+a)+0.05*sin(t*5+a*2)
    return (V3(RX*k*w*v*cos(t), RY*k*w*v*sin(t), 0.02+0.10*pow(1-pow(v,6),0.5)), SIMD2(u, 0.10+0.45*v)) } }
/// Wooden honey dipper along z: ribbed head at the bottom, handle above.
func dipper() -> (head: Mesh, handle: Mesh) { var p: [(Float, Float)] = [(0,0),(0.35,0.02)]
    for k in 0..<6 { let z = 0.10+Float(k)*0.40, R = 0.98*sin(.pi*(0.24+0.60*Float(k)/5)); p += [(R*0.93,z),(R,z+0.05),(R,z+0.17),(R*0.93,z+0.22),(0.46,z+0.25),(0.46,z+0.36)] }
    return (lathe(p + [(0.40,2.6),(0.33,2.75)], seg: 90, smooth: 3), lathe([(0.33,2.75),(0.25,3.6),(0.23,7),(0.26,10.2),(0.36,10.8),(0.38,11.2),(0.26,11.6),(0,11.7)], seg: 60, smooth: 8)) }

// ---- shea, olive, peppermint
func mintLeaf(_ L: Float, _ r: inout Rand) -> Mesh { let c = r.f(-0.16,-0.02), a = r.f(0,6), W = L*r.f(0.29,0.34)
    return sheet(28, 66) { u, v in let x = u*2-1, body = pow(sin(.pi*pow(min(v*0.99+0.006,1),0.78)), 0.72), saw = 1+0.075*(1-abs(fract1(v*12)*2-1))*body, w = W*body*saw
        let vein = pow(abs(sin((v*8-abs(x)*2.2) * .pi)), 0.55), quilt = 0.020*L*vein*(1-abs(x)*0.5)*body
        return (V3(x*w, v*L, abs(x)*w*0.30 + quilt - 0.03*L*exp(-x*x*90) + c*L*v*v + 0.025*L*sin(v*7+x*2.5+a)*abs(x)), SIMD2(x, v)) } }
func fract1(_ x: Float) -> Float { x - x.rounded(.down) }
/// Peppermint sprig lying down, tip towards +y. Leaves touch the cloth where they would sag onto it.
func mintSprig(_ L: Float, _ r: inout Rand) -> (leaves: Mesh, stem: Mesh) { var m = Mesh(); let b = r.f(-0.9,0.9), line = { (t: Float) in V3(b*sin(t*2.6), t*L, 0.22+0.55*sin(t * .pi*0.8)) }
    for k in 0..<6 { let t = 0.14+0.155*Float(k), s = (1-0.62*pow(Float(k)/5, 1.3))*L*0.40, p = line(t), flat = k % 2 == 0
        for side in [Float(-1), 1] { let out = flat ? r.f(58,74) : r.f(22,40), lift = flat ? r.f(2,12) : (side < 0 ? r.f(28,44) : r.f(10,20))
            m.add(mintLeaf(s*r.f(0.92,1.06), &r).turned(side*r.f(8,24), V3(0,1,0)).turned(lift, V3(1,0,0)).turned(-side*out).moved(p.x, p.y, p.z)) } }
    let e = line(0.98); for k in 0..<5 { m.add(mintLeaf(L*r.f(0.10,0.15), &r).turned(r.f(35,60), V3(1,0,0)).turned(Float(k)*72+r.f(-10,10)).moved(e.x, e.y, e.z)) }
    return (m.map { V3($0.x, $0.y, $0.z < 0.10 ? 0.02+0.08*exp(($0.z-0.10)*1.5) : $0.z) }, tube(60, 14, line) { _, v in 0.17-0.08*v }) }
func olive(_ r: inout Rand) -> Mesh { let k = r.f(0.92,1.08); return ball(1, 44).map { let t = $0.z; return V3($0.x*0.80, $0.y*0.80, t*1.10 - 0.14*exp(-($0.x*$0.x+$0.y*$0.y)*26)*(t > 0 ? 1 : 0))*k }.turned(r.f(70,100), V3(1,0,0)).turned(r.f(0,360)) }
func sheaNut(_ r: inout Rand) -> Mesh { let k = r.f(0.92,1.1); return ball(1, 48).map { V3($0.x*0.98, $0.y*0.92, $0.z*(1.42+0.12*$0.z))*k }.turned(r.f(74,100), V3(1,0,0)).turned(r.f(0,360)) }
/// Shea butter heaped with a spoon: soft folds that wind up to a peak.
func butterSwirl(_ R: Float, _ h: Float) -> Mesh { sheet(220, 90) { u, v in let t = u*2 * .pi, q = v, s = 0.5+0.5*sin(t + q*13), f = pow(s, 0.6)
    let z = h*(1-pow(q,1.5)) + 0.20*R*0.5*f*(1-q)*min(q*5,1) + 0.05*R*f*(1-pow(q,8)); return (V3(R*q*cos(t)+0.10*R*(1-q)*(1-q), R*q*sin(t), z), SIMD2(u, v)) } }

// ---- carrot, turmeric, bergamot
/// Carrot lying along -y, crown at the origin. Returns the root and its cut green stalks.
func carrot(_ L: Float, _ R: Float, _ r: inout Rand) -> (root: Mesh, stalks: Mesh) { let a = r.f(0,6), b = r.f(-0.35,0.35), c = { (t: Float) in V3(b*sin(t*3), -t*L, 0) }
    let root = tube(260, 72, c) { u, v in let body = pow(min(v/0.045,1), 0.5)*(0.90-0.62*pow(v,1.25))*(v > 0.90 ? pow(max((1-v)/0.10,0), 0.8)*0.86+0.14*(1-(v-0.9)/0.1) : 1)
        let ring = 0.010*sin(v*31+a+2.5*sin(u*6.283+a))*sin(v*13+a) - 0.030*pow(abs(sin(v*23+a+1.2*sin(u*6.283+v*5))),24)*(0.5+0.5*sin(u*6.283*2+v*17)); return R*max(body,0)*(1+ring+0.03*sin(u*12.57+a)) }
    var s = Mesh(); for k in 0..<7 { let q = Float(k)/7*6.283, l = r.f(1.6,3.4), o = V3(0.36*cos(q), 0, 0.36*sin(q))*(k == 0 ? 0 : 1)*R*0.75, d = V3(cos(q)*r.f(0.1,0.45), 1, sin(q)*r.f(0.05,0.35)), w = r.f(-0.3,0.3)
        s.add(tube(24, 12, { t in o + d*l*t + V3(w*t*t,0,0) - V3(0,0.12,0) }) { _, v in 0.17*(1-0.25*v) }); let e = o+d*l+V3(w,0,0)-V3(0,0.12,0); s.add(disc(0.127).turned(-90, V3(1,0,0)).moved(e.x,e.y,e.z)) }
    return (root, s) }
/// Carrot coin: returns the cut face and the skin round it.
func carrotCoin(_ R: Float, _ H: Float) -> (face: Mesh, skin: Mesh) { (disc(R, dome: 0.01).moved(0,0,H), sheet(90, 10) { u, v in let a = u*2 * .pi, b = R+0.03*sin(v * .pi); return (V3(b*cos(a), b*sin(a), H*(1-v)), SIMD2(u, v*0.06)) }) }
/// Turmeric finger along y with side knobs, one end cut to show the orange inside.
func turmeric(_ L: Float, _ R: Float, _ r: inout Rand) -> (skin: Mesh, cut: Mesh) { let b = r.f(0.4,1.0)*(r.f() < 0.5 ? -1 : 1), a = r.f(0,6), n = L/0.62
    func ringed(_ v: Float, _ u: Float, _ k: Float) -> Float { 1+0.075*pow(abs(sin(v*k * .pi+0.35*sin(u*6.283+a))), 7)+0.05*sin(v*9+a)+0.03*sin(u*12.57+v*8) }
    let c = { (t: Float) in V3(b*sin(t * .pi), t*L, 0.12*sin(t*5+a)) }
    var skin = tube(190, 48, c) { u, v in R*pow(min((1-v)/0.12,1), 0.55)*(0.88+0.12*sin(v * .pi))*ringed(v,u,n) }; let away = simd_quatf(from: V3(0,0,1), to: -normalize(c(0.01)-c(0))), at = c(0); let cut = disc(R*0.90).map { away.act($0) + at }
    for (t, s, l) in [(Float(0.34), Float(1), r.f(1.6,2.5)), (0.62, -1, r.f(1.0,1.7))] { let o = c(t), k = R*0.72; skin.add(tube(80, 36, { q in o + V3(s*(R*0.3+l*q), 0.55*l*q+0.25*l*q*q, 0.05*q) }) { u, v in k*pow(min((1-v)/0.30,1), 0.55)*ringed(v,u,l/0.55) }) }
    return (skin, cut) }
