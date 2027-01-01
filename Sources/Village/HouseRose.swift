import Foundation

/// The dedication is fixed when the gardener sets out. Later visits cannot
/// rewrite the friendship or the reason for choosing this doorstep.
public struct HouseRose: Codable, Equatable {
  public let site, gardener, friend, ribbon: String
  public let visits, meetings, variety: Int
  public internal(set) var planted: Double
  public internal(set) var timber: Timber?
  public internal(set) var staked, trained: Double?
  public internal(set) var noticed: Int?
  public internal(set) var thanked: Int?
  public var stage: Int { trained != nil ? 3 : staked != nil ? 2 : 1 }
  public var tint: String { ["blush pink", "butter yellow", "coral red"][variety] }
  public func flowering(at time: Double) -> Bool {
    guard let trained, time >= trained + 140 else { return false }
    return (380..<2280).contains(time.truncatingRemainder(dividingBy: 4800))
  }

  public var story: String {
    func date(_ t: Double) -> String { "Day " + String(1 + Int(t / 1200)) + " · " }
    var lines = [date(planted) + "\(gardener) planted a \(tint) climbing rose at \(site) for \(friend), who had visited \(visits) times. The ribbon matches \(friend)’s coat."]
    if let staked, let timber {
      lines.append(date(staked) + "\(gardener) wove the trellis. \(timber.origin).")
    }
    if let trained { lines.append(date(trained) + "\(gardener) tied the longest shoots into a fan.") }
    if let noticed { lines.append("Day \(noticed) · \(friend) found the rose in flower.") }
    if let thanked { lines.append("Day \(thanked) · \(friend) thanked \(gardener) in person.") }
    return lines.joined(separator: "\n")
  }
}

public struct RoseWork: Codable {
  public enum Phase: String, Codable { case fetching, hauling, working }
  public let rose: HouseRose
  public let stage: Int
  public var phase: Phase
  public var site: String { rose.site }
  public var action: String {
    ["plant a rose", "weave a trellis", "train the rose"][stage - 1] + " for " + rose.friend + " at " + site
  }
}

extension Project {
  var roseSpot: Point {
    let dx = -width / 2 + 0.06
    if name == "Orchard Cottage" {
      return Point(site.x + 0.79 * dx * cos(0.12) + 1.46 * sin(0.12),
                   site.z - 0.79 * dx * sin(0.12) + 1.46 * cos(0.12))
    }
    return Point(site.x + dx, site.z + 1.72)
  }
}

extension World {
  public func roseIdeas(_ p: Person) -> [RoseWork] {
    guard p.job == "gardening", p.roseWork == nil, grownTown, rooms.count == projects.count,
      season == .spring || season == .summer else { return [] }
    var ideas = [RoseWork]()
    for b in projects where !b.isBoathouse {
      guard !people.contains(where: { $0.roseWork?.site == b.name }) else { continue }
      if let rose = b.rose {
        guard rose.gardener == p.name, rose.stage < 3,
          time - (rose.staked ?? rose.planted) >= 360,
          rose.stage == 2 || coppice?.stock.isEmpty == false else { continue }
        ideas.append(RoseWork(rose: rose, stage: rose.stage + 1, phase: rose.stage == 2 ? .working : .fetching))
        continue
      }
      for q in people where q.name != p.name {
        let visits = b.regulars?[q.name] ?? 0
        let meetings = p.friends[q.name] ?? 0
        guard visits >= 3, meetings >= 2 else { continue }
        let variety = q.love == "fishing" ? 0 : q.love == "meeting" ? 2 : 1
        let rose = HouseRose(site: b.name, gardener: p.name, friend: q.name, ribbon: q.coat,
          visits: visits, meetings: meetings, variety: variety, planted: time)
        ideas.append(RoseWork(rose: rose, stage: 1, phase: .fetching))
      }
    }
    func score(_ idea: RoseWork) -> Int {
      let repeatGift = projects.contains { $0.rose?.friend == idea.rose.friend }
      return idea.stage * 1000 + min(200, idea.rose.visits) + min(150, idea.rose.meetings) - (repeatGift ? 400 : 0)
    }
    return Array(ideas.sorted { score($0) > score($1) }.prefix(3))
  }

