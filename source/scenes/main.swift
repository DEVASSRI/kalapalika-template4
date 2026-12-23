// Photographs the soaps in a traditional setting: a beaten brass thali on kumkum silk, with the soap's own ingredients.
// The soaps are the real phone photos, cut out by ../soap_photos.swift. Everything around them is built in 3D
// (props.swift) and lit by trace.metal, so shadows, reflections and bounced red light fall where they should.
//   scenes <scene|all> <cutout folder> <output folder> [size] [samples]
import AppKit
import Metal
struct Cam { var eye = SIMD4<Float>(), right = SIMD4<Float>(), up = SIMD4<Float>(), fwd = SIMD4<Float>(), sun = SIMD4<Float>(), sunColor = SIMD4<Float>(), gobo = SIMD4<Float>(), misc = SIMD4<Float>(), win = SIMD4<Float>(); var w: UInt32 = 0, h: UInt32 = 0, frame: UInt32 = 0, pad: UInt32 = 0 }
struct Placed { var cut: String; var at: V3; var width: Float; var turn: Float; var lift: Float = 0; var bright: Float = 1; var foot: SIMD2<Float> = SIMD2(0.5, 1) }   // photo stands with its foot point at `at`, `width` cm across
let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path, brand = here + "/../../assets/brand"
let A = CommandLine.arguments, want = A[1], cuts = A[2], outDir = A[3], SIZE = A.count > 4 ? Int(A[4])! : 1280, SPP = A.count > 5 ? Int(A[5])! : 500
func load(_ p: String) -> CGImage { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: p)))!.cgImage! }

// ---------------------------------------------------------------- materials (linear colour)
let brass = Material(r: 0.80, g: 0.50, b: 0.17, rough: 0.27, metal: 1, bump: 0.055, scale: 1.7, pattern: 1)
let brassSmooth = Material(r: 0.82, g: 0.52, b: 0.19, rough: 0.22, metal: 1, bump: 0.012, scale: 2.5, pattern: 1)
let silk = Material(r: 0.23, g: 0.010, b: 0.018, rough: 0.46, bump: 0.010, scale: 1, pattern: 2, layer: 0)
let rosePetal = Material(r: 0.50, g: 0.022, b: 0.075, rough: 0.50, trans: 0.32, bump: 0.02, scale: 1.4, pattern: 3)
let deepPetal = Material(r: 0.34, g: 0.010, b: 0.035, rough: 0.50, trans: 0.28, bump: 0.02, scale: 1.4, pattern: 3)
let barkM = Material(r: 0.33, g: 0.125, b: 0.048, rough: 0.72, bump: 0.05, scale: 1, pattern: 4)
let rindM = Material(r: 0.86, g: 0.27, b: 0.02, rough: 0.33, bump: 0.05, scale: 2.4, pattern: 5)
let fleshM = Material(r: 0.95, g: 0.45, b: 0.05, rough: 0.2, trans: 0.22, bump: 0.07, scale: 1, pattern: 6)
let kumkum = Material(r: 0.52, g: 0.012, b: 0.018, rough: 0.95, bump: 0.10, scale: 3, pattern: 8)
let haldi = Material(r: 0.78, g: 0.36, b: 0.02, rough: 0.95, bump: 0.10, scale: 3, pattern: 8)
let plaster = Material(r: 0.30, g: 0.035, b: 0.030, rough: 0.9, bump: 0.12, scale: 0.35, pattern: 9)
let cloveM = Material(r: 0.115, g: 0.045, b: 0.020, rough: 0.62, bump: 0.06, scale: 5, pattern: 10)
let leafM = Material(r: 0.045, g: 0.12, b: 0.025, rough: 0.36, trans: 0.25, bump: 0.02, scale: 1, pattern: 11)

