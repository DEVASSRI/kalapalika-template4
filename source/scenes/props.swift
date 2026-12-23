// 3D shapes for the product scenes. Units are centimetres; z is up, y points away from the camera.
import Foundation
import simd
typealias V3 = SIMD3<Float>
struct Material { var r: Float, g: Float, b: Float; var rough: Float = 0.5, metal: Float = 0, trans: Float = 0, bump: Float = 0, scale: Float = 1; var pattern: Int32 = 0, layer: Int32 = 0; var glow: Float = 0, front: Float = 0 }
struct Rand { var s: UInt64; mutating func f(_ a: Float = 0, _ b: Float = 1) -> Float { s = s &* 6364136223846793005 &+ 1442695040888963407; return a + (b-a)*Float((s >> 33) & 0xFFFFFF)/16777216 } }
struct Mesh { var p: [V3] = [], uv: [SIMD2<Float>] = [], t: [SIMD3<UInt32>] = []
    func map(_ f: (V3) -> V3) -> Mesh { var m = self; m.p = p.map(f); return m }
    func moved(_ x: Float, _ y: Float, _ z: Float) -> Mesh { map { $0 + V3(x,y,z) } }
    func scaled(_ s: Float) -> Mesh { map { $0*s } }
    func turned(_ deg: Float, _ axis: V3 = V3(0,0,1)) -> Mesh { let q = simd_quatf(angle: deg * .pi/180, axis: normalize(axis)); return map { q.act($0) } }
    func resting(_ x: Float, _ y: Float, _ z: Float) -> Mesh { let lo = p.map(\.z).min()!; return moved(x, y, z-lo+0.01) }   // lowest point touches z
    mutating func add(_ m: Mesh) { let k = UInt32(p.count); p += m.p; uv += m.uv; t += m.t.map { $0 &+ SIMD3(repeating: k) } }
}
/// Surface from a grid of points.
func sheet(_ nu: Int, _ nv: Int, _ f: (Float, Float) -> (V3, SIMD2<Float>)) -> Mesh { var m = Mesh()
    for j in 0...nv { for i in 0...nu { let q = f(Float(i)/Float(nu), Float(j)/Float(nv)); m.p.append(q.0); m.uv.append(q.1) } }
    let w = UInt32(nu+1); for j in 0..<UInt32(nv) { for i in 0..<UInt32(nu) { let a = j*w+i; m.t.append(SIMD3(a,a+1,a+w+1)); m.t.append(SIMD3(a,a+w+1,a+w)) } }; return m }
/// Turned on a wheel: (radius, height) points, smoothed.
func lathe(_ pr: [(Float, Float)], seg: Int = 160, smooth: Int = 5, wobble: Float = 0) -> Mesh { var q: [(Float,Float)] = []; let n = pr.count
    for i in 0..<n-1 { let a = pr[max(i-1,0)], b = pr[i], c = pr[i+1], d = pr[min(i+2,n-1)]
        for k in 0..<smooth { let t = Float(k)/Float(smooth), t2 = t*t, t3 = t2*t; func f(_ a: Float,_ b: Float,_ c: Float,_ d: Float) -> Float { let m0 = (c-a)*0.35, m1 = (d-b)*0.35; return (2*t3-3*t2+1)*b+(t3-2*t2+t)*m0+(-2*t3+3*t2)*c+(t3-t2)*m1 }; q.append((max(0,f(a.0,b.0,c.0,d.0)), f(a.1,b.1,c.1,d.1))) } }
    q.append(pr[n-1]); return sheet(seg, q.count-1) { u, v in let k = min(Int((v*Float(q.count-1)).rounded()), q.count-1), a = u*2 * .pi, r = q[k].0*(1+wobble*sin(a*3+1)); return (V3(r*cos(a), r*sin(a), q[k].1), SIMD2(u*30, v*10)) } }
func ball(_ r: Float, _ n: Int = 24) -> Mesh { sheet(n, n/2) { u, v in let a = u*2 * .pi, b = v * .pi; return (V3(r*sin(b)*cos(a), r*sin(b)*sin(a), r*cos(b)), SIMD2(u,v)) } }

