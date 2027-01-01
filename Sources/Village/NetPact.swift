import Foundation

/// A conversation, not a command. Preserve what the two fishers knew
/// before the council sat, even if a different trout is later carved.
public struct NetPact: Codable, Equatable {
  public let first, second, firstColour, secondColour: String
  public let day: Int
  public let sign: TroutSign
  public let opening, reply: String
  public let paint: Parcel?
  public let roof: String?
  public internal(set) var displaced: String?
  public internal(set) var paintDecisive: Bool?
  public internal(set) var deferred = [String]()

  public var exchange: String {
    "\(first) asked, “\(opening)”\n\(second) replied, “\(reply)”"
  }
  public var story: String {
    exchange + vote
  }
  var vote: String {
    var text = ""
    if let paint, let roof {
      text += "\nThey remembered the \(paint.label) you gave for \(roof)."
    }
    if !deferred.isEmpty {
      text += "\nThey waited while the village built " + deferred.formatted(.list(type: .and)) + "."
    }
    if let displaced {
      text += "\nTheir pledge put Reed Boathouse ahead of \(displaced)."
      if paintDecisive == true { text += " The leftover paint made the difference." }
    }
    return text
  }
}

extension World {
  func netTalk(_ a: Person, _ b: Person) -> Conversation? {
    guard pendingNet == nil, reedReserve == nil, !projects.contains(where: { $0.isBoathouse }),
      a.activity == "fishing", b.activity == "fishing", a.friends[b.name, default: 0] > 0,
      [a, b].allSatisfy({ $0.job == "fishing" || $0.love == "fishing" }),
      time + Conversation.duration < nextCouncil || projects.last?.completed == nil && !projects.isEmpty
    else { return nil }
    let pair = [a, b].compactMap { p in fishery?.inspiration(for: p.name) }
    guard let sign = pair.max(by: { $0.encounter.time < $1.encounter.time }) else { return nil }
    let (p, q) = sign.encounter.angler == a.name ? (a, b) : (b, a)
    let prior = projects.first { $0.completed != nil && $0.commission?.parcel?.item == "blue pigment" }
    let opening = "I met \(sign.name) here. Shall we ask for a place to dry the nets?"
    let reply = prior == nil ? "A boathouse. I’ll help you hang them on the west wall." :
      "Let’s ask for a boathouse. There’s blue left for a skiff."
    let pact = NetPact(first: p.name, second: q.name, firstColour: p.coat, secondColour: q.coat,
      day: day, sign: sign, opening: opening, reply: reply,
      paint: prior?.commission?.parcel, roof: prior?.name)
    return Conversation(first: p.name, second: q.name, started: time, opening: opening, reply: reply,
      net: pact, preferences: [])
  }

  mutating func pledgeNet(_ pact: NetPact, _ i: Int, _ j: Int) {
    guard pendingNet == nil, available.contains("Reed Boathouse"),
      people[i].position.distance(people[j].position) < 1,
      people[i].activity == "fishing", people[j].activity == "fishing" else { return }
    pendingNet = pact
    for k in [i, j] { people[k].remember(pact.exchange) }
    record("Pond", "Two voices at the pier", pact.story, [pact.first, pact.second])
    log("\(pact.first) and \(pact.second) asked the council for a boathouse.")
  }

  // A joint pledge counts for one additional fishing session per supporter.
  // Paint already set aside for a skiff saves another session of preparation.
  func priorityWithPledges(_ title: String, countPaint: Bool = true) -> Double {
    guard title == "Reed Boathouse", let pact = pendingNet else { return priority(title) }
    let credit = !countPaint || pact.paint == nil ? 1.0 : 2.0
    let group = supporters(title)
    return priority(title) + group.reduce(0.0) { total, p in
      guard p.name == pact.first || p.name == pact.second else { return total }
      let outings = Double(p.outings?["fishing"] ?? 0)
      return total + sqrt(outings + credit) - sqrt(outings)
    } / Double(max(1, group.count))
  }
}

extension Project {
  public var netStory: String? {
    guard let pact = netPact else { return nil }
    guard pieces >= 15, let rope = deliveries?.first(where: { $0.slot == 14 }),
      rope.installedAt != nil, let maker = rope.installedBy
    else { return pact.story + "\nThey plan to hang their net under the west eaves." }
    return pact.story + "\n" + pact.installation(rope.worker, maker)
  }
}

extension NetPact {
  func installation(_ carrier: String, _ maker: String) -> String {
    let work = carrier == maker ? "\(maker) brought the rope and hung the net." :
      "\(carrier) brought the rope. \(maker) hung the net."
    return work + " The patches match the coats of \(first) and \(second)."
  }
}
