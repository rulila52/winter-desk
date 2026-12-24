import Foundation
@main struct ModelTests {
    static func main() throws {
        var scene = DeskComposition.festive()
        precondition(scene.ornaments.count==6 && scene.garlands.count==3)
        let count=scene.ornaments.count
        scene.addOrnament(at:DeskPoint(x:0.66,y:0.50),color:.ice,star:false)
        precondition(scene.ornaments.count==count+1)
        scene.erase(at:DeskPoint(x:0.66,y:0.50))
        precondition(scene.ornaments.count==count)
        scene.addOrnament(at:DeskPoint(x:1.9,y:0.1),color:.ruby,star:false)
        precondition(scene.ornaments.count==count)
        // A rectangular corner and a gap in a branch must not accept decorations.
        precondition(!TreeGeometry.contains(DeskPoint(x:0.04,y:0.85)))
        precondition(TreeGeometry.contains(DeskPoint(x:0.5,y:0.5)))
        scene.addOrnament(at:DeskPoint(x:0.04,y:0.85),color:.ruby,star:false)
        precondition(scene.ornaments.count==count)
        scene.addOrnament(at:DeskPoint(x:0.5,y:0.6),color:.ice,star:true)
        precondition(scene.ornaments.filter{$0.star}.count==1)
        precondition(scene.ornaments.first(where:{$0.star})?.point==TreeGeometry.starPoint)
        let a=DeskPoint(x:0.45,y:0.5),b=DeskPoint(x:0.55,y:0.5),outside=DeskPoint(x:0.02,y:0.98)
        precondition(TreeGeometry.segmentFits(from:a,to:b))
        precondition(!TreeGeometry.segmentFits(from:a,to:outside))
        precondition(TreeGeometry.validStroke([a,b,outside,a])==[a,b])
        precondition(TreeGeometry.validStroke([a,DeskPoint(x:0.46,y:0.5)]).isEmpty)
        let rescued=TreeGeometry.nearestBranch(to:outside)
        precondition(TreeGeometry.contains(rescued))
        var randomized=scene
        randomized.surprise()
        precondition(randomized.tree==scene.tree && randomized.scale==scene.scale)
        precondition(randomized.ornaments.filter{$0.star}.count==1)
        precondition(randomized.ornaments.allSatisfy{$0.star || TreeGeometry.contains($0.point)})
        precondition(randomized.garlands.allSatisfy{TreeGeometry.validStroke($0.points)==$0.points})
        precondition(WinterSettings().lightingMode == .twinkle)
        var lights=WinterSettings();lights.lightAnimation=false
        precondition(lights.lightingMode == .steady)
        lights.lights=false;precondition(lights.lightingMode == .off)
        let at=DeskPoint(x:0.8,y:0.1)
        for _ in 1...3 {scene.addSnow(at:at)}
        precondition(scene.snowmen.count==1 && scene.snowmen[0].stage==3)
        scene.tree=DeskPoint(x:-1,y:2);scene.scale=5;scene.sanitize()
        precondition(scene.tree==DeskPoint(x:0,y:1) && scene.scale==1.5)
        var settings=WinterSettings()
        settings.displays["A"]=scene
        settings.displays["B"]=DeskComposition.festive()
        settings.snowfallDensity=1.5
        let restored=WinterSettings.load(from:try JSONEncoder().encode(settings))
        precondition(restored.displays["A"]==scene && restored.displays["B"]?.snowmen.isEmpty==true)
        precondition(restored.snowfallDensity == 1)
        precondition(WinterSettings.load(from:Data("broken".utf8)).displays.isEmpty)
        for _ in 0..<200 {scene.addOrnament(at:DeskPoint(x:0.5,y:0.5),color:.gold,star:false)}
        precondition(scene.ornaments.count==120)
        print("PASS: branch geometry, star, strokes, random styles, lights, preset, placement, erase, validation, snowman, bounded saves, independent displays, corrupt save")
    }
}
