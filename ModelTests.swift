import Foundation
import CoreGraphics
@main struct ModelTests {
    static func main() throws {
        CompactStatusIconTests.run()
        // Every combination of mode, active interaction, display and backdrop visibility.
        for mode in DeskMode.allCases {
            for active in [false,true] {
                for visible in [false,true] {
                    for backdrop in [false,true] {
                        for selected in [false,true] {
                            let p=DesktopPresentation(interactionActive:active,mode:mode,decorationsVisible:visible,winterBackdrop:backdrop,activeDisplay:selected)
                            let editing=active && visible && selected && mode != .atmosphere
                            precondition(p.editing==editing)
                            precondition(p.backdropVisible==(visible && backdrop))
                            precondition(p.backdropRaised==(editing && backdrop))
                            precondition(p.backdropOpacity==(editing && backdrop ? 0.76 : 1))
                        }
                    }
                }
            }
        }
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
        // Multicolor is optional on disk: old saves are monochrome and old readers ignore it.
        let legacyGarland=Garland(points:[a,b],color:.gold,tinsel:false)
        var legacyData=try JSONSerialization.jsonObject(with:JSONEncoder().encode(legacyGarland)) as! [String:Any]
        legacyData.removeValue(forKey:"multicolor")
        let oldGarland=try JSONDecoder().decode(Garland.self,from:JSONSerialization.data(withJSONObject:legacyData))
        precondition(!oldGarland.isMulticolor && oldGarland.color == .gold)
        let multi=Garland(points:[a,b],color:.gold,tinsel:false,multicolor:true)
        let multiRoundtrip=try JSONDecoder().decode(Garland.self,from:JSONEncoder().encode(multi))
        precondition(multiRoundtrip==multi && multiRoundtrip.isMulticolor)
        struct LegacyGarland:Codable { var id:UUID; var points:[DeskPoint]; var color:OrnamentColor; var tinsel:Bool }
        let oldRead=try JSONDecoder().decode(LegacyGarland.self,from:JSONEncoder().encode(multi))
        precondition(oldRead.id==multi.id && oldRead.points==multi.points && oldRead.color==multi.color && !oldRead.tinsel)
        precondition((0..<7).map {GarlandLighting.color(multi,index:$0)} == [.ruby,.gold,.green,.ice,.pearl,.ruby,.gold])
        precondition(GarlandLighting.color(oldGarland,index:0) == .gold)
        precondition(!Garland(points:[a,b],color:.ice,tinsel:true,multicolor:true).isMulticolor)
        let low=GarlandLighting.pulse(time:1.5*Double.pi/2.7,index:0,mode:.twinkle,reducedMotion:false)
        let high=GarlandLighting.pulse(time:0.5*Double.pi/2.7,index:0,mode:.twinkle,reducedMotion:false)
        precondition(abs(low-0.16)<0.00001 && abs(high-1)<0.00001)
        precondition(GarlandLighting.pulse(time:0,index:0,mode:.twinkle,reducedMotion:false) != GarlandLighting.pulse(time:0,index:1,mode:.twinkle,reducedMotion:false))
        precondition(GarlandLighting.pulse(time:5,index:4,mode:.twinkle,reducedMotion:true)==1)
        precondition(GarlandLighting.pulse(time:5,index:4,mode:.steady,reducedMotion:false)==1)
        precondition(GarlandLighting.pulse(time:5,index:4,mode:.off,reducedMotion:true)==0)
        let lineStart=DeskPoint(x:0.25,y:0.5),lineMid=DeskPoint(x:0.5,y:0.5),lineEnd=DeskPoint(x:0.75,y:0.5)
        let bulbs=GarlandLighting.bulbs(on:[lineStart,lineEnd]),splitBulbs=GarlandLighting.bulbs(on:[lineStart,lineMid,lineMid,lineEnd])
        precondition(bulbs.count==10 && bulbs.count==splitBulbs.count)
        precondition(zip(bulbs,splitBulbs).allSatisfy{$0.0.distance(to:$0.1)<0.000001})
        precondition(abs(bulbs[1].distance(to:bulbs[0])*TreeGeometry.width-16)<0.00001)
        precondition(ReindeerLayout.facesRight(position:100,center:900) && !ReindeerLayout.facesRight(position:1600,center:900))
        precondition(ReindeerLayout.facesRight(position:-1800,center:-900) && !ReindeerLayout.facesRight(position:-100,center:-900))
        for size in [CGSize(width:900,height:190),CGSize(width:420,height:120),CGSize(width:300,height:90)] {
            let viewport=CGRect(origin:.zero,size:size)
            let fit=GreetingLayout.fit(CGSize(width:750,height:95),in:viewport)!
            precondition(viewport.insetBy(dx:11.99,dy:11.99).contains(fit))
            precondition(abs(fit.midX-viewport.midX)<0.001 && abs(fit.midY-viewport.midY)<0.001)
        }
        precondition(GreetingLayout.fit(CGSize(width:750,height:95),in:CGRect(x:0,y:0,width:20,height:90))==nil)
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
        // Independent monitor scenes and stable IDs across a runtime ID change.
        let first=DisplayIdentityCandidate(uuid:"A",legacyID:"7",fallback:"first")
        let second=DisplayIdentityCandidate(uuid:"B",legacyID:"8",fallback:"second")
        let reconnected=DisplayIdentityCandidate(uuid:"B",legacyID:"99",fallback:"second")
        let keys=DisplayRouting.keys([first,second])
        precondition(keys==["uuid:A","uuid:B"])
        precondition(DisplayRouting.keys([reconnected,first])==["uuid:B","uuid:A"])
        precondition(DisplayRouting.enabledKeys(keys,scope:.primary)==["uuid:A"])
        precondition(DisplayRouting.enabledKeys(keys,scope:.all)==keys)
        precondition(DisplayRouting.enabledKeys([],scope:.all).isEmpty)
        precondition(DisplayRouting.selectedKey(keys,preferred:"uuid:B")=="uuid:B")
        precondition(DisplayRouting.selectedKey(["uuid:A"],preferred:"uuid:B")=="uuid:A")
        precondition(DisplayRouting.selectedKey([],preferred:"uuid:B")==nil)
        let duplicate=DisplayRouting.keys([first,DisplayIdentityCandidate(uuid:"A",legacyID:"8",fallback:"second")])
        precondition(Set(duplicate).count==2 && duplicate.allSatisfy{$0.hasPrefix("runtime:")})
        var monitors=WinterSettings()
        var old=DeskComposition.festive();old.scale=1.3
        monitors.displays["7"]=old
        monitors.prepareDisplay(key:"uuid:A",legacyID:"7")
        precondition(monitors.displays["uuid:A"]==old && monitors.displays["7"]==old)
        monitors.prepareDisplay(key:"uuid:B",legacyID:"7")
        precondition(monitors.displays["uuid:B"]?.scale==1.0) // reused number must not claim old composition
        monitors.prepareDisplay(key:"uuid:A",legacyID:"99")
        precondition(monitors.displays["uuid:A"]==old)
        monitors.preferredDisplayID="uuid:B";monitors.displayScope = .all
        let monitorRoundtrip=WinterSettings.load(from:try JSONEncoder().encode(monitors))
        precondition(monitorRoundtrip.preferredDisplayID=="uuid:B" && monitorRoundtrip.effectiveDisplayScope == .all)
        precondition(monitorRoundtrip.displays["uuid:A"]==old)
        var legacyJSON=try JSONSerialization.jsonObject(with:JSONEncoder().encode(monitors)) as! [String:Any]
        for field in ["displayScope","preferredDisplayID","displayLegacyOwners"] {legacyJSON.removeValue(forKey:field)}
        let migrated=WinterSettings.load(from:try JSONSerialization.data(withJSONObject:legacyJSON))
        precondition(migrated.effectiveDisplayScope == .all && migrated.displays["7"]==old)
        precondition(WinterSettings().effectiveDisplayScope == .primary)
        print("PASS: display routing and migration, branch geometry, star, strokes, random styles, legacy/multicolor garlands, pulse and spacing, deer facing, greeting layout, preset, placement, erase, validation, snowman, bounded saves, independent displays, corrupt save")
    }
}
