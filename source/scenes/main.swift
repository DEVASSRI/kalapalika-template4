// Photographs the soaps in a traditional setting: Orange Cinnamon on kumkum silk with a brass thali, Rose Clove on peacock silk.
// The soaps are the real phone photos, cut out by ../soap_photos.swift. Everything around them is built in 3D
// (props.swift, pantry.swift) and lit by trace.metal, so shadows, reflections and bounced red light fall where they should.
// Honey & Oats, Shea Peppermint and Carrot Turmeric have no soap photo yet, so theirs show the box and the ingredients.
//   scenes <scene|all> <cutout folder> <output folder> [size] [samples]
import AppKit
import Metal
import simd
struct Cam { var eye = SIMD4<Float>(), right = SIMD4<Float>(), up = SIMD4<Float>(), fwd = SIMD4<Float>(), sun = SIMD4<Float>(), sunColor = SIMD4<Float>(), gobo = SIMD4<Float>(), misc = SIMD4<Float>(), win = SIMD4<Float>(); var w: UInt32 = 0, h: UInt32 = 0, frame: UInt32 = 0, pad: UInt32 = 0 }
struct Placed { var cut: String; var at: V3; var width: Float; var turn: Float; var lift: Float = 0; var bright: Float = 1; var foot: SIMD2<Float> = SIMD2(0.5, 1) }   // photo stands with its foot point at `at`, `width` cm across
let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path, brand = here + "/../../assets/brand"
let A = CommandLine.arguments, want = A[1], cuts = A[2], outDir = A[3], SIZE = A.count > 4 ? Int(A[4])! : 1280, SPP = A.count > 5 ? Int(A[5])! : 500
func load(_ p: String) -> CGImage { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: p)))!.cgImage! }

// ---------------------------------------------------------------- materials (linear colour)
let brass = Material(r: 0.60, g: 0.335, b: 0.115, rough: 0.30, metal: 0.80, bump: 0.030, scale: 1.25, pattern: 1)
let brassSmooth = Material(r: 0.66, g: 0.375, b: 0.13, rough: 0.24, metal: 0.88, bump: 0.012, scale: 2.5, pattern: 1)
let silk = Material(r: 0.175, g: 0.0055, b: 0.0110, rough: 0.62, bump: 0.010, scale: 1, pattern: 2, layer: 0)
let rosePetal = Material(r: 0.40, g: 0.012, b: 0.045, rough: 0.58, trans: 0.26, bump: 0.045, scale: 1.4, pattern: 3)
let bloomPetal = Material(r: 0.46, g: 0.016, b: 0.055, rough: 0.6, trans: 0.36, bump: 0.018, scale: 1.4, pattern: 3)
let deepPetal = Material(r: 0.42, g: 0.030, b: 0.085, rough: 0.58, trans: 0.26, bump: 0.045, scale: 1.4, pattern: 3)
let barkM = Material(r: 0.33, g: 0.125, b: 0.048, rough: 0.72, bump: 0.05, scale: 1, pattern: 4)
let rindM = Material(r: 0.74, g: 0.165, b: 0.010, rough: 0.36, bump: 0.05, scale: 2.4, pattern: 5)
let fleshM = Material(r: 0.95, g: 0.45, b: 0.05, rough: 0.2, trans: 0.22, bump: 0.07, scale: 1, pattern: 6)
let kumkum = Material(r: 0.52, g: 0.012, b: 0.018, rough: 0.95, bump: 0.10, scale: 3, pattern: 8)
let haldi = Material(r: 0.78, g: 0.36, b: 0.02, rough: 0.95, bump: 0.10, scale: 3, pattern: 8)
let plaster = Material(r: 0.30, g: 0.035, b: 0.030, rough: 0.9, bump: 0.12, scale: 0.35, pattern: 9)
let cloveM = Material(r: 0.115, g: 0.045, b: 0.020, rough: 0.62, bump: 0.06, scale: 5, pattern: 10)
let creamCard = Material(r: 0.84, g: 0.76, b: 0.62, rough: 0.6, bump: 0.01, scale: 8), redCard = Material(r: 0.16, g: 0.008, b: 0.013, rough: 0.55, bump: 0.01, scale: 8)
let flame = Material(r: 1.0, g: 0.50, b: 0.12, glow: 5), wick = Material(r: 0.03, g: 0.02, b: 0.015, rough: 0.9), clay = Material(r: 0.36, g: 0.115, b: 0.05, rough: 0.8, bump: 0.05, scale: 2, pattern: 9), oil = Material(r: 0.30, g: 0.13, b: 0.02, rough: 0.1)
let leafM = Material(r: 0.045, g: 0.12, b: 0.025, rough: 0.36, trans: 0.25, bump: 0.02, scale: 1, pattern: 11)

struct Set { var parts: [(Mesh, Material)] = []; var cam = Cam(); var soaps: [Placed] = []; var fov: Float = 26; var r = Rand(s: 7); var exposure: Float = 1; var photo = true      // photo: a real soap stands in this picture
    mutating func put(_ m: Mesh, _ a: Material) { parts.append((m,a)) }
    mutating func look(from e: V3, at t: V3, lens: Float) { let f = normalize(t-e), r = normalize(cross(f, abs(f.z) > 0.98 ? V3(0,1,0) : V3(0,0,1))), u = cross(r,f)
        cam.eye = SIMD4(e,0); cam.fwd = SIMD4(f,0); cam.right = SIMD4(r,0); cam.up = SIMD4(u,0); cam.misc = SIMD4(tan(fov/2 * .pi/180), lens, length(t-e), 1) }
    mutating func sun(_ d: V3, _ power: Float, clear: SIMD3<Float>, cell: Float) { let q = normalize(d); cam.sun = SIMD4(q, 0.034); cam.sunColor = SIMD4(1.0*power, 0.80*power, 0.55*power, 0); cam.gobo = SIMD4(clear.x, clear.y, clear.z, cell); cam.win = SIMD4(normalize(V3(q.x,q.y,q.z*0.8)), 5.5) }
    mutating func thali(_ R: Float, x: Float = 0, y: Float = 0) {
        put(lathe([(0,0.16),(R*0.35,0.16),(R*0.70,0.16),(R*0.86,0.17),(R*0.885,0.24),(R*0.90,0.17),(R*0.925,0.24),(R*0.94,0.30),(R*0.97,0.85),(R*0.985,1.28),(R,1.42),(R*1.012,1.36),(R*1.0,1.1),(R*0.965,0.2),(R*0.93,0.0),(0,0.0)], seg: 420, smooth: 7).moved(x,y,0), brass)
        let n = Int(R*8.2); for i in 0..<n { let a = Float(i)/Float(n)*2 * .pi; put(ball(0.36, 14).map { V3($0.x,$0.y,$0.z*0.7) }.moved(x+R*1.005*cos(a), y+R*1.005*sin(a), 1.42), brassSmooth) } }
    mutating func bowl(_ R: Float, _ x: Float, _ y: Float, _ z: Float) { let H = R*0.86
        put(lathe([(0,H*0.10),(R*0.45,H*0.13),(R*0.80,H*0.45),(R*0.93,H*0.95),(R*0.98,H),(R*1.03,H*0.98),(R*1.01,H*0.90),(R*0.97,H*0.80),(R*1.0,H*0.75),(R*0.965,H*0.69),(R*0.86,H*0.42),(R*0.55,H*0.10),(R*0.46,H*0.05),(R*0.52,0),(0,0)], seg: 200, smooth: 7).moved(x,y,z), brassSmooth) }
    mutating func heap(_ R: Float, _ x: Float, _ y: Float, _ z: Float, _ h: Float, _ m: Material) { let a = r.f(0,6); put(sheet(90,50) { u, v in let t = u*2 * .pi, q = v; let b = 0.10*sin(t*3+a)*q + 0.06*sin(t*5+2*a)*q; return (V3(R*q*cos(t), R*q*sin(t), h*(1-pow(q,1.7))*(1+b)), SIMD2(u,v)) }.moved(x,y,z), m) }
    mutating func scatter(_ n: Int, _ m: Material, in box: (Float,Float,Float,Float), z: (Float,Float) -> Float, clear: [(Float,Float,Float)], _ make: (inout Rand) -> Mesh) { var k = 0, tries = 0; while k < n && tries < 4000 { tries += 1; let x = r.f(box.0,box.1), y = r.f(box.2,box.3); if clear.contains(where: { hypot(x-$0.0,y-$0.1) < $0.2 }) { continue }; let g = make(&r); put(g.resting(x,y,z(x,y)), m); k += 1 } }
    mutating func cloth(_ base: Material = silk, drop: Float = 0, border: Float? = nil, angle: Float = 0, flat R: Float, cx: Float = 0, cy: Float = 0, far: Float = 60) { var m = base; m.layer = Int32((border ?? 900)*100); let ca = cos(angle * .pi/180), sa = sin(angle * .pi/180)
        put(sheet(520, 420) { u, v in let x = (u-0.5)*150, y = -45 + v*(far+45); let d = hypot(x-cx,y-cy), k = min(max((d-R)/14,0),1), e = k*k*(3-2*k)
            let f = 1.15*sin(x*0.20+y*0.13+1.3*sin(y*0.09)) + 0.75*sin(x*0.11-y*0.27+2+sin(x*0.07)) + 0.32*sin(x*0.47+y*0.31+sin(y*0.2)*1.5)
            return (V3(x, y, e*(f*0.85+0.35)-0.02-drop), SIMD2(x*ca+y*sa, y*ca-x*sa)) }, m) }
}
func inThali(_ R: Float) -> (Float,Float) -> Float { { x, y in hypot(x,y) < R*0.88 ? 0.17 : 1.6 } }

