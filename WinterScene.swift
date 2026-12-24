import AppKit
import SpriteKit

final class WinterScene: SKScene {
    private let treeNode = SKNode()
    private let decorations = SKNode()
    private let snowmen = SKNode()
    private let effects = SKNode()
    private var snow: SKEmitterNode?
    private var pendingStroke: [DeskPoint] = []
    private var draft: SKNode?
    private var moveOffset: CGPoint?
    private var movingOrnament: UUID?
    private var configured = false
    var composition = DeskComposition.festive()
    var settings = WinterSettings()
    var mode: DeskMode = .atmosphere
    var tool: DeskTool = .ornament
    var color: OrnamentColor = .ruby
    var onChange: ((DeskComposition) -> Void)?
    var onEscape: (() -> Void)?

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        guard !configured else { return }
        configured = true
        treeNode.addChild(WinterArt.tree())
        decorations.zPosition=1;treeNode.addChild(decorations)
        treeNode.zPosition=5;addChild(treeNode)
        snowmen.zPosition=6;addChild(snowmen)
        effects.zPosition=8;addChild(effects)
        redraw()
    }
    override func didChangeSize(_ oldSize: CGSize) { if configured {redraw()} }
    func configure(_ composition: DeskComposition, settings: WinterSettings, mode: DeskMode, tool: DeskTool, color: OrnamentColor) {
        self.composition=composition
        self.settings=settings
        if self.mode != mode || self.tool != tool { cancelPending() }
        self.mode=mode;self.tool=tool;self.color=color
        if configured {redraw()}
    }
    func cancelPending() {pendingStroke=[];draft?.removeFromParent();draft=nil;moveOffset=nil;movingOrnament=nil}
    private func local(_ p: DeskPoint) -> CGPoint {
        CGPoint(x:CGFloat(p.x)*WinterArt.treeWidth,y:CGFloat(p.y)*WinterArt.treeHeight)
    }
    private func scenePoint(_ p: DeskPoint) -> CGPoint {CGPoint(x:CGFloat(p.x)*size.width,y:CGFloat(p.y)*size.height)}
    private func normalized(_ p: CGPoint) -> DeskPoint {
        DeskPoint(x:Double(p.x/max(1,size.width)),y:Double(p.y/max(1,size.height))).bounded
    }
    private func treePoint(_ p: CGPoint) -> DeskPoint? {
        let q=treeNode.convert(p,from:self)
        let result=DeskPoint(x:Double(q.x/WinterArt.treeWidth),y:Double(q.y/WinterArt.treeHeight))
        guard (0...1).contains(result.x),(0...1).contains(result.y) else {return nil}
        return result
    }
    private func layoutTree() {
        let fit=min(1.0,size.height*0.68/WinterArt.treeHeight,size.width*0.7/WinterArt.treeWidth)
        let scale=max(0.20,fit*CGFloat(composition.scale))
        treeNode.setScale(scale)
        let w=WinterArt.treeWidth*scale,h=WinterArt.treeHeight*scale
        let x=min(max(w/2,CGFloat(composition.tree.x)*size.width),max(w/2,size.width-w/2))
        let y=min(max(16,CGFloat(composition.tree.y)*size.height),max(16,size.height-h-16))
        treeNode.position=CGPoint(x:x-w/2,y:y)
    }
    private func redraw() {
        layoutTree();treeNode.isHidden = !settings.decorationsVisible
        decorations.removeAllChildren()
        for o in composition.ornaments {
            let node=o.star ? WinterArt.star(o.color) : WinterArt.bauble(o.color)
            node.position=local(o.point);node.zPosition=3;decorations.addChild(node)
        }
        for g in composition.garlands {decorations.addChild(garlandNode(g))}
        snowmen.removeAllChildren()
        for figure in composition.snowmen {
            let n=WinterArt.snowman(stage:figure.stage),p=scenePoint(figure.point)
            n.position=CGPoint(x:min(max(45,p.x),max(45,size.width-45)),y:min(max(10,p.y),max(10,size.height-180)))
            n.setScale(min(1.0,size.height/680));snowmen.addChild(n)
        }
        snowmen.isHidden = !settings.decorationsVisible
        effects.isHidden = !settings.decorationsVisible;updateSnow()
    }


    private func garlandNode(_ g: Garland) -> SKNode {
        let node=SKNode(),points=g.points.map(local)
        guard points.count>=2 else {return node}
        if g.tinsel {
            node.addChild(WinterArt.line(points,color:g.color.native.withAlphaComponent(0.78),width:7))
            node.addChild(WinterArt.line(points,color:.white.withAlphaComponent(0.38),width:2))
        } else {
            node.addChild(WinterArt.line(points,color:NSColor(calibratedWhite:0.19,alpha:0.85),width:1.6))
            var last:CGPoint?
            for (i,p) in points.enumerated() {
                if let last, hypot(p.x-last.x,p.y-last.y)<11 && i != points.count-1 {continue}
                last=p
                let lamp=WinterArt.circle(3.2,settings.lights ? g.color.native : .darkGray,at:p)
                if settings.lights {
                    lamp.glowWidth=4
                    if !settings.reducedMotion {
                        lamp.run(SKAction.repeatForever(SKAction.sequence([
                            SKAction.wait(forDuration:Double(i%5)*0.12),
                            SKAction.fadeAlpha(to:0.55,duration:1.2),
                            SKAction.fadeAlpha(to:1,duration:1.2)
                        ])))
                    }
                }
                node.addChild(lamp)
            }
        }
        node.zPosition=2
        return node
    }
    private func updateSnow() {
        if settings.snowfall && settings.decorationsVisible && !settings.reducedMotion {
            if snow == nil {
                let image=NSImage(size:CGSize(width:8,height:8),flipped:false) { rect in
                    NSColor.white.setFill();NSBezierPath(ovalIn:rect.insetBy(dx:0.5,dy:0.5)).fill();return true
                }
                let e=SKEmitterNode()
                e.particleTexture=SKTexture(image:image)
                e.particleLifetime=18;e.particleLifetimeRange=4
                e.particleSpeed=55;e.particleSpeedRange=25
                e.emissionAngle = -.pi/2;e.emissionAngleRange=0.28
                e.particleAlpha=0.62;e.particleAlphaRange=0.25;e.particleAlphaSpeed = -0.02
                e.particleScale=0.44;e.particleScaleRange=0.31
                e.xAcceleration=4;e.particleRotationRange = .pi
                e.zPosition=3;addChild(e);snow=e
            }
            snow?.position=CGPoint(x:size.width/2,y:size.height+8)
            snow?.particlePositionRange=CGVector(dx:size.width,dy:8)
            snow?.particleBirthRate=CGFloat(5+settings.snowfallDensity*26)*max(0.6,min(1.8,size.width/1440))
        } else {snow?.removeFromParent();snow=nil}
    }
    private func changed() {composition.sanitize();onChange?(composition);redraw()}

    override func mouseDown(with event: NSEvent) {
        guard mode != .atmosphere else {return}
        let p=event.location(in:self)
        if mode == .play {
            if tool == .snowman {composition.addSnow(at:normalized(p));changed()}
            else {throwSnowball(to:p)}
            return
        }
        switch tool {
        case .moveTree:
            moveOffset=CGPoint(x:p.x-(treeNode.position.x+WinterArt.treeWidth*treeNode.xScale/2),y:p.y-treeNode.position.y)
        case .ornament,.star:
            if let point=treePoint(p) {
                if let nearest=composition.ornaments.min(by:{$0.point.distance(to:point)<$1.point.distance(to:point)}), nearest.point.distance(to:point)<0.035 {movingOrnament=nearest.id;return}
                composition.addOrnament(at:point,color:color,star:tool == .star)
                changed()
                if tool == .star && !settings.reducedMotion {
                    treeNode.run(SKAction.sequence([SKAction.fadeAlpha(to:0.72,duration:0.13),SKAction.fadeAlpha(to:1,duration:0.28)]))
                }
            }
        case .erase:
            if let point=treePoint(p) {composition.erase(at:point);changed()}
            else if let i=composition.snowmen.firstIndex(where: { $0.point.distance(to:normalized(p))<0.08 }) {
                composition.snowmen.remove(at:i);changed()
            }
        case .lights,.tinsel:
            if let point=treePoint(p) {pendingStroke=[point]}
        case .snowman,.snowball: break
        }
    }
    override func mouseDragged(with event: NSEvent) {
        guard mode == .decorate else {return}
        let p=event.location(in:self)
        if let movingOrnament, let i=composition.ornaments.firstIndex(where:{$0.id==movingOrnament}), let point=treePoint(p) {
            composition.ornaments[i].point=point;redraw()
        } else if tool == .moveTree, let offset=moveOffset {
            composition.tree=normalized(CGPoint(x:p.x-offset.x,y:p.y-offset.y))
            layoutTree()
        } else if (tool == .lights || tool == .tinsel), let point=treePoint(p), let last=pendingStroke.last {
            guard pendingStroke.count<400,last.distance(to:point)>0.008 else {return}
            pendingStroke.append(point)
            draft?.removeFromParent()
            let preview=garlandNode(Garland(points:pendingStroke,color:color,tinsel:tool == .tinsel))
            treeNode.addChild(preview);draft=preview
        }
    }
    override func mouseUp(with event: NSEvent) {
        guard mode == .decorate else {return}
        if movingOrnament != nil {movingOrnament=nil;changed()}
        else if tool == .moveTree, moveOffset != nil {moveOffset=nil;changed()}
        else if tool == .lights || tool == .tinsel {
            if pendingStroke.count>=2 && composition.garlands.count<35 {
                composition.garlands.append(Garland(points:pendingStroke,color:color,tinsel:tool == .tinsel))
            }
            cancelPending();changed()
        }
    }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {onEscape?()} else {super.keyDown(with:event)}
    }

    func clearEffects() {effects.removeAllChildren()}
    private func throwSnowball(to p: CGPoint) {
        if effects.children.count>45 {effects.children.first?.removeFromParent()}
        if settings.reducedMotion {impact(at:p);return}
        let origin=CGPoint(x:size.width*0.5,y:18)
        let ball=WinterArt.circle(10,.white,at:origin);effects.addChild(ball)
        let path=CGMutablePath();path.move(to:origin)
        path.addQuadCurve(to:p,control:CGPoint(x:(origin.x+p.x)/2,y:min(size.height+80,max(origin.y,p.y)+size.height*0.29)))
        ball.run(SKAction.sequence([
            SKAction.follow(path,asOffset:false,orientToPath:false,duration:0.43),
            SKAction.run { [weak self] in self?.impact(at:p) },
            SKAction.removeFromParent()
        ]))
    }
    private func impact(at p: CGPoint) {
        let patch = SKNode();patch.position=p;effects.addChild(patch)
        for i in 0..<12 {
            let angle=CGFloat(i)*2*CGFloat.pi/12
            let distance=CGFloat(5+i%4*3)
            let dot=WinterArt.circle(CGFloat(3+i%3),NSColor.white.withAlphaComponent(0.82),at:CGPoint(x:cos(angle)*distance,y:sin(angle)*distance))
            patch.addChild(dot)
            if !settings.reducedMotion {
                dot.run(SKAction.move(by:CGVector(dx:cos(angle)*11,dy:sin(angle)*11),duration:0.19))
            }
        }
        patch.run(SKAction.sequence([SKAction.wait(forDuration:4),SKAction.fadeOut(withDuration:2),SKAction.removeFromParent()]))
    }
}

