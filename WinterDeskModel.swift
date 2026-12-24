import Foundation

enum DeskMode: String, CaseIterable, Identifiable {
    case atmosphere = "Atmosphere", decorate = "Decorate", play = "Play"
    var id: String { rawValue }
}
enum DeskTool: String, CaseIterable, Identifiable {
    case ornament = "Ornament", lights = "Lights", tinsel = "Tinsel", star = "Star"
    case moveTree = "Move tree", erase = "Erase", snowman = "Snowman", snowball = "Snowball"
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
            Ornament(point: DeskPoint(x: 0.50,y: 0.91), color: .gold, star: true),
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
        return c
    }
    mutating func sanitize() {
        tree = tree.bounded
        scale = min(1.5,max(0.55,scale))
        ornaments = Array(ornaments.prefix(120)).map { o in
            var item = o; item.point = item.point.bounded; return item
        }
        garlands = Array(garlands.prefix(35)).map { g in
            var item = g; item.points = Array(g.points.prefix(400)).map { $0.bounded }; return item
        }.filter { $0.points.count >= 2 }
        snowmen = Array(snowmen.prefix(10)).map { s in
            var item = s; item.point = item.point.bounded; item.stage = min(3,max(1,item.stage)); return item
        }
    }
    mutating func addOrnament(at p: DeskPoint, color: OrnamentColor, star: Bool) {
        guard ornaments.count < 120, (0...1).contains(p.x), (0...1).contains(p.y) else { return }
        ornaments.append(Ornament(point: p, color: color, star: star))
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
struct WinterSettings: Codable {
    var snowfall = true
    var lights = true
    var winterBackdrop = false
    var decorationsVisible = true
    var snowfallDensity: Double = 0.65
    var reducedMotion = false
    var displays: [String: DeskComposition] = [:]
    static func load(from data: Data?) -> Self {
        guard let data, var value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        value.snowfallDensity = min(1,max(0,value.snowfallDensity))
        for key in Array(value.displays.keys) { value.displays[key]?.sanitize() }
        return value
    }
}