// ---------------------------------------------------------------- the scenes
let scenes: [(String, () -> Set)] = [
 ("orange-cinnamon-scene",       { orangeSet(.one) }), ("orange-cinnamon-scene-group", { orangeSet(.group) }), ("orange-cinnamon-scene-box", { orangeSet(.box) }),
 ("rose-clove-scene",            { roseSet(.one) }),   ("rose-clove-scene-group",      { roseSet(.group) }),   ("rose-clove-scene-box",      { roseSet(.box) }),
 ("hero-scene", { roseSet(.hero) }),
 ("honey-oats-scene",      { honeySet(.box) }),  ("honey-oats-scene-ingredients",      { honeySet(.one) }),
 ("shea-peppermint-scene", { sheaSet(.box) }),   ("shea-peppermint-scene-ingredients", { sheaSet(.one) }),
 ("carrot-turmeric-scene", { carrotSet(.box) }), ("carrot-turmeric-scene-ingredients", { carrotSet(.one) }),
]
enum Kind { case one, group, box, hero }
extension Set {
    mutating func slice(_ R: Float, _ x: Float, _ y: Float, _ z: Float, tilt: Float = 0, spin: Float) { for (m,q) in [(orangeFace(R),fleshM),(orangeRind(R,depth:0.65,half:false),rindM)] { put(m.moved(0,0,0.05*R+0.65).turned(spin).turned(tilt, V3(1,0.6,0)).moved(x,y,z), q) } }
    mutating func half(_ R: Float, _ x: Float, _ y: Float, _ z: Float, tilt: Float, spin: Float) { for (m,q) in [(orangeFace(R),fleshM),(orangeRind(R,depth:1,half:true),rindM)] { put(m.turned(spin).turned(tilt, V3(1,-0.5,0)).moved(x,y,z+R*0.97), q) } }
    mutating func diya(_ x: Float, _ y: Float, _ z: Float) { put(lathe([(0,0.5),(1.2,0.6),(1.9,1.1),(2.15,1.55),(2.3,1.6),(2.3,1.45),(1.9,0.7),(1.3,0.1),(0,0)], seg: 90, smooth: 5).map { V3($0.x, $0.y - ($0.y < 0 ? 0.35*$0.y*$0.y*0.35 : 0), $0.z) }.moved(x,y,z), clay)
        put(sheet(40,4) { u, v in (V3(1.95*v*cos(u*6.28318), 1.95*v*sin(u*6.28318), 1.22), SIMD2(u,v)) }.moved(x,y,z), oil); put(ball(0.13).map { V3($0.x,$0.y,$0.z*4) }.moved(x,y-1.7,z+1.6), wick)
        put(ball(0.36, 30).map { let t = ($0.z/0.36+1)/2; let w = 1.25*pow(1-t,0.55)*pow(t+0.12,0.35); return V3($0.x*w, $0.y*w, t*1.9) }.moved(x,y-1.7,z+1.85), flame) }
}
func orangeSet(_ k: Kind) -> Set { var s = Set(); s.r = Rand(s: 21); s.fov = k == .one ? 23 : 27
    let sun = V3(-0.62, 0.44, 0.55); s.sun(sun, 5.4, clear: k == .one ? SIMD3(0,0,5.6) : SIMD3(0,-1,9.4), cell: 6.5)
    let onCloth: (Float,Float) -> Float = { _, _ in 0.05 }; var keep: [(Float,Float,Float)] = []
    switch k {
    case .one:
        s.cloth(border: 7.6, angle: 118, flat: 13); s.thali(8.6, x: 9.2, y: 8.4)
        s.half(3.1, 7.6, 7.6, 0.17, tilt: 16, spin: 40); s.slice(2.7, 12.2, 4.6, 0.3, tilt: -14, spin: 10); s.slice(2.8, -7.4, -7.0, 0.05, spin: 65)
        for (L,R,a,x,y,z) in [(8.6,0.60,58.0,7.4,-6.6,0.66),(8.2,0.54,38.0,8.2,-4.6,0.60),(8.0,0.5,76.0,7.9,-5.9,1.62)] as [(Float,Float,Float,Float,Float,Float)] { s.put(quill(L,R,&s.r).turned(a).moved(x,y,z), barkM) }
        for (x,y,a) in [(-6.4,6.6,30),(-8.0,5.0,75)] as [(Float,Float,Float)] { s.put(leaf(4.4,&s.r).turned(a).resting(x,y,0.05), leafM) }
        keep = [(0,0,5.0),(9.2,8.4,9.6),(-7.4,-7,3.6),(7.8,-5.6,4.4),(-7.5,6.8,4)]
        s.soaps = [Placed(cut: "orange-cinnamon-photo", at: V3(0,-0.2,1.0), width: 7.6, turn: -52, bright: 0.93, foot: SIMD2(0.5,0.5))]
    case .group:
        s.cloth(border: 8.4, flat: 16); s.thali(7.6, x: -8.4, y: 8.6); s.half(3.0, -7.4, 7.0, 0.17, tilt: 16, spin: 40)
        s.slice(2.8, 1.2, 6.4, 0.05, spin: 20); s.slice(2.7, 5.0, 7.3, 0.75, tilt: -13, spin: 60)
        s.put(quill(9.2,0.6,&s.r).turned(82).moved(1.6,-8.0,0.66), barkM); s.put(quill(8.8,0.54,&s.r).turned(97).moved(0.2,-9.6,0.6), barkM)
        for (x,y,a) in [(9.4,5.6,-60),(8.6,-7.4,-140)] as [(Float,Float,Float)] { s.put(leaf(4.3,&s.r).turned(a).resting(x,y,0.05), leafM) }
        keep = [(-5,-1.4,4.8),(5,-1.2,4.8),(-8.4,8.6,8.6),(2.8,7,5),(1,-8.8,5.6),(9,5.5,4),(8,-8.5,4)]
        s.soaps = [Placed(cut: "orange-cinnamon-photo", at: V3(-4.7,-1.6,1.0), width: 7.6, turn: -52, bright: 0.93, foot: SIMD2(0.5,0.5)), Placed(cut: "orange-cinnamon-back", at: V3(4.9,-1.0,1.0), width: 7.6, turn: 18, bright: 1.10, foot: SIMD2(0.5,0.5))]
    case .box, .hero:
        s.cloth(border: 8.8, angle: 90, flat: 16); let b = boxFaces(7.9, 11.0, 2.7); var front = Material(r: 1, g: 1, b: 1, rough: 0.55, pattern: 7, layer: 0); front.bump = 0
        for (m,q) in [(b.front,front),(b.sides,creamCard)] { s.put(m.moved(0,0,-5.5).turned(-90, V3(1,0,0)).turned(5).moved(-4.6,1.8,1.4), q) }
        s.half(3.0, 6.0, 7.6, 0.05, tilt: 14, spin: 40); s.slice(2.7, 10.4, 5.4, 0.05, spin: 10)
        s.put(quill(9.0,0.6,&s.r).turned(80).moved(5.0,-9.2,0.66), barkM); s.put(quill(8.6,0.52,&s.r).turned(64).moved(6.4,-8.6,1.6), barkM); s.put(leaf(4.4,&s.r).turned(200).resting(-6.6,-6.4,0.05), leafM); s.put(leaf(4.0,&s.r).turned(160).resting(-8.6,-6.2,0.05), leafM)
        keep = [(-4.6,1.8,7.6),(5.6,-1.6,5),(6,7.6,4.4),(10.4,5.4,3.6),(5.4,-9,5.6),(-7.4,-8,4)]
        s.soaps = [Placed(cut: "orange-cinnamon-photo", at: V3(5.5,-1.9,1.0), width: 7.6, turn: -52, bright: 0.93, foot: SIMD2(0.5,0.5))]
    }
    let bloom = Material(r: 0.80, g: 0.24, b: 0.012, rough: 0.55, trans: 0.3, bump: 0.03, scale: 1.4, pattern: 3)      // marigold petals
    s.scatter(k == .one ? 9 : 11, bloom, in: (-11,11,-11,11), z: onCloth, clear: keep) { petal($0.f(1.5,2.1), 0.95, cup: 0.6, curl: $0.f(0.1,0.4), &$0).turned($0.f(0,360)) }
    s.look(from: V3(0,-15,47), at: V3(0,-0.2,0.5), lens: 0.35); return s }