// Separate background window below Finder icons; no change to the user's real wallpaper.
final class WinterBackdrop: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let b=bounds
        let colors=[NSColor(calibratedRed:0.13,green:0.20,blue:0.34,alpha:1),
                    NSColor(calibratedRed:0.035,green:0.075,blue:0.16,alpha:1)]
        NSGradient(colors:colors)?.draw(in:b,angle:90)
        for layer in 0..<3 {
            let path=NSBezierPath()
            let horizon=b.height*(0.30-CGFloat(layer)*0.075)
            path.move(to:.zero);path.line(to:CGPoint(x:0,y:horizon))
            for i in 1...24 {
                let t=CGFloat(i)/24
                let h=horizon+sin(t*19+CGFloat(layer)*2)*b.height*0.038+cos(t*33+CGFloat(layer))*b.height*0.025
                path.line(to:CGPoint(x:t*b.width,y:h))
            }
            path.line(to:CGPoint(x:b.width,y:0));path.close()
            NSColor(calibratedRed:0.08+CGFloat(layer)*0.024,green:0.14+CGFloat(layer)*0.045,blue:0.24+CGFloat(layer)*0.05,alpha:1).setFill()
            path.fill()
        }
        let bank=NSBezierPath()
        bank.move(to:.zero);bank.line(to:CGPoint(x:0,y:b.height*0.055))
        bank.curve(to:CGPoint(x:b.width,y:b.height*0.075),controlPoint1:CGPoint(x:b.width*0.32,y:b.height*0.12),controlPoint2:CGPoint(x:b.width*0.65,y:b.height*0.0))
        bank.line(to:CGPoint(x:b.width,y:0));bank.close()
        NSColor(calibratedRed:0.29,green:0.38,blue:0.53,alpha:1).setFill();bank.fill()
    }
}
