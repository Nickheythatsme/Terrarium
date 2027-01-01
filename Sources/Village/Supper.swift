import Foundation

/// One keepsake per pair. A pending design lives in the conversation until
/// the reply has been heard. Completed designs stay with the building.
public struct SupperPlate: Codable, Equatable {
  public let first, second, firstColour, secondColour, pattern: String
  public let day: Int
  public private(set) var reunions = [Int]()

  func canRenew(on today: Int) -> Bool {
    (today - 1) / 4 > ((reunions.last ?? day) - 1) / 4 && reunions.count < 5
  }

  mutating func renew(on today: Int) {
    reunions.append(today)
  }

  public func includes(_ name: String) -> Bool { name == first || name == second }
  public var story: String {
    let origin = "Day \(day) · \(first) and \(second) chose the \(pattern) design for their supper plate at Honeysuckle Lodge."
    guard !reunions.isEmpty else { return origin }
    return origin + " They added gold on " + reunions.map { "day " + String($0) }.joined(separator: ", ") + "."
  }
}

extension World {
  private func supperSite(_ a: Person, _ b: Person) -> Int? {
    guard a.activity == "sharing supper", b.activity == a.activity,
      a.position.distance(b.position) < 1,
      let index = projects.firstIndex(where: { $0.name == "Honeysuckle Lodge" && $0.completed != nil })
    else { return nil }
    let site = projects[index].site
    for p in [a, b] {
      guard p.wait > 0, p.position.distance(p.destination) < 0.01,
        abs(p.position.z - site.z - 1.32) < 0.02, abs(p.position.x - site.x) <= 1.11
      else { return nil }
    }
    return index
  }

  func supperTalk(_ a: Person, _ b: Person) -> Conversation? {
    guard let index = supperSite(a, b) else { return nil }
    let plates = projects[index].plates ?? []
    if let old = plates.first(where: { $0.includes(a.name) && $0.includes(b.name) }) {
      guard old.canRenew(on: day) else { return nil }
      var renewed = old
      renewed.renew(on: day)
      return Conversation(first: old.second, second: old.first, started: time,
        opening: "Remember our \(old.pattern) plate? That was day \(old.day).",
        reply: "Let’s put a fleck of gold on the rim.", plate: renewed, preferences: [])
    }
    // The first to arrive suggests the design.
    let (p, q) = (a.life?.settled ?? 0) >= (b.life?.settled ?? 0) ? (a, b) : (b, a)
    let idea: (String, String, String)
    switch p.name {
    case "Kit":
      idea = ("trout", "A trout on our plate, swimming round the edge?", "Leave a little room for the ripples.")
    case "Bram":
      idea = ("wheat", "How about an ear of wheat for this plate?", "Bend the stem a bit, the way the wind does.")
    case "Elowen":
      idea = ("apple", "An apple in the middle, like the ones outside?", "With one leaf still on the stalk.")
    case "Rose":
      idea = ("forget-me-not", "Could we have a forget-me-not on our plate?", "Yes. A little spot of sun in the middle.")
    default:
      idea = ("leaf", "Shall we put a leaf on our plate?", "Like the ones you carve. I'll do the rim.")
    }
    let plate = SupperPlate(first: p.name, second: q.name, firstColour: p.coat, secondColour: q.coat,
      pattern: idea.0, day: day)
    return Conversation(first: p.name, second: q.name, started: time, opening: idea.1,
      reply: idea.2, plate: plate, preferences: [])
  }

  mutating func hangPlate(_ plate: SupperPlate, _ i: Int, _ j: Int) {
    let a = people[i], b = people[j]
    guard plate.includes(a.name), plate.includes(b.name), let index = supperSite(a, b)
    else { return }
    var plates = projects[index].plates ?? []
    if let n = plates.firstIndex(where: { $0.includes(a.name) && $0.includes(b.name) }) {
      // Confirm this is the very same dish they discussed before putting it
      // back on display. A conversation may cross midnight or a save.
      guard let date = plate.reunions.last, plates[n].canRenew(on: date) else { return }
      var expected = plates[n]
      expected.renew(on: date)
      guard expected == plate else { return }
      plates.remove(at: n)
    } else if !plate.reunions.isEmpty { return }
    plates.append(plate)
    projects[index].plates = plates
    for k in [i, j] { people[k].remember(plate.story) }
    let title = plate.reunions.isEmpty ? "A plate for " : "Back at supper with "
    record("Supper", title + plate.first + " and " + plate.second, plate.story, [plate.first, plate.second])
  }

  public func supperContext(_ p: Person) -> String? {
    guard let lodge = projects.first(where: { $0.name == "Honeysuckle Lodge" && $0.completed != nil })
    else { return nil }
    let memories = (lodge.plates ?? []).filter { $0.includes(p.name) }.map(\.story)
    let diners = people.filter { $0.name != p.name && $0.activity == lodge.custom }.map(\.name)
    guard !diners.isEmpty else { return nil }
    return (memories + ["\(diners.joined(separator: " and ")) chose the lodge. You could join them by choosing sharing supper."]).joined(separator: " ")
  }
}