// The Rose Clove pictures stand where the phone stood, so the real soap sits on the surface exactly as it did in life.
let phone = (el: Float(0.6562), dist: Float(30.82)), leftBar = (x: Float(-3.50), y: Float(-1.91), turn: Float(3.78)), rightBar = (x: Float(5.05), y: Float(-0.29), turn: Float(0.41))
let peacockSilk = Material(r: 0.0035, g: 0.040, b: 0.034, rough: 0.60, bump: 0.010, scale: 1, pattern: 2)
extension Set {
    /// Frame `half` cm either side of (cx, cy), seen from the phone's position.
    mutating func phoneView(_ cx: Float, _ cy: Float, half: Float, dist: Float = phone.dist, el: Float = phone.el, lens: Float = 0.30) { fov = 2*atan(half/dist)*180 / .pi; look(from: V3(0,-dist*cos(el),dist*sin(el)), at: .zero, lens: lens); cam.right.w = cx/half; cam.up.w = cy/half }
    mutating func ground(_ y: Float, _ top: Material = peacockSilk, _ behind: Material = silk) {      // what the soap stands on, with kumkum silk behind
        // cream soap with lilac swirls stands out most on a deep cool green: peacock silk with a zari edge, laid over the kumkum silk
        cloth(behind, drop: 0.45, border: 900, flat: 24, far: 95); var m = top; m.layer = Int32((y-3.9)*100)
        put(sheet(420,300) { u, v in let x = (u-0.5)*76, w = -32+(y+32)*v, e = max(0, w-(y-0.7)), far = min(max((hypot(x*0.9,w)-15)/9,0),1); let f = sin(x*0.42+w*0.16+1.1*sin(w*0.21))*0.55+0.25*sin(x*0.95-w*0.3+1); return (V3(x, w+0.20*sin(x*0.5), far*far*(3-2*far)*(f*0.55+0.35)-0.86*e*e), SIMD2(x,w)) }, m) }
    /// Loose pieces at rest, never overlapping. `heaps` are (x, y, spread, count).
    mutating func sprinkle(_ m: Material, heaps: [(Float,Float,Float,Int)], gap: Float, reach: Float, _ keep: inout [(Float,Float,Float)], _ make: (inout Rand) -> Mesh) { for h in heaps { var n = 0, tries = 0; while n < h.3 && tries < 900 { tries += 1; let a = r.f(0,6.283), d = h.2*sqrt(r.f()), x = h.0+d*cos(a), y = h.1+d*sin(a); if keep.contains(where: { hypot(x-$0.0,y-$0.1) < $0.2+gap }) { continue }
        put(make(&r).settled(&r, reach: reach).resting(x, y, gap > 1 ? 0 : -0.03), m); keep.append((x,y,gap)); n += 1 } } }
}
func roseSet(_ k: Kind) -> Set { if k == .hero { return heroSet() }; var s = Set(); s.r = Rand(s: 17); let g = k == .group, bx = k == .box, back: Float = g ? 15.5 : bx ? 12.5 : 9.5
    s.ground(back); s.sun(V3(0.74, 0.06, 0.62), 5.4, clear: SIMD3(g ? 0.5 : bx ? -6 : -3.5, g ? 1 : bx ? 3 : -1, g ? 11 : bx ? 14 : 7), cell: 6.5)
    var keep: [(Float,Float,Float)] = [(leftBar.x,leftBar.y,4.9)]
    func flower(_ x: Float, _ y: Float, _ R: Float, _ turn: Float, _ z: Float = 0) { s.put(roseBloom(R, &s.r).turned(46, V3(1,0,0)).turned(turn).settled(&s.r, reach: 5).resting(x,y,z-0.04), bloomPetal); keep.append((x,y,R*1.15)) }
    func kumkumBowl(_ x: Float, _ y: Float, _ R: Float) { s.bowl(R, x, y, 0); s.heap(R*0.9, x, y, R*0.66, R*0.40, kumkum); keep.append((x,y,R*1.2)) }
    let petals = { (r: inout Rand) in petal(r.f(2.2,2.9), r.f(2.3,2.9), cup: r.f(0.25,0.5), curl: r.f(0.05,0.18), &r).turned(r.f(0,360)) }, cloves = { (r: inout Rand) in clove(&r).scaled(1.22) }
    if g { keep += [(rightBar.x,rightBar.y,4.8),(0,6,5.5),(4.2,8.2,4)]; flower(-9.6,6.4,2.9,20); kumkumBowl(10.8,7.4,2.9)
        s.sprinkle(deepPetal, heaps: [(-8.6,-5.6,2.6,2),(9.4,-6.4,2.6,2),(1.2,-9.2,1.8,1)], gap: 1.35, reach: 25, &keep, petals)
        s.sprinkle(cloveM, heaps: [(4.6,-7.4,2.4,7),(-4.2,-9.0,2.2,5),(-10.8,0,1.8,3)], gap: 1.0, reach: 60, &keep, cloves); s.phoneView(0.7,1.6,half: 13.6) }
    else if bx { let b = boxFaces(9.2, 13.1, 3.2); var f = Material(r: 1, g: 1, b: 1, rough: 0.5, pattern: 7, layer: 1); f.bump = 0; for (m,q) in [(b.front,f),(b.sides,redCard)] { s.put(m.turned(7).moved(-9.0,6.0,-0.02), q) }
        keep += [(-12,6,3.5),(-9,6,4),(-6,6.4,3.5)]; flower(3.6,4.2,2.7,-20); s.diya(3.6,10.6,0); keep.append((3.6,10.6,2.6))
        s.sprinkle(deepPetal, heaps: [(-10.6,-3.6,2.4,2),(2.8,-5.6,1.8,1)], gap: 1.35, reach: 25, &keep, petals); s.sprinkle(cloveM, heaps: [(-10.2,-7.4,2.0,5),(3.4,-1.8,2.2,5)], gap: 1.0, reach: 60, &keep, cloves); s.phoneView(-4.6,5.0,half: 12.4, dist: 50); s.exposure = 1.08; s.put(sheet(120,80) { u, v in (V3((u-0.5)*200, 60, v*90-2), SIMD2(u*200, v*90)) }, plaster) }
    else { flower(-9.8,4.6,2.6,20); kumkumBowl(3.9,6.6,2.5)
        s.sprinkle(deepPetal, heaps: [(-9.4,-5.2,1.6,1),(2.6,-6.6,1.8,2)], gap: 1.35, reach: 25, &keep, petals); s.sprinkle(cloveM, heaps: [(2.9,-1.6,2.2,6),(-7.0,-8.2,2.0,5)], gap: 1.0, reach: 60, &keep, cloves); s.phoneView(-3.4,0.75,half: 9.3) }
    return s }

