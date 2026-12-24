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
    static let treeWidth = CGFloat(TreeGeometry.width)
    static let treeHeight = CGFloat(TreeGeometry.height)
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
            let contour = TreeGeometry.contour(tier: tier).map {
                CGPoint(x: CGFloat($0.x)*treeWidth, y: CGFloat($0.y)*treeHeight)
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
    static func reindeer(animated:Bool) -> SKNode {
        let n=SKNode(), brown=ink(0.52,0.29,0.14), pale=ink(0.88,0.72,0.49), dark=ink(0.24,0.15,0.09)
        n.addChild(ellipse(88,14,ink(0.03,0.08,0.12,0.22),at:CGPoint(x:0,y:1)))
        for (i,x) in [-24.0,-12.0,12.0,25.0].enumerated() {
            let leg=SKNode();leg.position=CGPoint(x:CGFloat(x),y:29)
            leg.addChild(line([.zero,CGPoint(x:-3,y:-14),CGPoint(x:2,y:-26)],color:i.isMultiple(of:2) ? brown : dark,width:6))
            leg.addChild(line([CGPoint(x:0,y:-26),CGPoint(x:5,y:-26)],color:dark,width:5))
            n.addChild(leg)
            if animated {
                let angle:CGFloat=i.isMultiple(of:2) ? 0.24 : -0.24
                leg.run(SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle:angle,duration:0.32),SKAction.rotate(toAngle:-angle,duration:0.32)])))
            }
        }
        n.addChild(ellipse(74,38,brown,at:CGPoint(x:0,y:40)))
        n.addChild(ellipse(50,22,pale.withAlphaComponent(0.7),at:CGPoint(x:0,y:31)))
        n.addChild(line([CGPoint(x:24,y:42),CGPoint(x:39,y:65)],color:brown,width:20))
        n.addChild(ellipse(32,27,brown,at:CGPoint(x:44,y:70)))
        n.addChild(ellipse(20,15,pale,at:CGPoint(x:55,y:64)))
        n.addChild(circle(5,ink(0.92,0.12,0.19),at:CGPoint(x:63,y:65)))
        n.addChild(circle(2.5,dark,at:CGPoint(x:47,y:75)))
        n.addChild(ellipse(18,7,brown,at:CGPoint(x:30,y:81)))
        n.addChild(ellipse(17,9,pale,at:CGPoint(x:-37,y:48)))
        for x in [36.0,47.0] {
            let a=CGFloat(x)
            n.addChild(line([CGPoint(x:a,y:80),CGPoint(x:a-4,y:101),CGPoint(x:a+1,y:110)],color:dark,width:3))
            n.addChild(line([CGPoint(x:a-3,y:96),CGPoint(x:a-13,y:104)],color:dark,width:3))
            n.addChild(line([CGPoint(x:a-2,y:100),CGPoint(x:a+8,y:105)],color:dark,width:3))
        }
        n.addChild(line([CGPoint(x:29,y:52),CGPoint(x:45,y:52)],color:ink(0.79,0.10,0.14),width:5))
        n.addChild(circle(4,ink(1,0.78,0.24),at:CGPoint(x:39,y:49)))
        return n
    }
    static func gift(_ color: OrnamentColor) -> SKNode {
        let n=SKNode()
        n.addChild(ellipse(52,12,ink(0.03,0.07,0.1,0.30),at:CGPoint(x:0,y:2)))
        let box=SKShapeNode(rectOf:CGSize(width:44,height:31),cornerRadius:3)
        box.position=CGPoint(x:0,y:18);box.fillColor=color.native;box.strokeColor=ink(0.12,0.12,0.12,0.65)
        n.addChild(box)
        let lid=SKShapeNode(rectOf:CGSize(width:48,height:9),cornerRadius:2)
        lid.position=CGPoint(x:0,y:33);lid.fillColor=color.native.blended(withFraction:0.15,of:.white) ?? color.native;lid.strokeColor = .clear
        n.addChild(lid)
        n.addChild(line([CGPoint(x:0,y:4),CGPoint(x:0,y:37)],color:ink(1,0.84,0.38),width:5))
        n.addChild(line([CGPoint(x:-21,y:19),CGPoint(x:21,y:19)],color:ink(1,0.84,0.38),width:4))
        for x in [-8.0,8.0] {
            let bow=ellipse(15,8,ink(1,0.84,0.38),at:CGPoint(x:CGFloat(x),y:40))
            bow.zRotation=CGFloat(x)*0.07;n.addChild(bow)
        }
        return n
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
