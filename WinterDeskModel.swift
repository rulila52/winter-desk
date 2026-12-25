import Foundation
import CoreGraphics

enum DeskMode: String, CaseIterable, Identifiable {
    case atmosphere = "Atmosphere", decorate = "Decorate", play = "Play"
    var id: String { rawValue }
}
/// The presentation is derived from transient interaction, never saved to disk.
struct DesktopPresentation {
    let editing: Bool
    let backdropVisible: Bool
    var backdropRaised: Bool { editing && backdropVisible }
    var backdropOpacity: CGFloat { backdropRaised ? 0.76 : 1 }

    init(interactionActive:Bool, mode:DeskMode, decorationsVisible:Bool, winterBackdrop:Bool, activeDisplay:Bool) {
        editing = interactionActive && mode != .atmosphere && decorationsVisible && activeDisplay
        backdropVisible = decorationsVisible && winterBackdrop
    }
}

enum DeskTool: String, CaseIterable, Identifiable {
    case ornament = "Ornament", lights = "Lights", tinsel = "Tinsel", star = "Star"
    case moveTree = "Move tree", erase = "Erase", snowman = "Snowman", snowball = "Snowball", gift = "Gifts"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .ornament: return "circle.fill"
        case .lights: return "lightbulb"
        case .tinsel: return "waveform.path"
        case .star: return "star.fill"
        case .moveTree: return "arrow.up.and.down.and.arrow.left.and.right"
        case .erase: return "eraser"
        case .snowman: return "snowman"
        case .snowball: return "snowflake"
        case .gift: return "gift.fill"
        }
    }
}
enum OrnamentColor: String, CaseIterable, Codable, Identifiable {
    case ruby, gold, pearl, ice, green
    var id: String { rawValue }
}
struct DeskPoint: Codable, Equatable {
    var x: Double
    var y: Double
    var bounded: DeskPoint { DeskPoint(x: min(1,max(0,x)), y: min(1,max(0,y))) }
    func distance(to other: DeskPoint) -> Double { hypot(x-other.x,y-other.y) }
}