struct Set { var parts: [(Mesh, Material)] = []; var cam = Cam(); var soaps: [Placed] = []; var fov: Float = 26; var r = Rand(s: 7); var exposure: Float = 1
    mutating func put(_ m: Mesh, _ a: Material) { parts.append((m,a)) }
    mutating func look(from e: V3, at t: V3, lens: Float) { let f = normalize(t-e), r = normalize(cross(f, abs(f.z) > 0.98 ? V3(0,1,0) : V3(0,0,1))), u = cross(r,f)
        cam.eye = SIMD4(e,0); cam.fwd = SIMD4(f,0); cam.right = SIMD4(r,0); cam.up = SIMD4(u,0); cam.misc = SIMD4(tan(fov/2 * .pi/180), lens, length(t-e), 1) }
    mutating func sun(_ d: V3, _ power: Float, clear: SIMD3<Float>, cell: Float) { let q = normalize(d); cam.sun = SIMD4(q, 0.022); cam.sunColor = SIMD4(1.0*power, 0.80*power, 0.55*power, 0); cam.gobo = SIMD4(clear.x, clear.y, clear.z, cell); cam.win = SIMD4(normalize(V3(q.x,q.y,q.z*0.8)), 5.5) }
    mutating func thali(_ R: Float, x: Float = 0, y: Float = 0) {
        put(lathe([(0,0.16),(R*0.35,0.16),(R*0.70,0.16),(R*0.86,0.17),(R*0.885,0.24),(R*0.90,0.17),(R*0.925,0.24),(R*0.94,0.30),(R*0.97,0.85),(R*0.985,1.28),(R,1.42),(R*1.012,1.36),(R*1.0,1.1),(R*0.965,0.2),(R*0.93,0.0),(0,0.0)], seg: 420, smooth: 7).moved(x,y,0), brass)
        let n = Int(R*8.2); for i in 0..<n { let a = Float(i)/Float(n)*2 * .pi; put(ball(0.36, 14).map { V3($0.x,$0.y,$0.z*0.7) }.moved(x+R*1.005*cos(a), y+R*1.005*sin(a), 1.42), brassSmooth) } }
    mutating func bowl(_ R: Float, _ x: Float, _ y: Float, _ z: Float) { let H = R*0.86
        put(lathe([(0,H*0.10),(R*0.45,H*0.13),(R*0.80,H*0.45),(R*0.93,H*0.95),(R*0.98,H),(R*1.03,H*0.98),(R*1.01,H*0.90),(R*0.97,H*0.80),(R*1.0,H*0.75),(R*0.965,H*0.69),(R*0.86,H*0.42),(R*0.55,H*0.10),(R*0.46,H*0.05),(R*0.52,0),(0,0)], seg: 200, smooth: 7).moved(x,y,z), brassSmooth) }
    mutating func heap(_ R: Float, _ x: Float, _ y: Float, _ z: Float, _ h: Float, _ m: Material) { let a = r.f(0,6); put(sheet(90,50) { u, v in let t = u*2 * .pi, q = v; let b = 0.10*sin(t*3+a)*q + 0.06*sin(t*5+2*a)*q; return (V3(R*q*cos(t), R*q*sin(t), h*(1-pow(q,1.7))*(1+b)), SIMD2(u,v)) }.moved(x,y,z), m) }
    mutating func scatter(_ n: Int, _ m: Material, in box: (Float,Float,Float,Float), z: (Float,Float) -> Float, clear: [(Float,Float,Float)], _ make: (inout Rand) -> Mesh) { var k = 0, tries = 0; while k < n && tries < 4000 { tries += 1; let x = r.f(box.0,box.1), y = r.f(box.2,box.3); if clear.contains(where: { hypot(x-$0.0,y-$0.1) < $0.2 }) { continue }; let g = make(&r); put(g.resting(x,y,z(x,y)), m); k += 1 } }
    mutating func cloth(border: Float? = nil, flat R: Float, cx: Float = 0, cy: Float = 0, far: Float = 60) { var m = silk; m.layer = Int32((border ?? 900)*100)
        put(sheet(520, 420) { u, v in let x = (u-0.5)*150, y = -45 + v*(far+45); let d = hypot(x-cx,y-cy), k = min(max((d-R)/14,0),1), e = k*k*(3-2*k)
            let f = 1.15*sin(x*0.20+y*0.13+1.3*sin(y*0.09)) + 0.75*sin(x*0.11-y*0.27+2+sin(x*0.07)) + 0.32*sin(x*0.47+y*0.31+sin(y*0.2)*1.5)
            return (V3(x, y, e*(f*0.85+0.35)-0.02), SIMD2(x, y)) }, m) }
}
func inThali(_ R: Float) -> (Float,Float) -> Float { { x, y in hypot(x,y) < R*0.88 ? 0.17 : 1.6 } }