/// Home page banner: three of the boxes on the thali with a real Rose Clove bar in front.
func heroSet() -> Set { var s = Set(); s.r = Rand(s: 23); s.put(sheet(120,80) { u, v in (V3((u-0.5)*200, 60, v*90-2), SIMD2(u*200, v*90)) }, plaster); s.ground(14); s.sun(V3(0.62,-0.42,0.66), 5.0, clear: SIMD3(-3.5,2,17), cell: 6.5)
    for (x,y,a,l,card) in [(-13.0,6.6,10.0,3,redCard),(6.0,6.6,-10.0,1,redCard),(-3.5,7.6,0.0,0,creamCard)] as [(Float,Float,Float,Int32,Material)] { let b = boxFaces(9.2, 13.1, 3.2); for (m,q) in [(b.front,Material(r: 1, g: 1, b: 1, rough: 0.5, pattern: 7, layer: l)),(b.sides,card)] { s.put(m.turned(a).moved(x,y,-0.02), q) } }
    s.half(2.8, -12.0, -2.2, -0.05, tilt: 24, spin: 30); s.slice(2.6, -10.2, -7.4, 0.03, spin: 50); s.put(roseBloom(2.9, &s.r).turned(46, V3(1,0,0)).turned(-15).settled(&s.r, reach: 5).resting(5.0,-0.2,-0.04), bloomPetal)
    s.put(quill(7.8,0.6,&s.r).turned(72).moved(5.4,-6.6,0.60), barkM); s.put(quill(7.4,0.54,&s.r).turned(56).moved(6.4,-5.4,1.40), barkM)
    var keep: [(Float,Float,Float)] = [(leftBar.x,leftBar.y,4.9),(-12,-2.2,3.2),(-10.2,-7.4,3.0),(5,-0.2,3.2),(2.9,-7.6,1.6),(5.6,-6.2,1.8),(8.4,-5,1.6),(-3,7,5),(-12,6.6,5),(6,6.6,5)]
    s.sprinkle(deepPetal, heaps: [(-5.6,-9.6,1.8,1),(9.6,-1.2,2.2,2),(0.6,-10.2,1.6,1)], gap: 1.35, reach: 25, &keep) { petal($0.f(2.2,2.9), $0.f(2.3,2.9), cup: $0.f(0.25,0.5), curl: $0.f(0.05,0.18), &$0).turned($0.f(0,360)) }
    s.sprinkle(cloveM, heaps: [(-3.6,-9.2,2.6,6)], gap: 1.0, reach: 60, &keep) { clove(&$0).scaled(1.22) }
    s.phoneView(-3.5, 9.0, half: 18.5, dist: 42); return s }