/// The same branch polygons drive rendering and hit-testing.
enum TreeGeometry {
    static let width = 300.0
    static let height = 400.0
    static let starPoint = DeskPoint(x: 0.5, y: 378.0 / height)
    static func contour(tier: Int) -> [DeskPoint] {
        let base = Double(37 + tier * 57), apex = base + Double(133 - tier * 5)
        let half = Double(145 - tier * 24), center = width / 2
        func p(_ x: Double, _ y: Double) -> DeskPoint { DeskPoint(x: x / width, y: y / height) }
        var result = [p(center, apex)]
        for j in 1...8 {
            let t = Double(j) / 8, wobble = j.isMultiple(of: 2) ? 0.90 : 1.05
            result.append(p(center - half*t*wobble, apex - (apex-base)*t))
            if j < 8 { result.append(p(center-half*t*0.75, apex-(apex-base)*t+4)) }
        }
        result += [p(center-half*0.65,base+4),p(center-half*0.36,base-8),p(center,base+2),
                   p(center+half*0.37,base-8),p(center+half*0.68,base+4),p(center+half,base)]
        for j in stride(from: 7, through: 1, by: -1) {
            let t = Double(j) / 8
            result += [p(center+half*t*0.78,apex-(apex-base)*t+5),p(center+half*t,apex-(apex-base)*t)]
        }
        return result
    }
    private static let polygons = (0..<5).map { contour(tier: $0) }
    static func contains(_ point: DeskPoint) -> Bool {
        guard (0...1).contains(point.x), (0...1).contains(point.y) else { return false }
        return polygons.contains { polygon in
            var inside = false
            var j = polygon.count - 1
            for i in polygon.indices {
                let a = polygon[i], b = polygon[j]
                if (a.y > point.y) != (b.y > point.y),
                   point.x < (b.x-a.x)*(point.y-a.y)/(b.y-a.y)+a.x { inside.toggle() }
                j = i
            }
            return inside
        }
    }
    static func segmentFits(from a: DeskPoint, to b: DeskPoint) -> Bool {
        let steps = max(1, Int(ceil(a.distance(to: b) / 0.004)))
        return (0...steps).allSatisfy { i in
            let t = Double(i) / Double(steps)
            return contains(DeskPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t))
        }
    }
    static func nearestBranch(to point: DeskPoint) -> DeskPoint {
        if contains(point) { return point }
        // Rescue legacy ornaments without discarding them.
        let y = min(0.92, max(0.10, point.y))
        for step in 0...100 {
            let t = Double(step)/100
            let p = DeskPoint(x: point.x+(0.5-point.x)*t, y: y)
            if contains(p) { return p }
        }
        return DeskPoint(x: 0.5, y: 0.5)
    }
    static func validStroke(_ points: [DeskPoint]) -> [DeskPoint] {
        var best: [DeskPoint] = [], run: [DeskPoint] = []
        func length(_ p: [DeskPoint]) -> Double { zip(p, p.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) } }
        for point in points {
            if contains(point) {
                if let previous = run.last, !segmentFits(from: previous, to: point) {
                    if length(run) > length(best) { best = run }
                    run = []
                }
                run.append(point)
            } else {
                if length(run) > length(best) { best = run }
                run = []
            }
        }
        if length(run) > length(best) { best = run }
        return length(best) >= 0.055 ? best : []
    }
}
struct Ornament: Codable, Identifiable, Equatable {
    var id = UUID()
    var point: DeskPoint
    var color: OrnamentColor
    var star = false
}
struct Garland: Codable, Identifiable, Equatable {
    var id = UUID()
    var points: [DeskPoint]
    var color: OrnamentColor
    var tinsel: Bool
    // Optional on disk so both legacy saves and older builds remain compatible.
    var multicolor: Bool? = nil
    var isMulticolor: Bool { multicolor == true && !tinsel }
}
enum GarlandLighting {
    static let palette: [OrnamentColor] = [.ruby,.gold,.green,.ice,.pearl]
    static func color(_ g: Garland,index: Int) -> OrnamentColor {
        g.isMulticolor ? palette[index % palette.count] : g.color
    }
    static func pulse(time: Double,index: Int,mode: LightMode,reducedMotion: Bool) -> Double {
        guard mode != .off else { return 0 }
        guard mode == .twinkle && !reducedMotion else { return 1 }
        return 0.16 + 0.84 * (0.5 + 0.5 * sin(2.7*time + Double(index)*1.44))
    }
    // Even arc-length sampling, independent of input mouse event frequency.
    static func bulbs(on points: [DeskPoint],spacing: Double = 16) -> [DeskPoint] {
        guard points.count > 1, spacing > 0 else { return [] }
        var result: [DeskPoint] = [], run = 0.0, next = 0.0
        for (a,b) in zip(points,points.dropFirst()) {
            let length = hypot((b.x-a.x)*TreeGeometry.width,(b.y-a.y)*TreeGeometry.height)
            guard length > 0.001 else { continue }
            while next <= run + length {
                let t = min(1,max(0,(next-run)/length))
                result.append(DeskPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t))
                next += spacing
            }
            run += length
        }
        return result
    }
}
enum ReindeerLayout {
    // At the right edge, face inward, including in an above-window actor.
    static func facesRight(position: Double,center: Double) -> Bool { position <= center }
}
enum GreetingLayout {
    static func fit(_ content:CGSize,in viewport:CGRect,padding:CGFloat=12)->CGRect? {
        guard content.width>0,content.height>0,viewport.width>padding*2,viewport.height>padding*2 else {return nil}
        let scale=min((viewport.width-padding*2)/content.width,(viewport.height-padding*2)/content.height)
        let size=CGSize(width:content.width*scale,height:content.height*scale)
        return CGRect(x:viewport.midX-size.width/2,y:viewport.midY-size.height/2,width:size.width,height:size.height)
    }
}
struct SnowFigure: Codable, Identifiable, Equatable {
    var id = UUID()
    var point: DeskPoint
    var stage: Int
}
struct DeskComposition: Codable, Equatable {
    var tree = DeskPoint(x: 0.19, y: 0.04)
    var scale: Double = 1
    var ornaments: [Ornament] = []
    var garlands: [Garland] = []
    var snowmen: [SnowFigure] = []
    static func festive() -> Self {
        var c = Self()
        c.ornaments = [
            Ornament(point: TreeGeometry.starPoint, color: .gold, star: true),
            Ornament(point: DeskPoint(x: 0.42,y: 0.71), color: .ruby),
            Ornament(point: DeskPoint(x: 0.63,y: 0.57), color: .gold),
            Ornament(point: DeskPoint(x: 0.30,y: 0.38), color: .ruby),
            Ornament(point: DeskPoint(x: 0.71,y: 0.24), color: .ruby),
            Ornament(point: DeskPoint(x: 0.47,y: 0.18), color: .gold)
        ]
        for (height, lower, upper) in [(0.66, 0.35, 0.65),(0.43, 0.22, 0.78),(0.22, 0.12, 0.88)] {
            let points = (0...20).map { i in
                let t = Double(i)/20
                return DeskPoint(x: lower+(upper-lower)*t, y: height-0.045*sin(t*Double.pi))
            }
            c.garlands.append(Garland(points: points, color: .gold, tinsel: false))
        }
        c.sanitize()
        return c
    }
    mutating func sanitize() {
        tree = tree.bounded
        scale = min(1.5,max(0.55,scale))
        ornaments = Array(ornaments.prefix(120)).map { o in
            var item = o; item.point = item.star ? TreeGeometry.starPoint : TreeGeometry.nearestBranch(to: item.point.bounded); return item
        }
        if let latestStar=ornaments.last(where:{$0.star}) {
            ornaments.removeAll { $0.star && $0.id != latestStar.id }
        }
        garlands = Array(garlands.prefix(35)).map { g in
            var item = g; item.points = TreeGeometry.validStroke(Array(g.points.prefix(400))); return item
        }.filter { $0.points.count >= 2 }
        snowmen = Array(snowmen.prefix(10)).map { s in
            var item = s; item.point = item.point.bounded; item.stage = min(3,max(1,item.stage)); return item
        }
    }
    mutating func addOrnament(at p: DeskPoint, color: OrnamentColor, star: Bool) {
        if star {
            guard TreeGeometry.contains(p) || p.distance(to: TreeGeometry.starPoint) < 0.07 else { return }
            ornaments.removeAll { $0.star }
            if ornaments.count < 120 { ornaments.append(Ornament(point: TreeGeometry.starPoint, color: color, star: true)) }
            return
        }
        guard ornaments.count < 120, TreeGeometry.contains(p) else { return }
        ornaments.append(Ornament(point: p, color: color, star: false))
    }
    mutating func surprise() {
        let themes: [[OrnamentColor]] = [[.ruby,.gold],[.ice,.pearl],[.green,.gold,.pearl],[.ruby,.ice,.pearl]]
        let palette=themes.randomElement() ?? [.gold,.ruby]
        var fresh=Self.festive()
        fresh.ornaments=[Ornament(point:TreeGeometry.starPoint,color:palette[0],star:true)]
        for _ in 0..<18 {
            for _ in 0..<30 {
                let p=DeskPoint(x:Double.random(in:0.10...0.90),y:Double.random(in:0.13...0.85))
                if TreeGeometry.contains(p), fresh.ornaments.allSatisfy({$0.point.distance(to:p)>0.09}) {
                    fresh.addOrnament(at:p,color:palette.randomElement() ?? .gold,star:false);break
                }
            }
        }
        for i in fresh.garlands.indices {fresh.garlands[i].color=palette[i % palette.count]}
        if let g=fresh.garlands.first {
            let path=g.points.map {DeskPoint(x:$0.x,y:$0.y-0.045)}
            let valid=TreeGeometry.validStroke(path)
            if valid.count>=2 {fresh.garlands.append(Garland(points:valid,color:palette.last ?? .gold,tinsel:true))}
        }
        ornaments=fresh.ornaments;garlands=fresh.garlands
    }
    mutating func addSnow(at p: DeskPoint) {
        let p = p.bounded
        if let i = snowmen.firstIndex(where: { $0.point.distance(to: p) < 0.065 && $0.stage < 3 }) {
            snowmen[i].stage += 1
        } else if snowmen.count < 10 {
            snowmen.append(SnowFigure(point: p, stage: 1))
        }
    }
    mutating func erase(at p: DeskPoint) {
        if let nearest = ornaments.enumerated().min(by: { $0.element.point.distance(to:p) < $1.element.point.distance(to:p) }),
           nearest.element.point.distance(to:p) < 0.10 { ornaments.remove(at: nearest.offset); return }
        if let i = garlands.firstIndex(where: { $0.points.contains { $0.distance(to:p) < 0.06 } }) { garlands.remove(at:i) }
    }
}
enum LightMode: String, CaseIterable, Identifiable {
    case off = "Off", steady = "Steady", twinkle = "Twinkle"
    var id: String { rawValue }
}
enum DisplayScope: String, Codable, CaseIterable, Identifiable {
    case primary = "Main display", all = "All displays"
    var id: String { rawValue }
}
struct DisplayIdentityCandidate {
    let uuid: String?
    let legacyID: String?
    let fallback: String
}
enum DisplayRouting {
    static func keys(_ candidates: [DisplayIdentityCandidate]) -> [String] {
        let counts=Dictionary(grouping:candidates.compactMap{$0.uuid},by:{$0})
        var seen=Set<String>()
        return candidates.enumerated().map { index,candidate in
            var key:String
            if let uuid=candidate.uuid,counts[uuid]?.count == 1 {key="uuid:"+uuid}
            else {key="runtime:"+(candidate.legacyID ?? candidate.fallback)}
            if !seen.insert(key).inserted {
                key += ":slot:"+String(index)
                seen.insert(key)
            }
            return key
        }
    }
    // The first NSScreen is the OS-defined primary display, not the focused window.
    static func enabledKeys(_ ordered:[String],scope:DisplayScope) -> [String] {
        scope == .primary ? Array(ordered.prefix(1)) : ordered
    }
    static func selectedKey(_ enabled:[String],preferred:String?) -> String? {
        if let preferred,enabled.contains(preferred) {return preferred}
        return enabled.first
    }
}
struct WinterSettings: Codable {
    var snowfall = true
    var lights = true
    var lightAnimation: Bool? = nil // nil preserves the original twinkling default.
    var presents: Bool? = nil
    var wanderingReindeer: Bool? = nil
    var reindeerAboveWindows: Bool? = nil
    var festiveGreeting: Bool? = nil
    var lightingMode: LightMode { !lights ? .off : (lightAnimation == false ? .steady : .twinkle) }
    var presentsVisible: Bool { presents ?? true }
    var winterBackdrop = false
    var decorationsVisible = true
    var snowfallDensity: Double = 0.65
    var reducedMotion = false
    var displays: [String: DeskComposition] = [:]
    var displayScope: DisplayScope? = .primary
    var preferredDisplayID: String? = nil
    var displayLegacyOwners: [String:String]? = nil
    var effectiveDisplayScope: DisplayScope { displayScope ?? .all }
    // Keep old storage records; migrate a legacy ID to only one new identity.
    mutating func prepareDisplay(key:String,legacyID:String?) {
        if let legacyID, legacyID != key {
            var owners=displayLegacyOwners ?? [:]
            if owners[legacyID] == nil {
                if displays[key] == nil,let old=displays[legacyID] {displays[key]=old}
                owners[legacyID]=key
                displayLegacyOwners=owners
            }
        }
        if displays[key] == nil {displays[key] = .festive()}
    }
    static func load(from data: Data?) -> Self {
        guard let data, var value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        value.snowfallDensity = min(1,max(0,value.snowfallDensity))
        for key in Array(value.displays.keys) { value.displays[key]?.sanitize() }
        return value
    }
}