  mutating func startRose(_ p: inout Person) -> Bool {
    guard p.job == "gardening", p.timber == nil, p.life?.promise == nil else { return false }
    let ideas = roseIdeas(p)
    let request = p.plan
    if let request, ["plant a rose ", "weave a trellis ", "train the rose "].contains(where: request.hasPrefix) {
      p.plan = nil
    }
    guard let work = ideas.first(where: { request == nil || $0.action == request }),
      let b = projects.first(where: { $0.name == work.site }) else { return false }
    if work.stage == 2 && !reserveTimber(&p) { return false }
    p.roseWork = work
    p.life?.intention = "I want to " + work.action + "."
    p.activity = ["collecting a rose", "collecting trellis wood", "training a climbing rose"][work.stage - 1]
    p.destination = work.stage == 3 ? b.roseSpot : work.stage == 2 ? Self.timber : Self.depot["flowers"]!
    p.wait = work.stage == 3 ? 16 : 5
    return true
  }

  mutating func tendRose(_ p: inout Person, work: RoseWork) {
    guard let i = projects.firstIndex(where: { $0.name == work.site }),
      (projects[i].rose?.stage ?? 0) == work.stage - 1 else {
      returnTimber(&p)
      p.roseWork = nil
      p.carrying = false
      p.load = nil
      p.activity = "walking"
      return
    }
    switch work.phase {
    case .fetching:
      p.carrying = true
      p.load = work.stage == 1 ? "rose cutting" : "hazel"
      p.destination = projects[i].roseSpot
      p.activity = work.stage == 1 ? "bringing a potted rose" : "bringing trellis wood"
      p.wait = 1
      p.roseWork?.phase = .hauling
    case .hauling:
      p.load = nil
      p.carrying = false
      p.activity = work.stage == 1 ? "planting a climbing rose" : "weaving a trellis"
      p.wait = 14
      p.roseWork?.phase = .working
    case .working:
      var rose = work.rose
      if work.stage == 1 { rose.planted = time }
      if work.stage == 2 {
        rose.staked = time
        rose.timber = p.timber
        p.timber = nil
      }
      if work.stage == 3 { rose.trained = time }
      projects[i].rose = rose
      p.roseWork = nil
      p.activity = "checking the rose"
      p.wait = 4
      let line = String(rose.story.split(separator: "\n").last!)
      p.remember(line)
      record("Garden", ["A rose for ", "A trellis for ", "Training the rose for "][work.stage - 1] + rose.friend,
        rose.story, [rose.gardener, rose.friend])
    }
  }

  func roseTalk(_ a: Person, _ b: Person) -> Conversation? {
    for house in projects {
      guard let rose = house.rose, rose.noticed != nil, rose.thanked == nil,
        (rose.friend == a.name && rose.gardener == b.name) ||
        (rose.friend == b.name && rose.gardener == a.name) else { continue }
      let words: String
      switch house.name {
      case "Orchard Cottage": words = "I saw the ribbon on my way to the saplings."
      case "Lantern Workshop": words = "I found my ribbon by the workshop door."
      default: words = "I saw it when I went to supper."
      }
      return Conversation(first: rose.friend, second: rose.gardener, started: time,
        opening: "Thank you for the rose. " + words,
        reply: "You’re often at \(house.name). I wanted you to see it open.",
        roseSite: house.name, preferences: [])
    }
    return nil
  }

  mutating func thankGardener(_ chat: Conversation, _ i: Int, _ j: Int) {
    guard let index = projects.firstIndex(where: { $0.name == chat.roseSite }),
      var rose = projects[index].rose, rose.noticed != nil, rose.thanked == nil,
      rose.friend == chat.first, rose.gardener == chat.second,
      people[i].position.distance(people[j].position) < 1 else { return }
    rose.thanked = day
    projects[index].rose = rose
    for k in [i,j] { people[k].remember(rose.story) }
    record("Garden", "The rose at " + rose.site,
      chat.first + " said, “" + chat.opening + "”\n" + chat.second + " replied, “" + chat.reply + "”",
      [chat.first, chat.second])
  }

  mutating func noticeRose(_ p: inout Person, at index: Int) {
    guard var rose = projects[index].rose, rose.noticed == nil, rose.friend == p.name,
      rose.flowering(at: time), p.position.distance(projects[index].site) < 2.1 else { return }
    rose.noticed = day
    projects[index].rose = rose
    let note = "I recognized my ribbon at \(rose.site). \(rose.gardener) grew a \(rose.tint) rose for me."
    p.remember(note)
    record("Garden", "\(p.name) found the rose", note, [p.name, rose.gardener])
  }
}