// ---------------------------------------------------------------- the scenes
let scenes: [(String, () -> Set)] = [
 // one Orange Cinnamon bar lying on the thali, seen from above
 ("orange-cinnamon-scene", { var s = Set(); s.r = Rand(s: 21); s.fov = 25
    s.cloth(flat: 17, cx: -1, cy: 0); s.thali(15.2, x: -1, y: 0)
    s.sun(V3(-0.60, 0.42, 0.62), 5.2, clear: SIMD3(-0.5,0,6.0), cell: 7.5)
    // two slices overlapping, then a half
    for (x,y,t,z,a) in [(-9.2,5.4,0.0,0.17,20.0),(-6.2,8.4,-17.0,0.60,75.0)] as [(Float,Float,Float,Float,Float)] { for (m,q) in [(orangeFace(3.1),fleshM),(orangeRind(3.1,depth:0.7,half:false),rindM)] { s.put(m.moved(0,0,0.85).turned(a).turned(t, V3(1,0.6,0)).moved(x,y,z), q) } }
    for (m,q) in [(orangeFace(3.5),fleshM),(orangeRind(3.5,depth:1,half:true),rindM)] { s.put(m.turned(40).turned(14, V3(1,-0.6,0)).moved(10.4,9.2,3.7), q) }
    s.put(quill(9.5, 0.62, &s.r).turned(62).moved(7.6,-6.7,0.80), barkM); s.put(quill(9.0, 0.56, &s.r).turned(41).moved(8.9,-4.2,0.74), barkM); s.put(quill(8.6, 0.5, &s.r).turned(80).moved(7.9,-5.6,1.75), barkM)
    for (x,y,a) in [(-10.2,-6.0,150),(-8.9,-7.6,205)] as [(Float,Float,Float)] { s.put(leaf(4.6,&s.r).turned(a).resting(x,y,0.18), leafM) }
    s.scatter(7, Material(r: 0.80, g: 0.30, b: 0.02, rough: 0.5, trans: 0.3, bump: 0.02, scale: 1.4, pattern: 3), in: (-12,11,-11,11), z: inThali(15), clear: [(0,0,5.6),(-7.6,6.8,5.4),(8,-5.5,4.6),(-9.6,-7,2.5),(10,9,4.5)]) { petal(1.9, 0.95, cup: 0.4, curl: 0.15, &$0).turned($0.f(0,360)) }
    s.look(from: V3(0,-15,47), at: V3(0,-0.2,0.5), lens: 0.35)
    s.soaps = [Placed(cut: "orange-cinnamon-photo", at: V3(0,0,1.25), width: 7.6, turn: -52, foot: SIMD2(0.5,0.5))]
    return s }),
 // two bars, thali with the half orange
 ("orange-cinnamon-scene-group", { var s = Set(); s.r = Rand(s: 5); s.fov = 27
    s.cloth(border: 11.5, flat: 15, cx: 1, cy: -2); s.thali(15.6, x: 0, y: -3.2)
    s.sun(V3(-0.60, 0.42, 0.62), 5.2, clear: SIMD3(0,-2,9.2), cell: 7.5)
    for (m,q) in [(orangeFace(3.3),fleshM),(orangeRind(3.3,depth:1,half:true),rindM)] { s.put(m.turned(10).turned(12, V3(1,0.4,0)).moved(1.0,6.6,3.45), q) }
    for (x,y,t,z,a) in [(-6.0,5.6,0.0,0.17,20.0)] as [(Float,Float,Float,Float,Float)] { for (m,q) in [(orangeFace(3.0),fleshM),(orangeRind(3.0,depth:0.7,half:false),rindM)] { s.put(m.moved(0,0,0.85).turned(a).turned(t, V3(1,0.6,0)).moved(x,y,z), q) } }
    s.put(quill(9.5, 0.6, &s.r).turned(84).moved(1.2,-10.2,0.78), barkM); s.put(quill(9.0, 0.54, &s.r).turned(98).moved(-0.4,-11.7,0.72), barkM)
    for (x,y,a) in [(6.8,5.0,-50),(5.8,6.2,-15)] as [(Float,Float,Float)] { s.put(leaf(4.4,&s.r).turned(a).resting(x,y,0.18), leafM) }
    s.look(from: V3(0,-17,47), at: V3(0,-1.6,0.5), lens: 0.35)
    s.soaps = [Placed(cut: "orange-cinnamon-photo", at: V3(-5.0,-2.6,1.25), width: 7.6, turn: -52, foot: SIMD2(0.5,0.5)), Placed(cut: "orange-cinnamon-back", at: V3(5.0,-2.4,1.25), width: 7.6, turn: 18, foot: SIMD2(0.5,0.5))]
    return s }),
 // one Rose Clove bar on the thali, red wall and lota behind
 ("rose-clove-scene", { var s = Set(); s.r = Rand(s: 11); s.fov = 22; roseSet(&s); return s }),
 ("rose-clove-scene-group", { var s = Set(); s.r = Rand(s: 4); s.fov = 25; roseSet(&s, group: true); return s }),
]
func lota(_ R: Float) -> Mesh { lathe([(0,0),(R*0.55,0),(R*0.60,R*0.08),(R*0.42,R*0.20),(R*0.50,R*0.30),(R*0.90,R*0.62),(R*1.0,R*0.98),(R*0.90,R*1.34),(R*0.55,R*1.60),(R*0.40,R*1.74),(R*0.42,R*1.92),(R*0.66,R*2.10),(R*0.70,R*2.14),(R*0.62,R*2.16),(R*0.36,R*1.95),(R*0.32,R*1.7),(0,R*1.6)], seg: 160, smooth: 7) }
func roseSet(_ s: inout Set, group: Bool = false) {
    let R: Float = group ? 15.5 : 12.5; s.cloth(flat: R+1.5, cy: 1, far: 34); s.thali(R, y: 1)
    s.put(sheet(200,120) { u, v in (V3((u-0.5)*150, 33, v*70-2), SIMD2(u*150, v*70)) }, plaster)
    s.sun(V3(0.72, 0.26, 0.60), 5.0, clear: SIMD3(0,1,group ? 9.5 : 6.4), cell: 8)
    s.put(lota(5.4).moved(group ? -15.5 : -10.5, 24, 0.3), brassSmooth)
    let bx: Float = group ? 13.5 : 9.0, by: Float = group ? 13.0 : 9.2
    s.bowl(3.7, bx, by, group ? 0.4 : 0.2); s.heap(3.35, bx, by, group ? 2.7 : 2.5, 1.5, kumkum)
    s.put(roseBloom(3.0, &s.r).turned(-22, V3(1,0.3,0)).resting(group ? -10.6 : -7.6, group ? 8.8 : 6.4, 0.2), rosePetal)
    let keep: [(Float,Float,Float)] = [(0,group ? 1.5 : 0.6, group ? 10.6 : 5.2),(bx,by,4.2),(group ? -10.6 : -7.6, group ? 8.8 : 6.4,3.4)]
    s.scatter(group ? 9 : 10, rosePetal, in: (-R*0.95,R*0.95,-R*0.86,R*0.80), z: { x, y in hypot(x,y-1) < R*0.86 ? 0.17 : 1.6 }, clear: keep) { strewn(&$0, L: 2.5) }
    s.scatter(8, deepPetal, in: (-20,20,-15,18), z: { x, y in 0.9 }, clear: [(0,1,R+2.4)]) { strewn(&$0, L: 2.5) }
    s.scatter(group ? 16 : 20, cloveM, in: (-R*0.7,R*0.75,-R*0.74,R*0.3), z: { _, _ in 0.17 }, clear: keep + [(0,1,0)]) { clove(&$0) }
    let d: Float = group ? 50 : 46, el: Float = 29 * .pi/180; s.look(from: V3(0,-d*cos(el),d*sin(el)+1.5), at: V3(0,0.4,group ? 2.6 : 2.4), lens: 0.55)
    s.soaps = group ? [Placed(cut: "rose-clove-photo-group", at: V3(0,-3.6,0.17), width: 15.5, turn: 0)] : [Placed(cut: "rose-clove-photo", at: V3(0,-2.6,0.17), width: 7.4, turn: 0)]
}

