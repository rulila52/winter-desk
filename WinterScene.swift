import AppKit
import SpriteKit

final class WinterScene: SKScene {
    private let treeNode = SKNode()
    private let decorations = SKNode()
    private let ornamentNodes = SKNode()
    private let garlandNodes = SKNode()
    private var drawnOrnaments: [Ornament]?
    private var drawnGarlands: [Garland]?
    private var drawnPresents: Bool?
    private var drawnSnowmen: [SnowFigure]?
    private var drawnSnowmenSize = CGSize.zero
    private struct Lamp {
        let glow: SKNode
        let core: SKNode
        let highlight: SKNode
        let index: Int
    }
    private var lamps: [Lamp] = []
    private var lightTime: Double = 0
    private var lightClock: TimeInterval?
    private var starTextures: [OrnamentColor:SKTexture] = [:]
    private let giftBoxes = SKNode()
    private let giftPositions = [DeskPoint(x:0.23,y:0.015),DeskPoint(x:0.50,y:0.012),DeskPoint(x:0.78,y:0.015)]
    private let snowmen = SKNode()
    private let effects = SKNode()
    private var snow: SKEmitterNode?
    private var deer:SKNode?
    private var deerSize:CGSize = .zero
    private var deerAnimated=false
    private var pendingStroke: [DeskPoint] = []
    private var strokeEnded = false
    private var draft: SKNode?
    private var moveOffset: CGPoint?
    private var movingOrnament: UUID?
    private var configured = false
    var composition = DeskComposition.festive()
    var settings = WinterSettings()
    var mode: DeskMode = .atmosphere
    var tool: DeskTool = .ornament
    var color: OrnamentColor = .ruby
    var multicolorLights = false
    var onChange: ((DeskComposition) -> Void)?
    var onEscape: (() -> Void)?

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        guard !configured else { return }
        configured = true
        treeNode.addChild(WinterArt.tree())
        decorations.zPosition=1;treeNode.addChild(decorations)
        ornamentNodes.zPosition=3;decorations.addChild(ornamentNodes)
        garlandNodes.zPosition=2;decorations.addChild(garlandNodes)
        giftBoxes.zPosition=4;treeNode.addChild(giftBoxes)
        treeNode.zPosition=5;addChild(treeNode)
        snowmen.zPosition=6;addChild(snowmen)
        effects.zPosition=14;addChild(effects)
        redraw()
    }
    override func didChangeSize(_ oldSize: CGSize) { if configured {redraw()} }
    func configure(_ composition: DeskComposition, settings: WinterSettings, mode: DeskMode, tool: DeskTool, color: OrnamentColor, multicolorLights: Bool = false) {
        self.composition=composition
        if settings.reducedMotion && !self.settings.reducedMotion { clearEffects() }
        self.settings=settings
        if self.mode != mode || self.tool != tool || self.color != color || self.multicolorLights != multicolorLights { cancelPending() }
        self.mode=mode;self.tool=tool;self.color=color;self.multicolorLights=multicolorLights
        if configured {redraw()}
    }
    func cancelPending() {pendingStroke=[];strokeEnded=false;draft?.removeFromParent();draft=nil;moveOffset=nil;movingOrnament=nil}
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
        let maxFit=max(0.01,min((size.width-16)/WinterArt.treeWidth,(size.height-32)/WinterArt.treeHeight))
        let scale=max(0.01,min(maxFit,fit*CGFloat(composition.scale)))
        treeNode.setScale(scale)
        let w=WinterArt.treeWidth*scale,h=WinterArt.treeHeight*scale
        let x=min(max(w/2,CGFloat(composition.tree.x)*size.width),max(w/2,size.width-w/2))
        let y=min(max(16,CGFloat(composition.tree.y)*size.height),max(16,size.height-h-16))
        treeNode.position=CGPoint(x:x-w/2,y:y)
    }
    private func redraw() {
        layoutTree();treeNode.isHidden = !settings.decorationsVisible
        if drawnOrnaments != composition.ornaments {
            ornamentNodes.removeAllChildren()
            for o in composition.ornaments {
                let node=o.star ? WinterArt.star(o.color) : WinterArt.bauble(o.color)
                node.position=local(o.point);ornamentNodes.addChild(node)
            }
            drawnOrnaments=composition.ornaments
        }
        if drawnGarlands != composition.garlands {
            lamps.removeAll();garlandNodes.removeAllChildren()
            for g in composition.garlands {garlandNodes.addChild(garlandNode(g,trackPulse:true))}
            drawnGarlands=composition.garlands
        }
        if drawnPresents != settings.presentsVisible {
            giftBoxes.removeAllChildren()
            if settings.presentsVisible {
                for (p,c) in zip(giftPositions,[OrnamentColor.ruby,.ice,.green]) {
                    let node=WinterArt.gift(c);node.position=local(p);giftBoxes.addChild(node)
                }
            }
            drawnPresents=settings.presentsVisible
        }
        if drawnSnowmen != composition.snowmen || drawnSnowmenSize != size {
            snowmen.removeAllChildren()
            for figure in composition.snowmen {
                let n=WinterArt.snowman(stage:figure.stage),p=scenePoint(figure.point)
                n.position=CGPoint(x:min(max(45,p.x),max(45,size.width-45)),y:min(max(10,p.y),max(10,size.height-180)))
                n.setScale(min(1.0,size.height/680));snowmen.addChild(n)
            }
            drawnSnowmen=composition.snowmen;drawnSnowmenSize=size
        }
        updateLamps()
        snowmen.isHidden = !settings.decorationsVisible
        effects.isHidden = !settings.decorationsVisible;updateSnow();updateReindeer()
    }


    private func updateLamp(_ lamp: Lamp) {
        let pulse=CGFloat(GarlandLighting.pulse(time:lightTime,index:lamp.index,mode:settings.lightingMode,reducedMotion:settings.reducedMotion))
        lamp.glow.alpha=0.16*pulse
        lamp.core.alpha=pulse == 0 ? 0 : 0.10+0.90*pulse
        lamp.highlight.alpha=pulse
    }
    private func updateLamps() { lamps.forEach(updateLamp) }
    override func update(_ currentTime: TimeInterval) {
        let delta=min(0.1,max(0,currentTime-(lightClock ?? currentTime)))
        lightClock=currentTime
        guard settings.decorationsVisible,settings.lightingMode == .twinkle,!settings.reducedMotion else {return}
        lightTime += delta;updateLamps()
    }
    private func garlandNode(_ g: Garland,trackPulse: Bool = false) -> SKNode {
        let node=SKNode(),points=g.points.map(local)
        guard points.count>=2 else {return node}
        if g.tinsel {
            node.addChild(WinterArt.line(points,color:g.color.native.withAlphaComponent(0.78),width:7))
            node.addChild(WinterArt.line(points,color:.white.withAlphaComponent(0.38),width:2))
        } else {
            node.addChild(WinterArt.line(points,color:NSColor(calibratedRed:0.11,green:0.18,blue:0.13,alpha:1),width:2))
            for (i,p) in GarlandLighting.bulbs(on:g.points).enumerated() {
                let position=local(p),color=GarlandLighting.color(g,index:i).native
                let base=WinterArt.circle(3.5,NSColor(calibratedRed:0.07,green:0.10,blue:0.08,alpha:1),at:position)
                let glow=WinterArt.circle(9,color,at:position)
                let core=WinterArt.circle(3.8,color,at:position)
                let highlight=WinterArt.circle(1.2,.white,at:CGPoint(x:position.x-1,y:position.y+1))
                glow.zPosition=1;core.zPosition=2;highlight.zPosition=3
                for part in [base,glow,core,highlight] {node.addChild(part)}
                let lamp=Lamp(glow:glow,core:core,highlight:highlight,index:i)
                updateLamp(lamp)
                if trackPulse {lamps.append(lamp)}
            }
        }
        return node
    }
    private func updateReindeer() {
        guard settings.wanderingReindeer == true, settings.reindeerAboveWindows != true, settings.decorationsVisible else {
            deer?.removeFromParent();deer=nil;return
        }
        let animated = !settings.reducedMotion
        guard deer == nil || deerSize != size || deerAnimated != animated else {return}
        deer?.removeFromParent()
        let actor=WinterArt.reindeer(animated:animated)
        let scale=min(0.85,max(0.4,size.height/900))
        actor.setScale(scale);actor.zPosition=20
        let left=min(size.width/2,80*scale),right=max(left,size.width-80*scale)
        actor.position=CGPoint(x:animated ? left : right,y:12)
        if !animated && !ReindeerLayout.facesRight(position:Double(actor.position.x),center:Double(size.width/2)) {actor.xScale = -scale}
        addChild(actor);deer=actor;deerSize=size;deerAnimated=animated
        if animated && right>left {
            let duration=TimeInterval(max(2,(right-left)/42))
            actor.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveTo(x:right,duration:duration),SKAction.wait(forDuration:1.5),
                SKAction.scaleX(to:-scale,duration:0.16),
                SKAction.moveTo(x:left,duration:duration),SKAction.wait(forDuration:1.5),
                SKAction.scaleX(to:scale,duration:0.16)
            ])))
        }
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
            else if tool == .gift {openGift(at:p)}
            else {throwSnowball(to:p)}
            return
        }
        switch tool {
        case .moveTree:
            guard let point = treePoint(p), TreeGeometry.contains(point) else { return }
            moveOffset=CGPoint(x:p.x-(treeNode.position.x+WinterArt.treeWidth*treeNode.xScale/2),y:p.y-treeNode.position.y)
        case .ornament,.star:
            if let point=treePoint(p), TreeGeometry.contains(point) || (tool == .star && point.distance(to:TreeGeometry.starPoint)<0.07) {
                if let nearest=composition.ornaments.filter({ !$0.star }).min(by:{$0.point.distance(to:point)<$1.point.distance(to:point)}), nearest.point.distance(to:point)<0.035 && tool == .ornament {movingOrnament=nearest.id;return}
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
            if let point=treePoint(p), TreeGeometry.contains(point) {pendingStroke=[point];strokeEnded=false}
        case .snowman,.snowball,.gift: break
        }
    }
    override func mouseDragged(with event: NSEvent) {
        guard mode == .decorate else {return}
        let p=event.location(in:self)
        if let movingOrnament, let i=composition.ornaments.firstIndex(where:{$0.id==movingOrnament}), let point=treePoint(p), TreeGeometry.contains(point) {
            composition.ornaments[i].point=point;redraw()
        } else if tool == .moveTree, let offset=moveOffset {
            composition.tree=normalized(CGPoint(x:p.x-offset.x,y:p.y-offset.y))
            layoutTree()
        } else if (tool == .lights || tool == .tinsel), let last=pendingStroke.last, !strokeEnded {
            guard let point=treePoint(p), TreeGeometry.segmentFits(from:last,to:point) else {strokeEnded=true;return}
            guard pendingStroke.count<400,last.distance(to:point)>0.008 else {return}
            pendingStroke.append(point)
            draft?.removeFromParent()
            let preview=garlandNode(Garland(points:pendingStroke,color:color,tinsel:tool == .tinsel,multicolor:tool == .lights && multicolorLights ? true : nil))
            preview.zPosition=6;treeNode.addChild(preview);draft=preview
        }
    }
    override func mouseUp(with event: NSEvent) {
        guard mode == .decorate else {return}
        if movingOrnament != nil {movingOrnament=nil;changed()}
        else if tool == .moveTree, moveOffset != nil {moveOffset=nil;changed()}
        else if tool == .lights || tool == .tinsel {
            let valid=TreeGeometry.validStroke(pendingStroke)
            if valid.count>=2 && composition.garlands.count<35 {
                composition.garlands.append(Garland(points:valid,color:color,tinsel:tool == .tinsel,multicolor:tool == .lights && multicolorLights ? true : nil))
            }
            cancelPending();changed()
        }
    }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {onEscape?()} else {super.keyDown(with:event)}
    }

    private func effectStar(_ color: OrnamentColor) -> SKNode {
        if let texture=starTextures[color] {return SKSpriteNode(texture:texture)}
        let shape=WinterArt.star(color)
        // Retained texture for repeated particle bursts; fallback preserves the vector.
        if let texture=view?.texture(from:shape) {
            starTextures[color]=texture
            return SKSpriteNode(texture:texture)
        }
        return shape
    }
    private func openGift(at p:CGPoint) {
        guard settings.presentsVisible, let q=treePoint(p),
              let index=giftPositions.indices.min(by:{giftPositions[$0].distance(to:q)<giftPositions[$1].distance(to:q)}),
              abs(giftPositions[index].x-q.x)<0.10, q.y<0.15,
              giftBoxes.children.indices.contains(index) else {return}
        let box=giftBoxes.children[index]
        if box.hasActions() {return}
        if effects.children.count>=28 {effects.children.first?.removeFromParent()}
        if !settings.reducedMotion {
            box.run(SKAction.sequence([SKAction.scale(to:1.15,duration:0.12),SKAction.scale(to:1,duration:0.26)]))
        }
        let burst=SKNode();burst.position=treeNode.convert(CGPoint(x:box.position.x,y:box.position.y+36),to:self);effects.addChild(burst)
        let palette:[OrnamentColor]=[.gold,.ruby,.ice,.pearl]
        for i in 0..<12 {
            let star=effectStar(palette[i % palette.count]);star.setScale(0.35);burst.addChild(star)
            let angle=CGFloat(i)*2*CGFloat.pi/12, radius=CGFloat(35+i%3*18)
            let target=CGPoint(x:cos(angle)*radius,y:sin(angle)*radius+24)
            if settings.reducedMotion {star.position=target}
            else {star.run(SKAction.move(to:target,duration:0.5))}
        }
        burst.run(SKAction.sequence([SKAction.wait(forDuration:0.8),SKAction.fadeOut(withDuration:0.6),SKAction.removeFromParent()]))
    }
    func clearEffects() {effects.removeAllChildren()}
    private func throwSnowball(to p: CGPoint) {
        if effects.children.count>=28 {effects.children.first?.removeFromParent()}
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
