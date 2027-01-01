import Foundation

public struct BrookNote: Codable, Equatable {
  public let observer: String
  public let time: Double
  public let guide: String?
  public var year: Int { Int(time / 4800) }
  public var story: String {
    let day = Int(time / 1200) + 1
    let lead = guide.map { "Following a tip from " + $0 + ", " } ?? ""
    return "Day \(day) · \(lead)\(observer) saw a blue dragonfly dart above the lower pool."
  }
}

extension World {
  public static let brookPoint = Point(6.20, -3.72)
  public static let brookAction = "watching dragonflies"
  public var brookNotes: [BrookNote] { observations ?? [] }

  func canWatch(_ p: Person) -> Bool {
    guard year >= 1, grownTown, season == .spring || season == .summer,
      weather.drizzle < 0.22, darter(0).activity > 0.7,
      p.life?.lastDarter?.year != year, p.activity != Self.brookAction,
      !people.contains(where: { $0.activity == Self.brookAction })
    else { return false }
    return true
  }

  public func brookContext(_ p: Person) -> String? {
    if let note = p.life?.lastDarter, note.year == year { return note.story }
    guard canWatch(p) else { return nil }
    if let tip = p.life?.brookTip, tip.year == year {
      return tip.observer + " told you about a blue dragonfly. You can go watching dragonflies by the falls."
    }
    return "It is mild enough to spend a break watching dragonflies by the falls."
  }

  func visitBrook(_ p: inout Person) -> Bool {
    guard canWatch(p), let life = p.life, life.energy > 0.32, life.appetite < 0.73 else { return false }
    let tip = life.brookTip.flatMap { $0.year == year ? $0 : nil }
    // Curious walkers and gardeners explore first. Others take a friend's
    // suggestion or choose the walk themselves through the personal planner.
    let explorer = p.name == "Elowen" || (p.name == "Rose" && life.company < 0.42)
    guard p.plan == Self.brookAction || (p.plan == nil && (explorer || tip != nil)) else { return false }
    p.plan = nil
    p.activity = Self.brookAction
    p.life?.intention = tip.map { "Looking for the dragonfly " + $0.observer + " saw" }
      ?? "Taking the path to the lower pool"
    p.wait = 26
    p.destination = Self.brookPoint
    return true
  }

  mutating func observeBrook(_ p: inout Person) {
    guard p.wait <= 22, p.life?.lastDarter?.year != year,
      p.position.distance(Self.brookPoint) < 0.01 else { return }
    let blue = darter(0)
    guard blue.activity > 0.7, blue.flight > 0.5 else { return }
    let tip = p.life?.brookTip
    let note = BrookNote(observer: p.name, time: time, guide: tip?.year == year ? tip?.observer : nil)
    p.life?.lastDarter = note
    p.life?.brookTip = nil
    p.life?.intention = "Watching the blue dragonfly land on the rushes"
    p.remember(note.story)
    observations = Array((brookNotes + [note]).suffix(25))
    log(note.story)
    record("Brook", "By the lower falls", note.story, [p.name] + [note.guide].compactMap { $0 })
  }

  func brookTalk(_ a: Person, _ b: Person) -> Conversation? {
    guard season == .spring || season == .summer else { return nil }
    for (guide, friend) in [(a,b), (b,a)] {
      guard let note = guide.life?.lastDarter, note.year == year,
        friend.life?.brookTip?.year != year, friend.life?.lastDarter?.year != year,
        friend.activity != Self.brookAction else { continue }
      let reply: String
      switch friend.name {
      case "Bram": reply = "I'll take a look when the loaves are out."
      case "Alden": reply = "I might sit there a while next time I put the tools away."
      case "Kit": reply = "I'll look for it on my way back from the pier."
      default: reply = "By the rushes? I'll have to see for myself."
      }
      return Conversation(first: guide.name, second: friend.name, started: time,
        opening: "I saw a blue dragonfly at the lower falls. Watch the pool below the rocks.",
        reply: reply, sighting: note, preferences: [])
    }
    return nil
  }
}
