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
        print("PASS: preset, placement, erase, validation, snowman, bounded saves, independent displays, corrupt save")
    }
}
