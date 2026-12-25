import AppKit
import CoreText

/// Transparent garland lettering. Only the glyph outline and bulbs are rendered.
final class GreetingView:NSView {
    override var isOpaque:Bool {false}
    private struct Lettering {
        let path:CGPath
        let bulbs:[CGPoint]
        let bounds:CGRect
    }
    private static let palette:[NSColor]=[
        NSColor(calibratedRed:1,green:0.27,blue:0.25,alpha:1),
        NSColor(calibratedRed:1,green:0.78,blue:0.26,alpha:1),
        NSColor(calibratedRed:0.25,green:0.87,blue:0.49,alpha:1),
        NSColor(calibratedRed:0.45,green:0.82,blue:1,alpha:1),
        NSColor(calibratedRed:1,green:0.96,blue:0.78,alpha:1)
    ]
    private static let art:Lettering = makeLettering()
    private static func makeLettering()->Lettering {
        let font=CTFontCreateWithName(NSFont.systemFont(ofSize:74,weight:.semibold).fontName as CFString,74,nil)
        let text=Array("Merry Christmas!".utf16)
        var glyphs=[CGGlyph](repeating:0,count:text.count)
        var advances=[CGSize](repeating:.zero,count:text.count)
        _=CTFontGetGlyphsForCharacters(font,text,&glyphs,text.count)
        _=CTFontGetAdvancesForGlyphs(font,.horizontal,glyphs,&advances,glyphs.count)
        let path=CGMutablePath()
        var x:CGFloat=0
        for (i,glyph) in glyphs.enumerated() {
            if let outline=CTFontCreatePathForGlyph(font,glyph,nil) {
                path.addPath(outline,transform:CGAffineTransform(translationX:x,y:0))
            }
            x += advances[i].width
        }
        let bounds=path.boundingBoxOfPath.insetBy(dx:-10,dy:-10)
        return Lettering(path:path,bulbs:sample(path),bounds:bounds)
    }
    /// Flatten each contour and then walk it with constant bulb spacing.
    private static func sample(_ path:CGPath)->[CGPoint] {
        var output:[CGPoint]=[], contour:[CGPoint]=[]
        var start=CGPoint.zero,last=CGPoint.zero
        func flush() {
            defer {contour.removeAll(keepingCapacity:true)}
            var run:CGFloat=0,next:CGFloat=0
            for (a,b) in zip(contour,contour.dropFirst()) {
                let length=hypot(b.x-a.x,b.y-a.y)
                guard length>0.001 else {continue}
                while next<run+length {
                    let t=(next-run)/length
                    output.append(CGPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t))
                    next += 6.6
                }
                run += length
            }
        }
        func steps(_ points:[CGPoint])->Int {
            let length=zip(points,points.dropFirst()).reduce(CGFloat.zero) {$0+hypot($1.1.x-$1.0.x,$1.1.y-$1.0.y)}
            return max(3,min(48,Int(ceil(length/2))))
        }
        path.applyWithBlock { ptr in
            let element=ptr.pointee, p=element.points
            switch element.type {
            case .moveToPoint:
                flush();start=p[0];last=start;contour=[start]
            case .addLineToPoint:
                last=p[0];contour.append(last)
            case .addQuadCurveToPoint:
                let a=last,b=p[0],c=p[1],n=steps([a,b,c])
                for i in 1...n {
                    let t=CGFloat(i)/CGFloat(n),u=1-t
                    contour.append(CGPoint(x:u*u*a.x+2*u*t*b.x+t*t*c.x,y:u*u*a.y+2*u*t*b.y+t*t*c.y))
                }
                last=c
            case .addCurveToPoint:
                let a=last,b=p[0],c=p[1],d=p[2],n=steps([a,b,c,d])
                for i in 1...n {
                    let t=CGFloat(i)/CGFloat(n),u=1-t
                    let aa=u*u*u,bb=3*u*u*t,cc=3*u*t*t,dd=t*t*t
                    contour.append(CGPoint(x:aa*a.x+bb*b.x+cc*c.x+dd*d.x,y:aa*a.y+bb*b.y+cc*c.y+dd*d.y))
                }
                last=d
            case .closeSubpath:
                contour.append(start);flush();last=start
            @unknown default:break
            }
        }
        flush()
        return output
    }
    override func draw(_ dirtyRect:NSRect) {
        guard let context=NSGraphicsContext.current?.cgContext,bounds.width>24,bounds.height>24 else {return}
        let art=Self.art,b=art.bounds
        guard b.width>0,b.height>0,!b.isNull else {return}
        guard let fit=GreetingLayout.fit(b.size,in:bounds) else {return}
        let scale=fit.width/b.width,target=fit.origin
        context.saveGState()
        defer {context.restoreGState()}
        context.translateBy(x:target.x,y:target.y)
        context.scaleBy(x:scale,y:scale)
        context.translateBy(x:-b.minX,y:-b.minY)
        context.setLineJoin(.round)
        context.setLineWidth(5.5)
        context.setStrokeColor(NSColor(calibratedRed:0.025,green:0.055,blue:0.05,alpha:0.52).cgColor)
        context.addPath(art.path);context.strokePath()
        context.setLineWidth(1.6)
        context.setStrokeColor(NSColor(calibratedRed:0.10,green:0.30,blue:0.20,alpha:0.94).cgColor)
        context.setFillColor(NSColor(calibratedRed:0.08,green:0.20,blue:0.13,alpha:0.14).cgColor)
        context.addPath(art.path);context.drawPath(using:.fillStroke)
        func bulb(_ p:CGPoint,_ radius:CGFloat,_ color:NSColor,_ alpha:CGFloat) {
            context.setFillColor(color.withAlphaComponent(alpha).cgColor)
            context.fillEllipse(in:CGRect(x:p.x-radius,y:p.y-radius,width:radius*2,height:radius*2))
        }
        for (i,p) in art.bulbs.enumerated() {
            let color=Self.palette[i % Self.palette.count]
            bulb(p,5.6,color,0.12);bulb(p,3.8,color,0.34);bulb(p,2.1,color,1)
            bulb(CGPoint(x:p.x-0.45,y:p.y+0.55),0.74,.white,1)
        }
    }
}