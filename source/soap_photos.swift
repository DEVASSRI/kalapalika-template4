// Cuts the soaps out of the phone photos in images/soaps/, ready for source/scenes (which photographs them on the thali).
// The original photos are only read, never changed.
// Run from the template4 folder:  swiftc -O source/soap_photos.swift -o /tmp/soap_photos && mkdir -p /tmp/cut && /tmp/soap_photos /tmp/cut
//
// For each picture: trace the soap outline, lift off loose crumbs and shavings, even out the
// room light. It also saves a plain preview of each soap in the drawn niche.
import AppKit

let ROOT = FileManager.default.currentDirectoryPath
let DEBUG = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : nil   // folder for cut-out previews
typealias P = (Double, Double)
struct Spot { let x, y, rx, ry, deg: Double; init(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ deg: Double = 0) { self.x = x; self.y = y; self.rx = rx; self.ry = ry; self.deg = deg } }

// ---------------------------------------------------------------- image as floats 0...1
struct Img { var w, h: Int; var c: [[Float]]          // three planes
    init(_ path: String) {
        guard let d = FileManager.default.contents(atPath: path), let cg = NSBitmapImageRep(data: d)?.cgImage else { fatalError("cannot read \(path)") }
        w = cg.width; h = cg.height
        var b = [UInt8](repeating: 0, count: w*h*4)
        let x = CGContext(data: &b, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        x.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        let n = w*h; c = (0..<3).map { k in (0..<n).map { Float(b[$0*4+k]) / 255 } }
    }
}
func blur(_ a: [Float], _ w: Int, _ h: Int, _ sigma: Double) -> [Float] {   // three box passes
    let r = max(1, Int((sigma * 1.0).rounded())); var s = a, t = a
    for _ in 0..<3 {
        for y in 0..<h { var sum: Float = 0
            for x in -r...r { sum += s[y*w + min(max(x,0),w-1)] }
            for x in 0..<w { t[y*w+x] = sum / Float(2*r+1); sum += s[y*w+min(x+r+1,w-1)] - s[y*w+max(x-r,0)] } }
        for x in 0..<w { var sum: Float = 0
            for y in -r...r { sum += t[min(max(y,0),h-1)*w+x] }
            for y in 0..<h { s[y*w+x] = sum / Float(2*r+1); sum += t[min(y+r+1,h-1)*w+x] - t[max(y-r,0)*w+x] } }
    }
    return s
}

// ---------------------------------------------------------------- outline
/// Smooth closed curve through hand placed points, one sample about every 3 pixels.
func spline(_ p: [P]) -> [P] {
    var out: [P] = []; let n = p.count
    for i in 0..<n {
        let a = p[(i+n-1)%n], b = p[i], c = p[(i+1)%n], d = p[(i+2)%n]
        let k = max(2, Int(hypot(c.0-b.0, c.1-b.1) / 3))
        for j in 0..<k { let t = Double(j)/Double(k), t2 = t*t, t3 = t2*t
            func f(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double { 0.5*(2*b + (c-a)*t + (2*a-5*b+4*c-d)*t2 + (3*b-a-3*c+d)*t3) }
            out.append((f(a.0,b.0,c.0,d.0), f(a.1,b.1,c.1,d.1))) }
    }
    return out
}
/// Pull the curve onto the strongest nearby edge, staying smooth, then step inside it.
func snap(_ raw: [P], _ m: Img, reach: Int = 9, inset: Double = 2) -> [P] {
    let s = spline(raw), n = s.count, K = 2*reach+1
    let g = m.c.map { blur($0, m.w, m.h, 1) }
    func at(_ k: Int, _ x: Double, _ y: Double) -> Float { g[k][min(max(Int(y.rounded()),0),m.h-1)*m.w + min(max(Int(x.rounded()),0),m.w-1)] }
    var area = 0.0; for i in 0..<n { let a = s[i], b = s[(i+1)%n]; area += a.0*b.1 - b.0*a.1 }
    let sgn = area > 0 ? 1.0 : -1.0
    let nor: [P] = (0..<n).map { i in let a = s[(i+n-2)%n], b = s[(i+2)%n]; let l = max(hypot(b.0-a.0,b.1-a.1),1e-6); return (sgn*(b.1-a.1)/l, -sgn*(b.0-a.0)/l) }
    var cost = [[Float]](repeating: [Float](repeating: 0, count: K), count: n), from = [[Int]](repeating: [Int](repeating: 0, count: K), count: n)
    func e(_ i: Int, _ k: Int) -> Float { let o = Double(k-reach), q = s[i], v = nor[i]; var d: Float = 0
        for c in 0..<3 { d += abs(at(c, q.0+v.0*(o+2), q.1+v.1*(o+2)) - at(c, q.0+v.0*(o-2), q.1+v.1*(o-2))) }
        return -min(d, 0.6) + 0.012*Float(abs(o)) }
    for i in 0..<n { for k in 0..<K { if i == 0 { cost[0][k] = e(0,k); continue }
        var best = Float.infinity, bi = 0
        for j in max(0,k-1)...min(K-1,k+1) { let v = cost[i-1][j] + 0.12*Float(abs(j-k)); if v < best { best = v; bi = j } }
        cost[i][k] = best + e(i,k); from[i][k] = bi } }
    var k = cost[n-1].indices.min { cost[n-1][$0] < cost[n-1][$1] }!, off = [Double](repeating: 0, count: n)
    for i in stride(from: n-1, through: 0, by: -1) { off[i] = Double(k-reach); k = from[i][k] }
    let sm = (0..<n).map { i in (-4...4).map { off[(i+$0+n)%n] }.reduce(0,+)/9 - inset }
    return (0..<n).map { (s[$0].0 + nor[$0].0*sm[$0], s[$0].1 + nor[$0].1*sm[$0]) }
}
/// Soft edged mask of all shapes together.
func mask(_ shapes: [[P]], _ m: Img) -> [Float] {
    var b = [UInt8](repeating: 0, count: m.w*m.h)
    let x = CGContext(data: &b, width: m.w, height: m.h, bitsPerComponent: 8, bytesPerRow: m.w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
    x.setFillColor(gray: 1, alpha: 1)
    for s in shapes { x.beginPath(); x.addLines(between: s.map { CGPoint(x: $0.0+0.5, y: Double(m.h)-$0.1-0.5) }); x.closePath(); x.fillPath() }
    return blur(b.map { Float($0)/255 }, m.w, m.h, 1)
}

// ---------------------------------------------------------------- healing
/// Replace a crumb with clean soap from close by, blended so the seam and shading match.
func heal(_ m: inout Img, _ s: Spot, _ ok: [Float]) {
    let R = Int(max(s.rx, s.ry)) + 4, x0 = Int(s.x)-R, y0 = Int(s.y)-R, n = 2*R+1
    let ca = cos(s.deg * .pi/180), sa = sin(s.deg * .pi/180)
    var hole = [Bool](repeating: false, count: n*n), rim: [(Int,Int)] = []
    for j in 0..<n { for i in 0..<n { let dx = Double(x0+i)-s.x, dy = Double(y0+j)-s.y
        let u = (dx*ca+dy*sa)/s.rx, v = (dy*ca-dx*sa)/s.ry; hole[j*n+i] = u*u+v*v < 1 } }
    for j in 1..<n-1 { for i in 1..<n-1 where !hole[j*n+i] && (hole[j*n+i-1] || hole[j*n+i+1] || hole[(j-1)*n+i] || hole[(j+1)*n+i]) { rim.append((i,j)) } }
    func id(_ i: Int, _ j: Int) -> Int { min(max(y0+j,0),m.h-1)*m.w + min(max(x0+i,0),m.w-1) }
    var best = Float.infinity, bx = 0, by = 0
    for r in stride(from: Double(R)*1.3, through: Double(R)*3+14, by: 4) { for a in stride(from: 0.0, to: 360, by: 12) {
        let dx = Int(r*cos(a * .pi/180)), dy = Int(r*sin(a * .pi/180)); var bad = false, sc: Float = 0
        for (i,j) in rim { let q = id(i+dx,j+dy); if ok[q] < 0.98 { bad = true; break }
            for c in 0..<3 { let d = m.c[c][q]-m.c[c][id(i,j)]; sc += d*d } }
        if bad { continue }
        sc /= Float(rim.count); var mean: Float = 0, sq: Float = 0, k: Float = 0
        for j in 0..<n { for i in 0..<n where hole[j*n+i] { let v = m.c[1][id(i+dx,j+dy)]; mean += v; sq += v*v; k += 1 } }
        sc += 2*(sq/k - (mean/k)*(mean/k)) + Float(r)*0.00003
        if sc < best { best = sc; bx = dx; by = dy } } }
    if best == .infinity { print("no clean patch for", s.x, s.y); return }
    for c in 0..<3 { var d = [Float](repeating: 0, count: n*n)
        for (i,j) in rim { d[j*n+i] = m.c[c][id(i,j)] - m.c[c][id(i+bx,j+by)] }
        for _ in 0..<400 { for j in 1..<n-1 { for i in 1..<n-1 where hole[j*n+i] { d[j*n+i] = (d[j*n+i-1]+d[j*n+i+1]+d[(j-1)*n+i]+d[(j+1)*n+i])/4 } } }
        let src = m.c[c]
        for j in 0..<n { for i in 0..<n where hole[j*n+i] { m.c[c][id(i,j)] = src[id(i+bx,j+by)] + d[j*n+i] } } }
}

// ---------------------------------------------------------------- light
struct Grade { var even: Float, colour: Float, neutral: [Float], lift: Float, contrast: Float, sat: Float }
func light(_ m: inout Img, _ a: [Float], _ g: Grade, _ sigma: Double) {
    // evens out room light (even) and its orange tint (colour) without touching specks and swirls
    let wt = blur(a, m.w, m.h, sigma), n = a.count
    let lo = m.c.map { p in zip(blur(zip(p, a).map { $0*$1 }, m.w, m.h, sigma), wt).map { $0/max($1,1e-4) } }
    let mean = (0..<3).map { c -> Float in var t: Float = 0, k: Float = 0; for i in 0..<n where a[i] > 0.5 { t += m.c[c][i]; k += 1 }; return t/k }
    func Y(_ r: Float, _ g: Float, _ b: Float) -> Float { 0.2126*r+0.7152*g+0.0722*b }
    let my = Y(mean[0], mean[1], mean[2])
    for i in 0..<n where a[i] > 0 {
        let ly = max(Y(lo[0][i], lo[1][i], lo[2][i]), 0.05), gain = powf(my/ly, g.even)
        for c in 0..<3 { let tint = (mean[c]/my - lo[c][i]/ly) * ly * gain
            m.c[c][i] = max(0, (m.c[c][i]*gain + g.colour*tint) * g.neutral[c]) }
    }
    let soft = m.c.map { blur($0, m.w, m.h, 1.6) }
    for i in a.indices where a[i] > 0 {
        var v = (0..<3).map { m.c[$0][i] + 0.45*(m.c[$0][i]-soft[$0][i]) }
        let y = 0.2126*v[0]+0.7152*v[1]+0.0722*v[2]
        for c in 0..<3 { var q = min(max(y + (v[c]-y)*g.sat, 0), 1)
            q = powf(q, 1/g.lift); q = q + g.contrast*(q-0.5)*q*(1-q)*4*0.5; v[c] = min(max(q,0),1); m.c[c][i] = v[c] }
    }
}

// ---------------------------------------------------------------- picture
func rgb(_ h: Int, _ a: Double = 1) -> CGColor { CGColor(srgbRed: Double(h>>16&255)/255, green: Double(h>>8&255)/255, blue: Double(h&255)/255, alpha: a) }
func cut(_ m: Img, _ a: [Float]) -> (CGImage, CGRect) {
    var x0 = m.w, x1 = 0, y0 = m.h, y1 = 0
    for y in 0..<m.h { for x in 0..<m.w where a[y*m.w+x] > 0.02 { x0 = min(x0,x); x1 = max(x1,x); y0 = min(y0,y); y1 = max(y1,y) } }
    let w = x1-x0+1, h = y1-y0+1; var b = [UInt8](repeating: 0, count: w*h*4)
    for y in 0..<h { for x in 0..<w { let i = (y+y0)*m.w+x+x0, q = a[i]
        for c in 0..<3 { b[(y*w+x)*4+c] = UInt8(min(max(m.c[c][i]*q*255,0),255)) }; b[(y*w+x)*4+3] = UInt8(q*255) } }
    let x = CGContext(data: &b, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    return (x.makeImage()!, CGRect(x: x0, y: y0, width: w, height: h))
}
/// Same room as artwork.py: 640 unit square, niche at 90,40 460 x 540. `w` is the soap's width, `base` its lowest point.
func scene(_ name: String, _ soap: CGImage, wall: Int, niche: Int, cx: Double = 320, base: Double, w: Double, pools: [(Double, Double, Double)]) {
    let S = 2.0, N = Int(640*S)
    let c = CGContext(data: nil, width: N, height: N, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.interpolationQuality = .high
    c.translateBy(x: 0, y: Double(N)); c.scaleBy(x: S, y: -S)
    c.setFillColor(rgb(wall)); c.fill(CGRect(x: 0, y: 0, width: 640, height: 640))
    let x = 90.0, y = 40.0, W = 460.0, H = 540.0, a = W*0.62, m = x+W/2
    let p = CGMutablePath(); func q(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
    p.move(to: q(x,y+H)); p.addLine(to: q(x,y+a))
    p.addCurve(to: q(x+W*0.27,y+a*0.33), control1: q(x,y+a*0.62), control2: q(x+W*0.14,y+a*0.48))
    p.addCurve(to: q(m,y), control1: q(x+W*0.38,y+a*0.2), control2: q(x+W*0.46,y+a*0.12))
    p.addCurve(to: q(x+W*0.73,y+a*0.33), control1: q(x+W*0.54,y+a*0.12), control2: q(x+W*0.62,y+a*0.2))
    p.addCurve(to: q(x+W,y+a), control1: q(x+W*0.86,y+a*0.48), control2: q(x+W,y+a*0.62))
    p.addLine(to: q(x+W,y+H)); p.closeSubpath(); c.addPath(p); c.setFillColor(rgb(niche)); c.fillPath()
    let h = w*Double(soap.height)/Double(soap.width), r = CGRect(x: cx-w/2, y: base-h, width: w, height: h)
    // soft pools of shadow where each soap meets the shelf: centre and height as parts of the picture, half width
    for (fx, fy, rx) in pools { for (k, al) in [(1.0, 0.22), (0.78, 0.34)] {
        c.saveGState(); c.translateBy(x: r.minX+w*fx, y: r.minY+h*fy); c.scaleBy(x: 1, y: 0.17)
        let g = CGGradient(colorsSpace: nil, colors: [rgb(0x3A2320, al), rgb(0x3A2320, al*0.7), rgb(0x3A2320, 0)] as CFArray, locations: [0, 0.55, 1])!
        c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: w*rx*k, options: []); c.restoreGState() } }
    func put() { c.saveGState(); c.translateBy(x: r.minX, y: r.maxY); c.scaleBy(x: 1, y: -1); c.draw(soap, in: CGRect(x: 0, y: 0, width: w, height: h)); c.restoreGState() }
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -9), blur: 14, color: rgb(0x3A2320, 0.55)); put(); c.restoreGState()
    put()
    let out = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .jpeg, properties: [.compressionFactor: 0.84])!
    try! out.write(to: URL(fileURLWithPath: "\(DEBUG ?? "\(ROOT)/assets/products")/\(name).jpg")); print(name, out.count/1024, "KB")
}
func make(_ name: String, _ photo: Img, _ shapes: [[P]], _ crumbs: [Spot], _ g: Grade, sigma: Double, fill: [[P]] = [], wall: Int, niche: Int, cx: Double = 320, base: Double, w: Double, inset: Double = 2, pools: [(Double, Double, Double)]) {
    var m = photo; let a = mask(shapes.map { snap($0, m, inset: inset) } + fill, m)
    for s in crumbs where a[min(max(Int(s.y),0),m.h-1)*m.w+min(max(Int(s.x),0),m.w-1)] > 0.5 { heal(&m, s, a) }
    light(&m, a, g, sigma)
    let (im, _) = cut(m, a)
    if let d = DEBUG { try! NSBitmapImageRep(cgImage: im).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(d)/cut-\(name).png")) }
    scene(name, im, wall: wall, niche: niche, cx: cx, base: base, w: w, pools: pools)
}

// ---------------------------------------------------------------- Orange Cinnamon, SCP-OCA0003
let oca = Img("\(ROOT)/../images/soaps/SCP-OCA0003.jpeg")
let slice: [P] = [(337,412.6),(389,416),(453,428),(505,454),(558,493),(605,538),(632,575),(655,627),(669,685),(674,738),(669,801),(658,864),(634,917),(595,969),(547,1017),(489,1059),(421,1090),(368,1106),(321,1110),(263,1104),(210,1088),(158,1056),(116,1014),(79,964),(50,906),(30.5,843),(22,780),(25,722),(39,664),(60.5,606),(95,548),(137,501),(184,461.6),(231.6,437),(284,420)]
let slice2: [P] = [(893,463),(956,466),(1014,478),(1066,501),(1114,530),(1150.5,564),(1198,611.6),(1235,661.6),(1264,714),(1282,772),(1293,835),(1288,893),(1274,946),(1245,998),(1203,1051),(1156,1088),(1103,1110.5),(1040,1117),(977,1109),(914,1090.5),(856,1061.6),(798,1014),(750.5,961.6),(714,904),(690,846),(678,798),(679.5,746),(686,667),(695,619.5),(724,567),(761,525),(814,485),(850.5,468)]
let back: [P] = [(611,4),(670,10),(720,25),(768,51),(811,83),(846,125),(875,178),(890,232),(893,280),(886,340),(867,392),(845,432),(829,464),(780,511),(730,536),(680,551),(630,560),(540,540),(440,490),(362,415),(344,380),(333,330),(329,280),(332,225),(347,175),(373,137),(408,95),(452,57),(500,28),(552,10)]
let between: [P] = [(620,560),(680,552),(740,535),(705,620),(690,700),(684,790),(676,812),(664,800),(662,690),(645,610)]
let ocaCrumbs = [Spot(134,583,11,11), Spot(177,818,16,10,10), Spot(288,434,10,10), Spot(65,718,8,12), Spot(82,675,7,6), Spot(268,1019,9,11), Spot(350,1043,12,11), Spot(368,1062,8,14,-30), Spot(368,1078,9,7), Spot(384,1045,7,7), Spot(548,632,7,14), Spot(620,720,11,12), Spot(645,722,7,9),
    Spot(479,391,20,25), Spot(484,324,7,6), Spot(676,341,5,11), Spot(800,261,10,6), Spot(590,467,5,13), Spot(792,451,9,6),
    Spot(909,579,9,9), Spot(985,609,8,8), Spot(909,690,11,10), Spot(930,680,8,8), Spot(931,841,9,12), Spot(1000,985,11,13), Spot(897,1015,9,8), Spot(1254,855,7,8), Spot(1200,995,9,10), Spot(1018,1057,16,8), Spot(726,640,8,7)]
let warm = Grade(even: 0.18, colour: 0.15, neutral: [0.97, 0.985, 1.02], lift: 0.98, contrast: 0.35, sat: 1.04)
let clay = 0xB98B5E, clayNiche = 0xD9BC94, sand = 0xE3D5BD, sandNiche = 0xD2BB93

// ---------------------------------------------------------------- Rose Clove, SCP-RC0005
let rc = Img("\(ROOT)/../images/soaps/ SCP-RC0005.jpeg")
let flower: [P] = [(370,502),(446,490.6),(517,495),(588,504),(646,518),(688,542),(714,572),(741,604),(761,648),(779,701),(796,742),(817,813),(841,883.5),(858,942),(868,989),(861,1025),(835,1057),(793.5,1083.5),(740.6,1096.5),(720,1113),(710,1148),(708,1175),(688,1204),(646,1228),(593.5,1234),(535,1230.6),(482,1216),(435,1188),(399,1173),(370,1175),(329,1188),(270,1183.5),(211,1169),(170,1145),(138,1119),(133.5,1072),(140.6,1025),(145,998),(117,992),(96.5,960),(92,919),(105,866),(129,807),(158,736.5),(185,678),(208,619),(220,589),(246.5,563),(288,540.6),(329,519)]
let flower2: [P] = [(1150.5,446),(1208,449),(1277,456),(1345,466),(1398,486),(1445,515),(1482,544),(1506,573),(1516,615),(1532,667),(1548,730.5),(1566,788),(1579.5,841),(1591,894),(1595,925),(1594,962),(1583,983),(1550.5,991),(1506,1007),(1499,1020),(1492.6,1051.6),(1471.6,1091),(1429.5,1117),(1387,1122.6),(1345,1115),(1303,1101.6),(1256,1078),(1219,1068),(1166,1075),(1103,1080.5),(1050.5,1072.6),(998,1046),(953,1022.6),(937,993.7),(937,946),(929.5,920),(898,904),(869,878),(860,836),(869,793.7),(892.6,735.8),(929.5,667),(961,604),(992.6,546),(1013.7,514.7),(1050.5,486),(1098,459.5)]
let leaning: [P] = [(813,70),(860,83),(900,113),(947,160),(973,183),(1020,220),(1053,267),(1077,320),(1077,367),(1060,427),(1039,440),(1043,480),(1010,560),(947,653),(913,660),(853,660),(820,693),(790,710),(753,620),(613,520),(445,510),(442,413),(460,360),(490,327),(483,273),(483,233),(507,180),(547,140),(613,125),(693,125),(720,100),(767,77)]
let behind: [P] = [(990,195),(1040,176),(1120,176),(1200,189),(1260,213),(1290,240),(1310,293),(1323,373),(1343,460),(1300,500),(1150,520),(1050,500),(1030,430),(1000,300)]
// where two soaps touch, so no gap opens between their trimmed outlines
let seam: [P] = [(455,484),(600,497),(662,515),(704,548),(752,592),(782,645),(794,698),(764,694),(730,640),(700,592),(668,554),(636,532),(588,518),(455,504)]
let seam2: [P] = [(1024,412),(1068,416),(1075,475),(1050,498),(1012,528),(1022,470)]
let rcCrumbs = [Spot(286,866,27,11,22), Spot(445,624,13,15), Spot(322,632,8,7), Spot(632,724,15,8,-10), Spot(613,1222,7,9),
    Spot(1292,630,62,15,-57), Spot(1254,678,9,7), Spot(1056,603,10,11), Spot(1441,662,13,15), Spot(1455,632,9,17), Spot(1491,741,8,13),
    Spot(705,412,21,10,-32), Spot(832,145,7,7)]
let cool = Grade(even: 0.50, colour: 0.75, neutral: [0.99, 1.0, 1.03], lift: 1.26, contrast: 0.35, sat: 1.04)

// ---------------------------------------------------------------- the four pictures, made side by side
let jobs: [() -> Void] = [
    { make("orange-cinnamon-photo", oca, [slice], ocaCrumbs, warm, sigma: 110, wall: clay, niche: clayNiche, base: 560, w: 330, pools: [(0.47, 0.985, 0.46)]) },
    { make("orange-cinnamon-back", oca, [slice2], ocaCrumbs, warm, sigma: 110, wall: clay, niche: clayNiche, base: 560, w: 330, pools: []) },
    { make("orange-cinnamon-photo-group", oca, [slice, slice2], ocaCrumbs, warm, sigma: 150, fill: [spline(back), between], wall: clay, niche: clayNiche, base: 560, w: 420, pools: [(0.24, 0.985, 0.27), (0.78, 0.985, 0.27)]) },
    { make("rose-clove-photo", rc, [flower], rcCrumbs, cool, sigma: 90, wall: sand, niche: sandNiche, base: 556, w: 350, inset: 7.5, pools: [(0.30, 0.90, 0.34), (0.58, 0.965, 0.36), (0.84, 0.76, 0.24)]) },
    { make("rose-clove-photo-group", rc, [flower, flower2, leaning, behind], rcCrumbs, cool, sigma: 110, fill: [seam, seam2], wall: sand, niche: sandNiche, base: 556, w: 440, inset: 7.5, pools: [(0.14, 0.92, 0.17), (0.28, 0.97, 0.20), (0.44, 0.82, 0.13), (0.63, 0.85, 0.18), (0.80, 0.90, 0.19), (0.92, 0.79, 0.12)]) },
]
DispatchQueue.concurrentPerform(iterations: jobs.count) { jobs[$0]() }