// ---------------------------------------------------------------- the three soaps that have no photo yet: their box and what goes into them
// .box shows the box with the ingredients round it, .one shows the ingredients from above.
let honeyM = Material(r: 0.62, g: 0.20, b: 0.008, rough: 0.09, bump: 0.004, scale: 0.8, pattern: 20), waxM = Material(r: 0.74, g: 0.38, b: 0.075, rough: 0.42, trans: 0.22, bump: 0.02, scale: 5, pattern: 21)
let oatM = Material(r: 0.68, g: 0.475, b: 0.265, rough: 0.78, trans: 0.10, bump: 0.02, scale: 4, pattern: 19), woodM = Material(r: 0.46, g: 0.25, b: 0.105, rough: 0.5, bump: 0.03, pattern: 18)
let sheaM = Material(r: 0.80, g: 0.66, b: 0.37, rough: 0.42, trans: 0.16, bump: 0.03, scale: 1.6), nutM = Material(r: 0.105, g: 0.036, b: 0.016, rough: 0.20, bump: 0.006, scale: 2, pattern: 17)
let mintM = Material(r: 0.050, g: 0.160, b: 0.028, rough: 0.46, trans: 0.25, bump: 0.012, scale: 1, pattern: 11), mintStem = Material(r: 0.13, g: 0.16, b: 0.045, rough: 0.5, bump: 0.02, scale: 4)
let oliveM = Material(r: 0.175, g: 0.185, b: 0.024, rough: 0.24, trans: 0.05, bump: 0.012, scale: 3.5, pattern: 5), oliveLeafM = Material(r: 0.10, g: 0.155, b: 0.065, rough: 0.45, trans: 0.15, bump: 0.008, scale: 1), oliveOil = Material(r: 0.36, g: 0.235, b: 0.010, rough: 0.09, pattern: 20, layer: 1)
let carrotM = Material(r: 0.80, g: 0.150, b: 0.010, rough: 0.55, trans: 0, bump: 0.05, scale: 1, pattern: 14), carrotCut = Material(r: 0.84, g: 0.165, b: 0.010, rough: 0.42, trans: 0.04, bump: 0.03, scale: 2, pattern: 15), stalkM = Material(r: 0.17, g: 0.27, b: 0.055, rough: 0.5, trans: 0.1, bump: 0.02, scale: 4)
let turmericM = Material(r: 0.46, g: 0.245, b: 0.075, rough: 0.8, bump: 0.05, scale: 2, pattern: 16), turmericCut = Material(r: 0.84, g: 0.27, b: 0.008, rough: 0.5, bump: 0.03, scale: 2, pattern: 15)
let bergamotM = Material(r: 0.44, g: 0.385, b: 0.020, rough: 0.34, bump: 0.05, scale: 2.4, pattern: 5), bergamotFlesh = Material(r: 0.7, g: 0.66, b: 0.2, rough: 0.2, trans: 0.22, bump: 0.07, scale: 1, pattern: 6, layer: 1)
let ivorySilk = Material(r: 0.66, g: 0.54, b: 0.37, rough: 0.62, bump: 0.010, scale: 1, pattern: 2)
extension Set {
    /// Parts of one thing, brought to rest together.
    mutating func rest(_ parts: [(Mesh, Material)], _ x: Float, _ y: Float, reach: Float = 12, z: Float = -0.03) { var all = Mesh(); for q in parts { all.add(q.0) }; let done = all.settled(&r, reach: reach).resting(x, y, z); var k = 0
        for (m, a) in parts { var c = m; c.p = Array(done.p[k..<k+m.p.count]); k += m.p.count; put(c, a) } }
    mutating func liquid(_ R: Float, _ x: Float, _ y: Float, _ m: Material) { bowl(R, x, y, 0); put(sheet(120, 30) { u, v in let a = u*2 * .pi, q = v*R*0.895; return (V3(q*cos(a), q*sin(a), 0.07*pow(v,14)), SIMD2(u,v)) }.moved(x, y, R*0.86*0.70), m) }
    /// Rolled oats dropped where `spot` says, on top of `floor`.
    mutating func oats(_ n: Int, _ x: Float, _ y: Float, half: Float, floor: (Float,Float) -> Float, _ spot: (inout Rand) -> (Float, Float)) { var p = Pile(x: x, y: y, half: half, floor: floor), all = Mesh(); for _ in 0..<n { let s = spot(&r); all.add(p.drop(oat(&r).turned(r.f(-15,15), V3(1,0,0)).turned(r.f() < 0.3 ? 180 : 0, V3(0,1,0)).turned(r.f(0,360)), s.0, s.1, reach: 0.4)) }; put(all, oatM) }
    mutating func standingBox(_ layer: Int32, _ card: Material, _ x: Float, _ y: Float, turn: Float) { let b = boxFaces(9.2, 13.1, 3.2); for (m,q) in [(b.front, Material(r: 1, g: 1, b: 1, rough: 0.5, pattern: 7, layer: layer)), (b.sides, card)] { put(m.turned(turn).moved(x, y, -0.02), q) } }
    /// Same light and place for all three.
    mutating func stage(_ k: Kind, _ top: Material, _ behind: Material) { photo = false; put(sheet(120,80) { u, v in (V3((u-0.5)*200, 60, v*90-2), SIMD2(u*200, v*90)) }, plaster); ground(k == .box ? 12.5 : 9.6, top, behind); sun(V3(0.62,-0.42,0.66), 5.0, clear: SIMD3(0, k == .box ? 3 : 0, k == .box ? 12.5 : 9.5), cell: 6.5)
        if k == .box { phoneView(0, 4.7, half: 11.9, dist: 50, el: 0.60) } else { phoneView(0, 0.3, half: 9.4, dist: 50, el: 1.05) } }
    mutating func dip(_ x: Float, _ y: Float, _ z: Float, to d: V3) { let q = simd_quatf(from: V3(0,0,1), to: normalize(d)), p = dipper(); put(p.head.map { q.act($0) }.moved(x,y,z), honeyM.over(woodM)); put(p.handle.map { q.act($0) }.moved(x,y,z), woodM) }
    mutating func sprig(_ L: Float, _ x: Float, _ y: Float, _ turn: Float) { let s = mintSprig(L, &r); put(s.leaves.turned(turn).moved(x,y,0), mintM); put(s.stem.turned(turn).moved(x,y,0), mintStem) }
    mutating func bergamot(_ R: Float, _ x: Float, _ y: Float, tilt: Float, spin: Float) { for (m,q) in [(orangeFace(R),bergamotFlesh),(orangeRind(R,depth:1,half:true),bergamotM)] { put(m.turned(spin).turned(tilt, V3(1,-0.5,0)).moved(x,y,R*0.96), q) } }
    /// Whole bergamot with its leaf.
    mutating func fruit(_ R: Float, _ x: Float, _ y: Float) { let a = r.f(0,6); let m = ball(R, 120).map { p in let d = p/R, w = 1+0.018*sin(d.x*5+a)*sin(d.y*4)+0.010*sin(d.z*11+d.x*9+a); return V3(p.x*w, p.y*w, p.z*w*0.96 + 0.16*R*exp(-(d.x*d.x+d.y*d.y)*22)*(d.z > 0 ? 1 : 0)) }
        put(m.turned(-38, V3(1,0.35,0)).resting(x, y, -0.03), bergamotM); put(leaf(4.0, &r).turned(-104).settled(&r, reach: 10).resting(x+0.9, y-3.0, 0.02), leafM) }
    mutating func carrots(_ L: Float, _ R: Float, _ x: Float, _ y: Float, _ turn: Float, z: Float = -0.03) { let c = carrot(L, R, &r); rest([(c.root.turned(turn),carrotM),(c.stalks.turned(turn),stalkM)], x, y, reach: 6, z: z) }
    mutating func coin(_ R: Float, _ x: Float, _ y: Float, z: Float = 0, tilt: Float = 0, spin: Float = 0) { let c = carrotCoin(R, 0.55); for (m,q) in [(c.face,carrotCut),(c.skin,carrotM)] { put(m.turned(tilt, V3(1,0,0)).turned(spin).moved(x,y,z), q) } }
    mutating func root(_ L: Float, _ R: Float, _ x: Float, _ y: Float, _ turn: Float) { let c = turmeric(L, R, &r); rest([(c.skin.turned(turn),turmericM),(c.cut.turned(turn),turmericCut)], x, y, reach: 10) }
}
extension Material { func over(_ w: Material) -> Material { var m = self; m.r = r*0.6+w.r*0.4; m.g = g*0.6+w.g*0.4; m.b = b*0.6+w.b*0.4; m.rough = 0.14; return m } }

func honeySet(_ k: Kind) -> Set { var s = Set(); s.r = Rand(s: 31); let bx = k == .box; s.stage(k, peacockSilk, silk)
    let flat: (Float,Float) -> Float = { _, _ in 0 }
    func comb(_ RX: Float, _ RY: Float, _ x: Float, _ y: Float, _ t: Float) { let c = honeycomb(RX, RY, 1.7, &s.r); s.put(c.wax.turned(t).moved(x,y,0), waxM); s.put(c.honey.turned(t).moved(x,y,0), honeyM); s.put(puddle(RX+0.28, RY+0.28, t).turned(t).moved(x,y-0.1,0), honeyM) }
    func oatBowl(_ R: Float, _ x: Float, _ y: Float) { s.bowl(R, x, y, 0); let top = { (q: Float) -> Float in R*0.62+R*0.34*(1-q*q) }; s.put(sheet(80,30) { u, v in let a = u*2 * .pi, q = v*0.93; return (V3(x+R*q*cos(a), y+R*q*sin(a), top(q)-0.05), SIMD2(cos(a)*v,sin(a)*v)) }, oatM)
        s.oats(Int(R*R*48), x, y, half: R*1.3, floor: { a, b in let q = hypot(a-x,b-y)/R; return q < 0.93 ? top(q) : R*1.05 }) { r in let a = r.f(0,6.283), d = R*0.84*sqrt(r.f()); return (x+d*cos(a), y+d*sin(a)) } }
    func spill(_ n: Int, _ x: Float, _ y: Float, _ w: Float, away: Float) { s.oats(n, x, y, half: w*2.6, floor: flat) { r in let a = r.f(0,6.283), d = w*pow(r.f(), 1.25)*(r.f() < 0.10 ? 2.0 : 1); var u = d*cos(a)*1.25; if u*away < -w*1.15 { u = -u }; return (x+u, y+d*sin(a)) } }
    if bx { s.standingBox(3, redCard, -4.2, 5.6, turn: 6); s.liquid(3.3, 6.2, 3.8, honeyM); s.dip(5.6, 3.2, 1.35, to: V3(0.34,0.52,0.60)); comb(2.9, 2.1, -6.0, -4.0, 14); spill(420, 3.6, -5.2, 2.5, away: 1) }
    else { s.liquid(3.4, 4.6, 4.2, honeyM); s.dip(4.2, 3.5, 1.4, to: V3(0.55,0.40,0.62)); oatBowl(3.4, -4.4, 4.2); comb(3.1, 2.3, 4.8, -4.6, -12); spill(440, -3.8, -4.8, 2.5, away: -1) }
    return s }