// ---------------------------------------------------------------- stand-in shapes, so the photographed soap casts real shadows and reflections
func project(_ p: V3, _ c: Cam) -> SIMD2<Float> { let q = p - V3(c.eye.x,c.eye.y,c.eye.z); func d(_ a: SIMD4<Float>) -> Float { dot(q, V3(a.x,a.y,a.z)) }; let z = d(c.fwd)*c.misc.x; return SIMD2(d(c.right)/z*0.5+0.5, 0.5-d(c.up)/z*0.5) }
let proxyM = Material(r: 0.62, g: 0.46, b: 0.33, rough: 0.5, pattern: 12)
func standIns(_ s: Set, _ name: String) -> [Mesh] {
    if name.hasPrefix("orange") { return s.soaps.map { q in lathe([(0,0),(3.35,0),(3.6,0.3),(3.62,1.5),(3.3,1.95),(0,2.0)], seg: 90, smooth: 5).moved(q.at.x, q.at.y+0.25, 0.17) } }
    func flower(_ x: Float, _ y: Float, _ k: Float, _ a: Float) -> Mesh { sheet(100, 24) { u, v in let t = u*2 * .pi; let w = v < 0.8 ? v/0.8 : 1, top = v > 0.8 ? 1-(v-0.8)/0.2 : 1; let r = (3.45*(1-w)+2.35*w)*(1+(0.10-0.05*w)*cos(5*t+a))*top; return (V3(x+k*r*cos(t), y+k*r*sin(t), 0.17+k*4.3*w), SIMD2(u,v)) } }
    return name.hasSuffix("group") ? [flower(-4.2,-0.4,1,1.2), flower(4.1,1.2,1,0.4), flower(-0.3,5.2,1.05,0), flower(5.0,8.2,0.95,0)] : [flower(0,0.55,1,1.2)]
}

