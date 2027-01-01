import Foundation

public struct Fire: Codable, Equatable {
  public let keeper: String
  public let day: Int
  public let lit: Double
  public let fuel: String
  public let weather: String
  public var guest: String?

  public var story: String {
    var words = "Day \(day) · \(keeper) lit the fire with \(fuel)."
    if weather == "Snowfall" { words += " Snow was falling." }
    if weather == "Passing rain" { words += " Rain tapped the roof." }
    if let guest { words += " \(guest) came to warm up." }
    return words
  }
}

public struct Hearth: Codable {
  public enum Style: String, CaseIterable, Codable {
    case beehive, twin, cowl, original
    public var detail: String {
      switch self {
      case .original: return "the original clay pot"
      case .beehive: return "a beehive pot to keep birds out"
      case .twin: return "twin pots for the cooking and warming fires"
      case .cowl: return "a hooded pot to keep rain out"
      }
    }
  }
  public var inherited: Bool { style == .original }
  public let style: Style
  public let accent: String
  public let brief: String
  public private(set) var firstFire: Fire?
  public private(set) var latest: Fire?
  public private(set) var shared: Fire?
  public private(set) var fires = 0

  init(existing: Project) {
    style = .original
    accent = existing.frontPlan?.accent ?? "AE5539"
    brief = "The original clay pot still crowns the stack."
  }

  init(_ title: String, _ commission: Commission, _ design: Design, _ front: FrontPlan) {
    let requested = (design.chimney == .original ? nil : design.chimney) ?? (title == "Honeysuckle Lodge" ? .twin :
      title == "Orchard Cottage" ? .beehive : .cowl)
    // The paired flues need the broad fireplace of the larger floor plan.
    style = requested == .twin && design.span == .compact ? .cowl : requested
    accent = front.accent
    let author = design.chimney == nil ? commission.sponsor : "The council"
    brief = requested == style ? "\(author) chose \(style.detail)." :
      "The twin flues would crowd this small room. The plans call for one rain hood."
  }

  public func heat(at time: Double) -> Double {
    guard let latest else { return 0 }
    let age = time - latest.lit
    guard age > 0 && age < 240 else { return 0 }
    let f = min(1, age / 9, (240 - age) / 130)
    return f * f * (3 - 2 * f)
  }

  mutating func light(_ fire: Fire) {
    if firstFire == nil { firstFire = fire }
    latest = fire
    fires += 1
  }

  mutating func welcome(_ name: String) {
    latest?.guest = name
    if firstFire?.lit == latest?.lit { firstFire = latest }
    if shared == nil { shared = latest }
  }
}

extension Project {
  public var hearthStory: String? {
    guard let hearth else { return nil }
    var lines = [hearth.brief]
    if let stone = deliveries?.first(where: { $0.slot == 11 }), let mason = stone.installedBy {
      lines.append("\(stone.worker) brought the stone. \(mason) built the stack.")
    }
    if let first = hearth.firstFire {
      lines.append(first.story)
      if let shared = hearth.shared, shared.lit != first.lit { lines.append(shared.story) }
      if let last = hearth.latest, last.lit != first.lit && last.lit != hearth.shared?.lit {
        lines.append(last.story)
      }
      lines.append("Fires lit · \(hearth.fires)")
    }
    return lines.joined(separator: "\n")
  }
}

extension World {
  public static let woodRack = Point(-2.37, -0.49)

  // A neighbour passing the bakery on the way to a cold house can spare
  // a pair of hands. Claim just one bundle for that destination.
  mutating func takeKindling(_ p: inout Person) {
    guard p.kindling == nil, p.basket == nil, p.load == nil, !p.carrying,
      abs(p.position.z) < 0.22, let target = projects.first(where: { $0.custom == p.activity }),
      target.completed != nil, let stove = target.hearth,
      stove.inherited || stove.firstFire != nil,
      time - (stove.latest?.lit ?? -240) >= 240,
      season == .winter || weather.drizzle > 0.22,
      !people.contains(where: { $0.activity == p.activity && $0.kindling != nil }) else { return }
    p.kindling = orchard!.prunings!.removeFirst()
    p.life?.intention = "Bringing apple wood to " + target.name
  }

  public var warmRooms: String {
    projects.compactMap { site in
      guard let stove = site.hearth, let last = stove.latest, stove.heat(at: time) > 0.24 else { return nil }
      return "\(last.keeper) lit a fire at \(site.name). To warm up there choose \(site.custom)."
    }.joined(separator: " ")
  }

  // Observe actual arrivals. A plan, an unfinished load or a passer-by
  // is insufficient to start a fire or share a memory.
  mutating func visitHearths() {
    for index in projects.indices {
      let site = projects[index]
      guard var stove = site.hearth, site.completed != nil, site.pieces >= 16 else { continue }
      for i in people.indices {
        let visitor = people[i]
        guard visitor.activity == site.custom, visitor.wait > 0, (visitor.life?.settled ?? 0) >= 3,
          visitor.position.distance(visitor.destination) < 0.01,
          abs(visitor.position.z - site.site.z - 1.32) < 0.02,
          abs(visitor.position.x - site.site.x) <= 1.11 else { continue }
        if let last = stove.latest, time - last.lit < 240 {
          guard last.keeper != visitor.name, last.guest == nil, stove.heat(at: time) > 0.24 else { continue }
          let first = stove.shared == nil
          stove.welcome(visitor.name)
          people[i].remember("Warmed up at \(site.name) by the fire \(last.keeper) lit.")
          if first {
            record("Hearth", "A warm welcome at " + site.name, stove.latest!.story,
              [last.keeper, visitor.name])
          }
        } else {
          let fuel: String
          if stove.firstFire == nil && !stove.inherited {
            guard let wood = site.deliveries?.first(where: { $0.slot == 12 && $0.installedAt != nil }) else { continue }
            fuel = "offcuts from the \(site.frontPlan?.door.rawValue ?? "front") door (\(wood.timber?.origin ?? "yard timber"))"
          } else {
            guard let bundle = visitor.kindling else { continue }
            fuel = bundle
            people[i].kindling = nil
          }
          let fire = Fire(keeper: visitor.name, day: day, lit: time, fuel: fuel, weather: weather.description)
          stove.light(fire)
          people[i].remember("Lit a fire at \(site.name) with \(fuel).")
          if stove.fires == 1 {
            record("Hearth", (stove.inherited ? "A fire at " : "First fire at ") + site.name, fire.story, [visitor.name])
          }
          log("\(visitor.name) lit the fire at \(site.name).")
        }
        projects[index].hearth = stove
      }
    }
  }
}