func sheaSet(_ k: Kind) -> Set { var s = Set(); s.r = Rand(s: 43); let bx = k == .box; s.stage(k, ivorySilk, peacockSilk)
    func butter(_ R: Float, _ x: Float, _ y: Float) { s.bowl(R, x, y, 0); s.put(butterSwirl(R*0.90, R*0.52).turned(200).moved(x, y, R*0.60), sheaM) }
    func nuts(_ a: [(Float,Float)]) { for (x,y) in a { let n = sheaNut(&s.r); s.put(n.settled(&s.r, reach: 20).resting(x,y,-0.03), nutM) } }
    func olives(_ a: [(Float,Float)], leaves: [(Float,Float,Float)]) { for (x,y) in a { let n = olive(&s.r); s.put(n.settled(&s.r, reach: 20).resting(x,y,-0.03), oliveM) }; for (x,y,t) in leaves { s.put(leaf(4.2, &s.r).map { V3($0.x*0.62, $0.y, $0.z*0.6) }.turned(t).settled(&s.r, reach: 12).resting(x,y,0.02), oliveLeafM) } }
    if bx { s.standingBox(4, redCard, -4.2, 5.6, turn: 6); butter(3.3, 6.0, 3.8); s.sprig(8.6, -0.8, -5.8, 74); nuts([(3.6,-2.6),(6.0,-1.6)]); olives([(4.6,-6.4),(6.8,-5.6),(6.2,-8.1)], leaves: [(9.2,-4.2,-40),(2.6,-8.6,70)]) }
    else { butter(3.6, -4.2, 4.2); s.liquid(2.8, 4.6, 5.2, oliveOil); s.sprig(8.6, 0.6, -6.6, 64); s.sprig(6.0, 6.7, -9.2, 6); nuts([(1.0,-0.6),(3.4,-1.6),(2.7,-4.4)]); olives([(6.0,0.7),(7.9,0.5),(7.0,-1.2)], leaves: [(2.9,1.5,70)]) }
    return s }

func carrotSet(_ k: Kind) -> Set { var s = Set(); s.r = Rand(s: 57); let bx = k == .box; s.stage(k, peacockSilk, silk)
    func powder(_ R: Float, _ x: Float, _ y: Float) { s.bowl(R, x, y, 0); s.heap(R*0.93, x, y, R*0.70, R*0.46, haldi) }
    if bx { s.standingBox(5, creamCard, -3.8, 5.8, turn: 6); powder(2.9, 5.8, 6.4); s.bergamot(2.6, 7.6, 0.8, tilt: 30, spin: 20)
        s.carrots(11.5, 1.35, -4.6, -2.6, 74); s.carrots(10.5, 1.2, -3.8, -6.2, 82); s.coin(1.25, 6.0, -8.8); s.coin(1.15, 8.2, -9.0); s.coin(1.2, 7.1, -8.5, z: 0.52, tilt: 5, spin: 40); s.root(4.6, 0.75, 6.4, -4.0, 78) }
    else { powder(3.1, 5.2, 5.2); s.fruit(2.5, -6.0, 5.2); s.bergamot(2.6, -0.8, 5.0, tilt: 16, spin: 60); s.carrots(10.2, 1.4, -3.0, -1.3, 84); s.carrots(9.9, 1.25, -3.1, -4.8, 82)
        s.root(4.4, 0.75, 6.7, -2.0, 4); s.root(4.2, 0.7, -4.6, -8.3, 82); s.coin(1.3, 4.8, -8.0); s.coin(1.2, 7.2, -7.6); s.coin(1.25, 6.0, -7.5, z: 0.52, tilt: 5, spin: 60) }
    return s }

// ---------------------------------------------------------------- stand-in shapes, so the photographed soap casts real shadows and reflections
func project(_ p: V3, _ c: Cam) -> SIMD2<Float> { let q = p - V3(c.eye.x,c.eye.y,c.eye.z); func d(_ a: SIMD4<Float>) -> Float { dot(q, V3(a.x,a.y,a.z)) }; let z = d(c.fwd)*c.misc.x; return SIMD2((d(c.right)/z-c.right.w)*0.5+0.5, 0.5-(d(c.up)/z-c.up.w)*0.5) }
let proxyM = Material(r: 0.62, g: 0.46, b: 0.33, rough: 0.5, pattern: 12)
func standIns(_ s: Set, _ name: String) -> [Mesh] {
    if name.hasPrefix("orange") { return s.soaps.map { q in lathe([(0,0),(3.3,0),(3.55,0.3),(3.55,1.5),(3.2,1.95),(0,2.0)], seg: 90, smooth: 5).map { q.cut.hasSuffix("back") ? V3($0.x*0.92, $0.y*0.78, $0.z) : $0 }.moved(q.at.x, q.at.y+0.12, 0.03) } }
    if !s.photo { return [] }
    func flower(_ x: Float, _ y: Float, _ k: Float, _ a: Float) -> Mesh { sheet(100, 24) { u, v in let t = u*2 * .pi; let w = v < 0.8 ? v/0.8 : 1, top = v > 0.8 ? 1-(v-0.8)/0.2 : 1; let r = (3.45*(1-w)+2.35*w)*(1+(0.10-0.05*w)*cos(5*t+a))*top; return (V3(x+k*r*cos(t), y+k*r*sin(t), 0.17+k*4.3*w), SIMD2(u,v)) } }
    if s.soaps.isEmpty { let l = flowerBar(leftBar.x, leftBar.y, leftBar.turn); if !name.hasSuffix("group") { return [l] }
        let lean = simd_quatf(from: V3(0,0,1), to: normalize(V3(1.3,-4.0,0.1))); return [l, flowerBar(rightBar.x, rightBar.y, rightBar.turn, 0.96), flowerBar(0,0,0,0.76).map { lean.act($0) + V3(-1.0,8.6,3.1) }, flowerBar(4.3,8.3,0,0.84)] }
    let q = s.soaps[0]; return [flower(q.at.x, q.at.y+3.85, 0.86*q.width/7.4, 1.2)]
}

// ---------------------------------------------------------------- render
let dev = MTLCopyAllDevices().filter(\.supportsRaytracing).sorted { !$0.isLowPower && $1.isLowPower }.first!, queue = dev.makeCommandQueue()!
let pipe = try! dev.makeComputePipelineState(function: dev.makeLibrary(source: String(contentsOfFile: here+"/trace.metal", encoding: .utf8), options: nil).makeFunction(name: "trace")!)
let tex: MTLTexture = { let T = 1024, d = MTLTextureDescriptor(); d.textureType = .type2DArray; d.pixelFormat = .rgba8Unorm_srgb; d.width = T; d.height = T; d.arrayLength = 6; d.mipmapLevelCount = 1; d.usage = .shaderRead; d.storageMode = .managed; let t = dev.makeTexture(descriptor: d)!
    for (i,n) in ["orange-cinnamon-box-front","rose-clove-box-front","deh-border-strip","honey-oats-box-front","shea-peppermint-box-front","carrot-turmeric-box-front"].enumerated() { var b = [UInt8](repeating: 255, count: T*T*4); let c = CGContext(data: &b, width: T, height: T, bitsPerComponent: 8, bytesPerRow: T*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false); NSImage(contentsOfFile: "\(brand)/\(n).svg")!.draw(in: NSRect(x: 0, y: 0, width: T, height: T)); t.replace(region: MTLRegionMake2D(0,0,T,T), mipmapLevel: 0, slice: i, withBytes: b, bytesPerRow: T*4, bytesPerImage: 0) }; return t }()
