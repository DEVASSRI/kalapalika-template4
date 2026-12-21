import Foundation
import CoreText
// usage: font text size cx baseline
let a=CommandLine.arguments
let d=CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath:a[1]) as CFURL) as! [CTFontDescriptor]
let f=CTFontCreateWithFontDescriptor(d[0],CGFloat(Double(a[3])!),nil)
let s=NSAttributedString(string:a[2],attributes:[NSAttributedString.Key(kCTFontAttributeName as String):f])
let l=CTLineCreateWithAttributedString(s)
let w=CTLineGetTypographicBounds(l,nil,nil,nil)
let cx=Double(a[4])!, by=Double(a[5])!
var o=""
func n(_ v:CGFloat)->String{String(format:"%.2f",v)}
for r in CTLineGetGlyphRuns(l) as! [CTRun]{
 let c=CTRunGetGlyphCount(r);var g=[CGGlyph](repeating:0,count:c);var p=[CGPoint](repeating:.zero,count:c)
 CTRunGetGlyphs(r,CFRange(),&g);CTRunGetPositions(r,CFRange(),&p)
 for i in 0..<c{ guard let path=CTFontCreatePathForGlyph(f,g[i],nil) else{continue}
  let ox=cx-w/2+Double(p[i].x)
  func P(_ q:CGPoint)->String{n(q.x+CGFloat(ox))+" "+n(CGFloat(by)-q.y)}
  path.applyWithBlock{e in let q=e.pointee.points
   switch e.pointee.type{case .moveToPoint:o+="M"+P(q[0]);case .addLineToPoint:o+="L"+P(q[0]);case .addQuadCurveToPoint:o+="Q"+P(q[0])+" "+P(q[1]);case .addCurveToPoint:o+="C"+P(q[0])+" "+P(q[1])+" "+P(q[2]);default:o+="Z"}}}}
print(o)