// ---------------------------------------------------------------- render
let dev = MTLCopyAllDevices().filter(\.supportsRaytracing).sorted { !$0.isLowPower && $1.isLowPower }.first!, queue = dev.makeCommandQueue()!
let pipe = try! dev.makeComputePipelineState(function: dev.makeLibrary(source: String(contentsOfFile: here+"/trace.metal", encoding: .utf8), options: nil).makeFunction(name: "trace")!)
let tex: MTLTexture = { let T = 1024, d = MTLTextureDescriptor(); d.textureType = .type2DArray; d.pixelFormat = .rgba8Unorm_srgb; d.width = T; d.height = T; d.arrayLength = 3; d.mipmapLevelCount = 1; d.usage = .shaderRead; d.storageMode = .managed; let t = dev.makeTexture(descriptor: d)!
    for (i,n) in ["orange-cinnamon-box-front","rose-clove-box-front","deh-border-strip"].enumerated() { var b = [UInt8](repeating: 255, count: T*T*4); let c = CGContext(data: &b, width: T, height: T, bitsPerComponent: 8, bytesPerRow: T*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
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
    for f in 0..<SPP { cam.frame = UInt32(f); let cb = queue.makeCommandBuffer()!, e = cb.makeComputeCommandEncoder()!; e.setComputePipelineState(pipe); e.setBytes(&cam, length: MemoryLayout<Cam>.stride, index: 0); for (i,b) in [pb,nb,ub,ib,mi,mb,acc,aux].enumerated() { e.setBuffer(b, offset: 0, index: i+1) }
        e.setAccelerationStructure(acs, bufferIndex: 9); e.useResource(acs, usage: .read); e.setTexture(tex, index: 0); e.dispatchThreads(MTLSize(width: W, height: W, depth: 1), threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1)); e.endEncoding(); cb.commit(); if f % 4 == 3 || f == SPP-1 { cb.waitUntilCompleted(); if let er = cb.error { print(er); exit(1) } } }
    let q = acc.contents().bindMemory(to: SIMD4<Float>.self, capacity: W*W), x = aux.contents().bindMemory(to: SIMD4<Float>.self, capacity: W*W)
    print(name, I.count/3, "triangles", String(format: "%.0fs", Date().timeIntervalSince(t0)))
    // develop: exposure, soft shoulder, slight warmth
    func dev1(_ v: Float) -> Float { let a = max(v,0)*0.80*s.exposure; let t = (a*(2.51*a+0.03))/(a*(2.43*a+0.59)+0.14); let k = min(max(t,0),1); return k <= 0.0031308 ? 12.92*k : 1.055*pow(k,1/2.4)-0.055 }
    var px = [SIMD3<Float>](repeating: .zero, count: W*W), front = [Float](repeating: 0, count: W*W)
    for i in 0..<W*W { let v = q[i]/q[i].w; px[i] = SIMD3(dev1(v.x),dev1(v.y),dev1(v.z)); front[i] = x[i].y/q[i].w }
    if A.count > 6 { save(px, W, "\(outDir)/\(name)-set.png") }
    for o in s.soaps { place(&px, front, W, o, s) }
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
    let gain = SIMD3<Float>(1.0,0.955,0.875)*o.bright
    for i in 0..<W*W where b[i*4+3] > 0 { let a = Float(b[i*4+3])/255; var v = SIMD3(Float(b[i*4]),Float(b[i*4+1]),Float(b[i*4+2]))/255/a; v = min(v, SIMD3(repeating: 1)); for k in 0..<3 { v[k] = pow(v[k], 1.12) }; v *= gain; let m = a*(1-front[i]); px[i] = px[i]*(1-m) + v*m }
}
for (n, f) in scenes where want == "all" || want == n { render(n, f()) }