func buf<T>(_ a: [T]) -> MTLBuffer { a.withUnsafeBytes { dev.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)! } }
func render(_ name: String, _ s: Set) {
    let t0 = Date(); var P: [Float] = [], N: [Float] = [], U: [Float] = [], I: [UInt32] = [], MI: [UInt32] = [], M: [Float] = [], mats: [Data] = []
    for (m, a) in s.parts + standIns(s, name).map({ ($0, proxyM) }) { let base = UInt32(P.count/3); var n = [V3](repeating: .zero, count: m.p.count)
        for t in m.t { let a = m.p[Int(t.x)], b = m.p[Int(t.y)], c = m.p[Int(t.z)], f = cross(b-a,c-a); for k in [t.x,t.y,t.z] { n[Int(k)] += f } }
        // join normals across the seam of turned shapes
        var seam: [SIMD3<Int32>: V3] = [:]; let key = { (p: V3) in SIMD3<Int32>(Int32((p.x*2000).rounded()),Int32((p.y*2000).rounded()),Int32((p.z*2000).rounded())) }; for i in n.indices { seam[key(m.p[i]), default: .zero] += n[i] }
        for i in n.indices { var v = seam[key(m.p[i])]!; if length(v) < 1e-9 { v = n[i] }; v = length(v) < 1e-12 ? V3(0,0,1) : normalize(v); P += [m.p[i].x,m.p[i].y,m.p[i].z]; N += [v.x,v.y,v.z]; U += [m.uv[i].x,m.uv[i].y] }
        for t in m.t { I += [t.x+base,t.y+base,t.z+base]; MI.append(UInt32(mats.count)) }; var q = a; mats.append(Data(bytes: &q, count: 48)); _ = M }
    let W = SIZE, pb = buf(P), nb = buf(N), ub = buf(U), ib = buf(I), mi = buf(MI), mb = buf([UInt8](mats.reduce(Data(), +)))
    let g = MTLAccelerationStructureTriangleGeometryDescriptor(); g.vertexBuffer = pb; g.vertexStride = 12; g.vertexFormat = .float3; g.indexBuffer = ib; g.indexType = .uint32; g.triangleCount = I.count/3; g.opaque = true
    let ad = MTLPrimitiveAccelerationStructureDescriptor(); ad.geometryDescriptors = [g]; let sz = dev.accelerationStructureSizes(descriptor: ad), acs = dev.makeAccelerationStructure(size: sz.accelerationStructureSize)!, scr = dev.makeBuffer(length: sz.buildScratchBufferSize, options: .storageModePrivate)!
    let c0 = queue.makeCommandBuffer()!, be = c0.makeAccelerationStructureCommandEncoder()!; be.build(accelerationStructure: acs, descriptor: ad, scratchBuffer: scr, scratchBufferOffset: 0); be.endEncoding(); c0.commit(); c0.waitUntilCompleted()
    let acc = dev.makeBuffer(length: W*W*16, options: .storageModeShared)!, aux = dev.makeBuffer(length: W*W*16, options: .storageModeShared)!; var cam = s.cam; cam.w = UInt32(W); cam.h = UInt32(W)
    // second pass for the Rose Clove bars: the light that falls on the shape itself, so the photo can be shaded by this scene
    let relit = s.soaps.isEmpty && s.photo, acc2 = dev.makeBuffer(length: relit ? W*W*16 : 16, options: .storageModeShared)!, aux2 = dev.makeBuffer(length: relit ? W*W*16 : 16, options: .storageModeShared)!, extra = relit ? max(SPP/3, 12) : 0
    for f in 0..<SPP+extra { let second = f >= SPP; cam.pad = second ? 1 : 0; cam.frame = UInt32(f); let cb = queue.makeCommandBuffer()!, e = cb.makeComputeCommandEncoder()!; e.setComputePipelineState(pipe); e.setBytes(&cam, length: MemoryLayout<Cam>.stride, index: 0); for (i,b) in [pb,nb,ub,ib,mi,mb,second ? acc2 : acc,second ? aux2 : aux].enumerated() { e.setBuffer(b, offset: 0, index: i+1) }
        e.setAccelerationStructure(acs, bufferIndex: 9); e.useResource(acs, usage: .read); e.setTexture(tex, index: 0); e.dispatchThreads(MTLSize(width: W, height: W, depth: 1), threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1)); e.endEncoding(); cb.commit(); if f % 4 == 3 || f >= SPP+extra-1 { cb.waitUntilCompleted(); if let er = cb.error { print(er); exit(1) } } }
    let q = acc.contents().bindMemory(to: SIMD4<Float>.self, capacity: W*W), x = aux.contents().bindMemory(to: SIMD4<Float>.self, capacity: W*W)
    print(name, I.count/3, "triangles", String(format: "%.0fs", Date().timeIntervalSince(t0)))
    // develop: exposure, soft shoulder, slight warmth
    func dev1(_ v: Float) -> Float { let a = max(v,0)*0.74*s.exposure; let t = (a*(2.51*a+0.03))/(a*(2.43*a+0.59)+0.14); let k = min(max(t,0),1); return k <= 0.0031308 ? 12.92*k : 1.055*pow(k,1/2.4)-0.055 }
    var px = [SIMD3<Float>](repeating: .zero, count: W*W), front = [Float](repeating: 0, count: W*W)
    for i in 0..<W*W { let v = q[i]/q[i].w; px[i] = SIMD3(dev1(v.x),dev1(v.y),dev1(v.z)); front[i] = x[i].y/q[i].w }
    // floor hidden inside a stand-in gets no light: carry the lit floor just below it upwards, darkened as a contact shadow
    var hid = [Bool](repeating: false, count: W*W); for xx in 0..<W { var last = SIMD3<Float>(0.2,0.1,0.05), run = 0; for y in stride(from: W-1, through: 0, by: -1) { let i = y*W+xx, k = x[i].x/q[i].w
        if k < 0.02 { last = px[i]; run = 0 } else { run += 1; let dark = max(0.42, 1 - Float(run)/Float(W)*70); px[i] = last*dark; hid[i] = true } } }
    if relit { let raw = px; for y in 0..<W { for xx in 0..<W where hid[y*W+xx] { var a = SIMD3<Float>.zero, n: Float = 0      // the lit floor nearest the outline
        for (dx,dy) in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,1),(1,-1),(-1,-1)] { var i = xx, j = y, k = 0; while i >= 0, i < W, j >= 0, j < W, hid[j*W+i], k < W/12 { i += dx; j += dy; k += 1 }; for t in 0..<6 { let p = i+dx*t, q = j+dy*t; if p >= 0, p < W, q >= 0, q < W, !hid[q*W+p] { let w = 1/Float(k*k); a += raw[q*W+p]*w; n += w } } }; if n > 0 { px[y*W+xx] = a/n } } } }
    else { let raw = px; for y in 0..<W { for xx in 0..<W where hid[y*W+xx] { var a = SIMD3<Float>.zero, n: Float = 0; for d in -16...16 { let j = xx+d; if j >= 0, j < W, hid[y*W+j] { a += raw[y*W+j]; n += 1 } }; px[y*W+xx] = a/n } } }   // no streaks
    if A.count > 6 { save(px, W, "\(outDir)/\(name)-set.png") }
    for o in s.soaps { place(&px, front, W, o, s) }
    if relit { placePhone(&px, W, s, name.hasSuffix("group"), acc2, aux2) }
    // vignette and fine grain, as a camera would give
    var r = Rand(s: 99); for y in 0..<W { for xx in 0..<W { let d = hypot(Float(xx)/Float(W)-0.5, Float(y)/Float(W)-0.5); px[y*W+xx] = px[y*W+xx]*(1-0.42*max(0,d-0.32)) + (r.f()-r.f())*0.012 } }
    save(px, W, "\(outDir)/\(name).jpg")
}
func save(_ px: [SIMD3<Float>], _ W: Int, _ path: String) { var b = [UInt8](repeating: 255, count: W*W*4); for i in 0..<W*W { for k in 0..<3 { b[i*4+k] = UInt8(min(max(px[i][k]*255+0.5,0),255)) } }
    let c = CGContext(data: &b, width: W, height: W, bitsPerComponent: 8, bytesPerRow: W*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!, rep = NSBitmapImageRep(cgImage: c.makeImage()!)
    let d = path.hasSuffix("png") ? rep.representation(using: .png, properties: [:])! : rep.representation(using: .jpeg, properties: [.compressionFactor: 0.86])!; try! d.write(to: URL(fileURLWithPath: path)) }
/// Lay the real soap photo over its stand-in, in the light of the scene.
func place(_ px: inout [SIMD3<Float>], _ front: [Float], _ W: Int, _ o: Placed, _ s: Set) {
    let im = load("\(cuts)/cut-\(o.cut).png"), c = project(o.at, s.cam)*Float(W), e = project(o.at + V3(s.cam.right.x,s.cam.right.y,s.cam.right.z)*o.width, s.cam)*Float(W), k = CGFloat(length(e-c))/CGFloat(im.width)
    var b = [UInt8](repeating: 0, count: W*W*4); let g = CGContext(data: &b, width: W, height: W, bitsPerComponent: 8, bytesPerRow: W*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; g.interpolationQuality = .high
    g.translateBy(x: CGFloat(c.x), y: CGFloat(Float(W)-c.y)); g.rotate(by: CGFloat(o.turn) * .pi/180); let w = CGFloat(im.width)*k, h = CGFloat(im.height)*k; g.draw(im, in: CGRect(x: -w*CGFloat(o.foot.x), y: -h*CGFloat(1-o.foot.y), width: w, height: h))
    let gain = SIMD3<Float>(1.0,0.965,0.90)*o.bright, sun = SIMD2(dot(V3(s.cam.sun.x,s.cam.sun.y,s.cam.sun.z), V3(s.cam.right.x,s.cam.right.y,s.cam.right.z)), -dot(V3(s.cam.sun.x,s.cam.sun.y,s.cam.sun.z), V3(s.cam.up.x,s.cam.up.y,s.cam.up.z))), mid = SIMD2(Float(c.x), Float(c.y) - Float(h)*(0.5-Float(1-o.foot.y))), half = Float(w)*0.5
    for i in 0..<W*W where b[i*4+3] > 0 { let a = Float(b[i*4+3])/255; var v = SIMD3(Float(b[i*4]),Float(b[i*4+1]),Float(b[i*4+2]))/255/a; v = min(v, SIMD3(repeating: 1)); for k in 0..<3 { v[k] = pow(v[k], 1.08) }; v *= gain*(1 + 0.10*min(max(dot(SIMD2(Float(i%W),Float(i/W))-mid, normalize(sun))/half, -1), 1)); let m = a*(1-front[i]); px[i] = px[i]*(1-m) + v*m }
}
/// Lay the phone photo over its own viewpoint and shade it with the light measured on the shape.
func placePhone(_ px: inout [SIMD3<Float>], _ W: Int, _ s: Set, _ group: Bool, _ acc: MTLBuffer, _ aux: MTLBuffer) {
    let im = load("\(cuts)/cut-rose-clove-photo\(group ? "-group" : "").png"), O = project(.zero, s.cam)*Float(W), half = tan(s.fov/2 * .pi/180)*length(V3(s.cam.eye.x,s.cam.eye.y,s.cam.eye.z)), k = Float(W)/(2*half)/80.96
    let left = O.x-703*k, top = O.y-(group ? 768 : 346)*k; var b = [UInt8](repeating: 0, count: W*W*4); let g = CGContext(data: &b, width: W, height: W, bitsPerComponent: 8, bytesPerRow: W*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; g.interpolationQuality = .high
    g.draw(im, in: CGRect(x: CGFloat(left), y: CGFloat(Float(W)-top-Float(im.height)*k), width: CGFloat(Float(im.width)*k), height: CGFloat(Float(im.height)*k)))
    // light on the shape, spread a little past its outline
    let q = acc.contents().bindMemory(to: SIMD4<Float>.self, capacity: W*W), x = aux.contents().bindMemory(to: SIMD4<Float>.self, capacity: W*W); var L = [SIMD4<Float>](repeating: .zero, count: W*W); for i in 0..<W*W where x[i].x/q[i].w > 0.5 { let v = q[i]/q[i].w; L[i] = SIMD4(min(v.x,4)/0.62,min(v.y,4)/0.46,min(v.z,4)/0.33,1) }
    let R = max(3, W/110); for _ in 0..<2 { for axis in 0..<2 { var o = L; for a in 0..<W { var sum = SIMD4<Float>.zero; func at(_ t: Int) -> Int { axis == 0 ? a*W+t : t*W+a }; for t in -R..<W+R { if t+R < W { sum += L[at(t+R)] }; if t-R-1 >= 0 { sum -= L[at(t-R-1)] }; if t >= 0 && t < W { o[at(t)] = sum/Float(2*R+1) } } }; L = o } }
    // soft dark line where the base meets the cloth
    var sh = [Float](repeating: 0, count: W*W); for i in 0..<W*W { sh[i] = Float(b[i*4+3])/255 }; let C = max(2, W/170); for _ in 0..<2 { for axis in 0..<2 { var o = sh; for a in 0..<W { var sum: Float = 0; func at(_ t: Int) -> Int { axis == 0 ? a*W+t : t*W+a }; for t in -C..<W+C { if t+C < W { sum += sh[at(t+C)] }; if t-C-1 >= 0 { sum -= sh[at(t-C-1)] }; if t >= 0 && t < W { o[at(t)] = sum/Float(2*C+1) } } }; sh = o } }
    let foot = top+Float(im.height)*k; for y in 0..<W { let low = min(max((Float(y)-(foot-0.46*768*k))/(0.16*768*k), 0), 1); if low > 0 { let up = max(0, y-W/260); for xx in 0..<W { px[y*W+xx] *= 1-0.62*low*sh[up*W+xx] } } }
    var mean = SIMD3<Float>.zero, n: Float = 0; for i in 0..<W*W where b[i*4+3] > 200 && L[i].w > 0.2 { mean += SIMD3(L[i].x,L[i].y,L[i].z)/L[i].w; n += 1 }; mean /= max(n,1); let grey = (mean.x+mean.y+mean.z)/3
    for i in 0..<W*W where b[i*4+3] > 0 { let a = Float(b[i*4+3])/255; var v = SIMD3(Float(b[i*4]),Float(b[i*4+1]),Float(b[i*4+2]))/255/a; v = min(v, SIMD3(repeating: 1)); let l = L[i].w > 0.02 ? SIMD3(L[i].x,L[i].y,L[i].z)/L[i].w : mean*0.7
        for c in 0..<3 { let lum = (l.x+l.y+l.z)/3/grey, tint = (l[c]/mean[c])/lum, f = pow(min(max(lum,0.12),2.2), 0.58)*pow(min(max(tint,0.5),2), 0.6); let lin = pow(v[c],2.4)*f*1.10; v[c] = pow(lin/(1+0.14*lin), 1/2.2) }
        px[i] = px[i]*(1-a) + min(v, SIMD3(repeating: 1))*a }
}
for (n, f) in scenes where want == "all" || want == n { render(n, f()) }