func petal(_ L: Float, _ W: Float, cup: Float, curl: Float, _ r: inout Rand, notch: Float = 0.10) -> Mesh { let a = r.f(0,6), b = r.f(0,6), k = r.f(0.7,1.3), tw = r.f(-0.25,0.25)
    return sheet(26, 26) { u, v in let x = u*2-1; let w = W*0.5*pow(sin(.pi*pow(v*0.88+0.045, 1.35)), 0.62)
        let y = v*L*(1 - 0.10*x*x*v) - notch*L*exp(-x*x*14)*v*v; let edge = x*x*x*x*0.5+v*v*v*v*0.5
        let z = cup*W*0.5*x*x*sin(min(v*1.4,1) * .pi*0.5) + curl*L*(v*v*v) - curl*0.5*L*edge*abs(x) + 0.045*L*edge*sin(x*7+a)*k + 0.03*L*sin(v*8+b)*edge + tw*x*w*v*0.6
        return (V3(x*w, y, z), SIMD2(x, v)) } }
/// Loose petals lying on something flat.
func strewn(_ r: inout Rand, L: Float) -> Mesh { let flip: Float = r.f() < 0.35 ? 180 : 0
    return petal(L*r.f(0.85,1.15), L*r.f(0.85,1.05), cup: r.f(0.22,0.55), curl: r.f(0.02,0.24), &r).turned(flip, V3(0,1,0)).turned(r.f(-9,9), V3(1,0,0)).turned(r.f(0,360)) }
func roseBloom(_ R: Float, _ r: inout Rand) -> Mesh { var m = Mesh()
    for i in 0..<34 { let t = Float(i)/33, ang = Float(i)*137.5 + r.f(-12,12), lean = 4 + 74*pow(t,1.25) + r.f(-5,5), L = R*(0.62+0.42*t)*r.f(0.93,1.07)
        let p = petal(L, L*(0.80+0.30*t), cup: 0.95-0.55*t, curl: -(0.02+0.30*t), &r, notch: 0.05).map { V3($0.x, $0.z*1.0 + 0.02*R, $0.y) }     // stands up, hollow towards the middle
        m.add(p.map { V3($0.x, -$0.y - 0.06*R*(0.3+t), $0.z) }.turned(lean, V3(1,0,0)).turned(ang).moved(0,0,-0.12*R*t)) }
    return m }
func leaf(_ L: Float, _ r: inout Rand) -> Mesh { let c = r.f(-0.15,0.2); return sheet(16, 30) { u, v in let x = u*2-1, w = L*0.24*pow(sin(.pi*pow(v,0.8)),0.8)*(1+0.05*sin(v*70)); return (V3(x*w, v*L, abs(x)*w*0.45 + c*L*v*v + 0.02*L*sin(v*9+x*3)), SIMD2(x,v)) } }
func clove(_ r: inout Rand) -> Mesh { var m = lathe([(0,0),(0.07,0.02),(0.09,0.3),(0.12,0.8),(0.17,1.12),(0.19,1.25),(0.10,1.32),(0,1.33)], seg: 18, smooth: 3, wobble: 0.08)
    for k in 0..<4 { m.add(sheet(6,8) { u, v in let x = u*2-1, w = 0.13*(1-v)+0.012; return (V3(x*w, 0.10+0.26*v, 0.05*(1-x*x)*(1-v)+0.10*v), SIMD2(x,v)) }.turned(Float(k)*90+r.f(-8,8)).moved(0,0,1.22)) }
    m.add(ball(0.17, 14).map { V3($0.x,$0.y,$0.z*0.9) }.moved(0,0,1.42)); let b = r.f(-0.05,0.05); return m.map { V3($0.x+b*$0.z*$0.z, $0.y, $0.z) }.turned(90+r.f(-5,3), V3(1,0,0)).turned(r.f(0,360)) }
