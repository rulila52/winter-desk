import AppKit
import SpriteKit

private func ink(_ r: CGFloat,_ g: CGFloat,_ b: CGFloat,_ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed:r,green:g,blue:b,alpha:a)
}
extension OrnamentColor {
    var native: NSColor {
        switch self {
        case .ruby: return ink(0.82,0.12,0.19)
        case .gold: return ink(1,0.74,0.28)
        case .pearl: return ink(0.94,0.95,0.99)
        case .ice: return ink(0.39,0.77,0.96)
        case .green: return ink(0.32,0.78,0.52)
        }
    }
}
enum WinterArt {
    static let treeWidth: CGFloat = 300
    static let treeHeight: CGFloat = 400
    static func shape(_ points: [CGPoint], fill: NSColor, stroke: NSColor = .clear, width: CGFloat = 1) -> SKShapeNode {
        let p = CGMutablePath()
        if let first = points.first { p.move(to:first); points.dropFirst().forEach { p.addLine(to:$0) }; p.closeSubpath() }
        let n = SKShapeNode(path:p); n.fillColor = fill; n.strokeColor = stroke; n.lineWidth = width; return n
    }
    static func circle(_ radius: CGFloat, _ color: NSColor, at p: CGPoint = .zero) -> SKShapeNode {
        let n = SKShapeNode(circleOfRadius:radius); n.fillColor = color; n.strokeColor = .clear; n.position = p; return n
    }
    static func ellipse(_ w: CGFloat,_ h: CGFloat,_ color: NSColor, at p: CGPoint) -> SKShapeNode {
        let n = SKShapeNode(ellipseOf: CGSize(width:w,height:h)); n.fillColor=color;n.strokeColor = .clear;n.position=p; return n
    }
    static func line(_ points: [CGPoint], color: NSColor, width: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        if let first=points.first {path.move(to:first);points.dropFirst().forEach {path.addLine(to:$0)}}
        let n=SKShapeNode(path:path);n.strokeColor=color;n.lineWidth=width;n.lineCap = .round;n.lineJoin = .round;return n
    }
    static func tree() -> SKNode {
        let root = SKNode()
        root.addChild(ellipse(282,25,ink(0.05,0.1,0.12,0.24),at:CGPoint(x:150,y:8)))
        let trunk = SKShapeNode(rectOf:CGSize(width:31,height:65),cornerRadius:5)
        trunk.position=CGPoint(x:150,y:38);trunk.fillColor=ink(0.27,0.16,0.09);trunk.strokeColor = .clear
        root.addChild(trunk)
        for tier in 0..<5 {
            let base = CGFloat(37+tier*57), apex = base + CGFloat(133-tier*5)
            let half = CGFloat(145-tier*24), center = CGFloat(150)
            // Irregular layered branches, alternating deep shades and lighter needle tips.
            var contour=[CGPoint(x:center,y:apex)]
            for j in 1...8 {
                let t=CGFloat(j)/8
                let wobble: CGFloat = j.isMultiple(of:2) ? 0.90 : 1.05
                contour.append(CGPoint(x:center-half*t*wobble,y:apex-(apex-base)*t))
                if j<8 {contour.append(CGPoint(x:center-half*t*0.75,y:apex-(apex-base)*t+4))}
            }
            contour.append(contentsOf:[CGPoint(x:center-half*0.65,y:base+4),CGPoint(x:center-half*0.36,y:base-8),CGPoint(x:center,y:base+2),CGPoint(x:center+half*0.37,y:base-8),CGPoint(x:center+half*0.68,y:base+4),CGPoint(x:center+half,y:base)])
            for j in stride(from:7,through:1,by:-1) {
                let t=CGFloat(j)/8
                contour.append(CGPoint(x:center+half*t*0.78,y:apex-(apex-base)*t+5))
                contour.append(CGPoint(x:center+half*t,y:apex-(apex-base)*t))
            }
            let dark=ink(0.045,0.18+CGFloat(tier)*0.012,0.12+CGFloat(tier)*0.008)
            let shade=shape(contour,fill:dark);root.addChild(shade)
            let left=contour.map { CGPoint(x:center+($0.x-center)*0.82,y:$0.y*0.97+apex*0.03+3) }
            root.addChild(shape(left,fill:ink(0.08,0.30+CGFloat(tier)*0.015,0.21)))
            // Branch fans; no image files or GPU-heavy custom shader.
            for j in 0..<5 {
                let t=CGFloat(j+1)/6
                let y=apex-(apex-base)*t
                let length=half*t*0.85
                for direction in [-1.0,1.0] {
                    let d=CGFloat(direction)
                    let end=CGPoint(x:center+d*length,y:y-17)
                    root.addChild(shape([CGPoint(x:center,y:y+11),CGPoint(x:center+d*length*0.47,y:y+5),end,CGPoint(x:center+d*length*0.7,y:y-8),CGPoint(x:center,y:y-5)],fill:ink(0.14,0.40,0.27,0.60)))
                    root.addChild(line([CGPoint(x:center+d*length*0.52,y:y-4),end],color:ink(0.76,0.84,0.87,0.68),width:3.0))
                }
            }
        }
        return root
    }
    static func bauble(_ color: OrnamentColor) -> SKNode {
        let n=SKNode()
        n.addChild(circle(10,ink(0.04,0.04,0.05,0.48),at:CGPoint(x:1,y:-2)))
        n.addChild(circle(9,color.native))
        n.addChild(ellipse(13,10,color.native.blended(withFraction:0.35,of:.black) ?? color.native,at:CGPoint(x:1.5,y:-3)))
        n.addChild(ellipse(5,3,ink(1,1,1,0.78),at:CGPoint(x:-3,y:4)))
        let top=SKShapeNode(rectOf:CGSize(width:5,height:4),cornerRadius:1)
        top.fillColor=ink(0.83,0.64,0.32);top.strokeColor = .clear;top.position=CGPoint(x:0,y:10);n.addChild(top)
        return n
    }
    static func star(_ color: OrnamentColor) -> SKNode {
        let points=(0..<10).map { i -> CGPoint in
            let angle=CGFloat(i)*CGFloat.pi/5+CGFloat.pi/2,r:CGFloat=i.isMultiple(of:2) ? 15 : 6
            return CGPoint(x:cos(angle)*r,y:sin(angle)*r)
        }
        let n=shape(points,fill:color.native,stroke:ink(1,0.92,0.65),width:1.4); n.glowWidth=2;return n
    }
    static func snowman(stage: Int) -> SKNode {
        let n=SKNode()
        n.addChild(ellipse(86,16,ink(0.02,0.1,0.19,0.23),at:CGPoint(x:0,y:4)))
        n.addChild(circle(42,ink(0.89,0.94,0.98),at:CGPoint(x:0,y:42)))
        n.addChild(ellipse(42,26,.white.withAlphaComponent(0.45),at:CGPoint(x:-15,y:56)))
        guard stage>=2 else {return n}
        n.addChild(circle(32,ink(0.93,0.97,1),at:CGPoint(x:0,y:99)))
        for y in [86,104] {n.addChild(circle(3,ink(0.11,0.15,0.18),at:CGPoint(x:0,y:y)))}
        guard stage>=3 else {return n}
        n.addChild(circle(24,ink(0.95,0.98,1),at:CGPoint(x:0,y:145)))
        for x in [-8,8] {n.addChild(circle(2.5,ink(0.10,0.15,0.18),at:CGPoint(x:x,y:151)))}
        n.addChild(shape([CGPoint(x:1,y:144),CGPoint(x:21,y:140),CGPoint(x:1,y:138)],fill:ink(0.95,0.45,0.10)))
        let scarf=ellipse(52,13,ink(0.76,0.10,0.16),at:CGPoint(x:0,y:125));n.addChild(scarf)
        n.addChild(shape([CGPoint(x:12,y:126),CGPoint(x:23,y:126),CGPoint(x:27,y:93),CGPoint(x:15,y:96)],fill:ink(0.76,0.10,0.16)))
        let hat=SKShapeNode(rectOf:CGSize(width:40,height:23),cornerRadius:3)
        hat.position=CGPoint(x:0,y:170);hat.fillColor=ink(0.13,0.18,0.25);hat.strokeColor = .clear;n.addChild(hat)
        n.addChild(ellipse(59,8,ink(0.13,0.18,0.25),at:CGPoint(x:0,y:160)))
        return n
    }
}