/// Cinnamon quill: bark rolled in from both sides.
func quill(_ L: Float, _ R: Float, _ r: inout Rand) -> Mesh { var line: [V3] = []; let n = 70, th = R*0.13, ph = r.f(0,6)
    func roll(_ s: Float, _ off: Float) -> V3 { let a = s*3.6 * .pi, k = 1 - 0.20*a/(.pi*1.0)*0.55; return V3((R*max(k,0.18)-off)*cos(a) , (R*max(k,0.18)-off)*sin(a), 0) }
    for i in 0...n { line.append(roll(Float(i)/Float(n), 0)) }; for i in 0...n { line.append(roll(1-Float(i)/Float(n), th)) }; line.append(line[0]); let c = line.count-1
    var m = sheet(c, 60) { u, v in let i = min(Int((u*Float(c)).rounded()), c); var q = line[i]; let g = 1+0.05*sin(v*7+ph)+0.03*sin(v*19+u*8); q *= g; let e = 0.10*L*(v < 0.02 || v > 0.98 ? 0.12*sin(u*40+ph) : 0); return (V3(q.x, (v-0.5)*L + e, q.y + 0.03*L*sin(v*3+ph)*0.4), SIMD2(u*2, v*L/6)) }
    for end in [Float(0), 1] { m.add(sheet(n, 1) { u, v in let a = roll(u, th*v)*(1+0.05*sin(end*7+ph)); return (V3(a.x, (end-0.5)*L*0.997, a.y + 0.03*L*sin(end*3+ph)*0.4), SIMD2(u*0.2, 0.3)) }) }
    return m }
/// Cut orange. half = a dome of fruit under the cut face, otherwise a slice.
func orangeFace(_ R: Float) -> Mesh { sheet(140, 60) { u, v in let a = u*2 * .pi, r = v*R; return (V3(r*cos(a), r*sin(a), v > 0.97 ? -0.05*R*(v-0.97)/0.03 : 0), SIMD2(cos(a)*v, sin(a)*v)) } }
func orangeRind(_ R: Float, depth: Float, half: Bool) -> Mesh { half ? sheet(90, 40) { u, v in let a = u*2 * .pi, b = v * .pi*0.5; return (V3(R*cos(b)*cos(a), R*cos(b)*sin(a), -0.05*R - R*0.93*sin(b)), SIMD2(u,v)) }
    : sheet(120, 14) { u, v in let a = u*2 * .pi, b = v * .pi; return (V3((R+0.06*sin(b))*cos(a), (R+0.06*sin(b))*sin(a), -0.05*R - depth*v), SIMD2(u,v)) } }
func boxFaces(_ w: Float, _ h: Float, _ d: Float) -> (front: Mesh, sides: Mesh) {   // stands on z = 0, front looks at -y
    let front = sheet(8,8) { u, v in (V3((u-0.5)*w, -d/2 - 0.025*sin(u * .pi)*sin(v * .pi), (1-v)*h), SIMD2(u,v)) }; var s = Mesh(); let e: Float = 0.03
    func quad(_ a: V3, _ b: V3, _ c: V3, _ f: V3) { s.add(sheet(6,6) { u, v in (a*(1-u)*(1-v)+b*u*(1-v)+c*u*v+f*(1-u)*v, SIMD2(u,v)) }) }
    let x = w/2, y = d/2; quad(V3(x+e,-y+e,0),V3(x+e,y,0),V3(x+e,y,h),V3(x+e,-y+e,h)); quad(V3(-x-e,-y+e,0),V3(-x-e,y,0),V3(-x-e,y,h),V3(-x-e,-y+e,h)); quad(V3(-x,-y+e,h+e),V3(x,-y+e,h+e),V3(x,y,h+e),V3(-x,y,h+e)); quad(V3(-x,y,0),V3(x,y,0),V3(x,y,h),V3(-x,y,h))
    for sx in [Float(-1),1] { s.add(sheet(6,6) { u, v in let a = u * .pi/2; return (V3(sx*(x+e*sin(a)), -y+e-e*cos(a), v*h), SIMD2(u,v)) }) }
    s.add(sheet(6,6) { u, v in let a = u * .pi/2; return (V3((v*2-1)*x, -y+e-e*cos(a), h+e*sin(a)), SIMD2(v,u)) }); return (front, s) }
