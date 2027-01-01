import Foundation

public struct Delivery: Codable {
  public let worker: String
  public let day: Int
  public let slot: Int
  public let material: String
  public var timber: Timber? = nil
}

extension Project {
  public var isBoathouse: Bool { name == "Reed Boathouse" }
  public var supplies: [String] {
    if isBoathouse {
      return Array(repeating: "timber", count: 10) + [
        "shingles", "shingles", "timber", "glass", "rope",
        commission?.savedPaint == nil ? "timber" : "blue hull planks",
      ]
    }
    return ["stone"] + Array(repeating: "timber", count: 6) + [
      "plaster", "timber", "shingles", "shingles", "stone", "timber", "glass", "stone", "flowers",
    ]
  }
  public var work: String {
    if completed != nil { return "Open since day \(completed!)" }
    let steps =
      isBoathouse
      ? [
        "Driving piles", "Decking the landing", "Setting posts", "Raising the arcade",
        "Joining beams", "Framing the gables", "Fixing rafters", "Cladding the back",
        "Boarding the sides", "Laying battens", "Shingling west", "Shingling east",
        "Fitting shutters", "Glazing the loft", "Rigging the mooring", "Launching the skiff",
      ]
      : [
        "Laying foundations", "Raising posts", "Raising posts", "Raising posts", "Joining beams",
        "Adding lintels", "Framing walls", "Plastering", "Closing gables", "Tiling", "Tiling",
        "Building chimney", "Hanging door", "Glazing", "Laying steps", "Planting flowers",
      ]
    return steps[min(pieces, 15)]
  }
  public var history: String {
    var lines = [name, work, reason]
    if let commission {
      lines.append(commission.account)
      if let sign = commission.sign {
        let carving = pieces >= 13
          ? "The lintel bears a carving of " + sign.name + " made from the shutter offcuts."
          : commission.sponsor + " plans a carving of " + sign.name + " above the slip."
        lines.append("Day " + String(1 + Int(sign.encounter.time / 1200)) + " · "
          + sign.encounter.note + " " + carving)
      }
      if let paint = commission.savedPaint, let roof = commission.paintSource {
        if let load = deliveries?.first(where: { $0.material == "blue hull planks" }) {
          lines.append(
            "Day " + String(load.day) + " · " + load.worker
              + " brought the skiff planks. They were stained with the last of your " + paint.label
              + ", saved from the roof of " + roof + ".")
        } else {
          lines.append(
            "The last of your " + paint.label + " from the roof of " + roof
              + " is set aside for the skiff.")
        }
      } else if commission.parcel?.item == "blue pigment", !isBoathouse, completed != nil {
        lines.append("The roofers left a little pigment at the timber yard.")
      }
    }
    if let design {
      let finish = roof == "386B89" ? "blue pigment" : design.roof.rawValue
      lines.append(
        "Village design · " + design.span.rawValue + " footprint, " + finish + " roof, "
          + design.eaves.rawValue + " trim")
    }
    if let addition { lines.insert(addition.history, at: min(2, lines.count)) }
    let loads = deliveries ?? []
    if !loads.isEmpty {
      let wood = Dictionary(grouping: loads.compactMap { $0.timber }, by: { $0.origin })
      for origin in wood.keys.sorted() { lines.append("\(origin) · \(wood[origin]!.count) lengths") }
      let grouped = Dictionary(grouping: loads, by: { $0.worker })
      for person in grouped.keys.sorted() {
        let counts = Dictionary(grouping: grouped[person]!, by: { $0.material })
        lines.append(
          person + " brought "
            + counts.keys.sorted().map { "\(counts[$0]!.count) × \($0)" }.joined(separator: ", "))
      }
    } else if !builders.isEmpty {
      lines.append("Built by " + builders.joined(separator: ", "))
    }
    if let firstPassage, !(passages ?? []).contains(firstPassage) {
      lines.append("First voyage · " + firstPassage.story)
    }
    if let firstShared, !(passages ?? []).contains(firstShared) {
      lines.append("First shared voyage · " + firstShared.story)
    }
    if let sailings {
      lines.append("Skiff journeys · " + String(sailings))
      lines += (passages ?? []).reversed().map(\.story)
    }
    if let pennants, !pennants.isEmpty {
      lines.append("Landing pennants · from left to right")
      lines += pennants.map(\.story)
    }
    lines += changes ?? []
    if let visits { lines.append("\(visits) visits for " + custom) }
    return lines.joined(separator: "\n\n")
  }

  // A runner may beat the mason back. Store that delivery until its prerequisites arrive.
  mutating func receive(_ load: Delivery) {
    guard supplies.indices.contains(load.slot), load.material == supplies[load.slot],
      load.slot >= pieces,
      !(deliveries ?? []).contains(where: { $0.slot == load.slot })
    else { return }
    deliveries = (deliveries ?? []) + [load]
    if !builders.contains(load.worker) { builders.append(load.worker) }
    while deliveries!.contains(where: { $0.slot == pieces }) { pieces += 1 }
    if pieces == supplies.count { completed = load.day }
  }
}

extension World {
  public static let depot = [
    "timber": timber, "blue hull planks": timber, "stone": Point(-5, 0), "glass": Point(-1, -1),
    "lanterns": Point(8.77, -2.92), "tea set": Point(-1, -1), "rope": Point(-4, 1),
    "shingles": Point(-7, 0), "plaster": Point(-5, 0), "flowers": Point(3, -0.1),
  ]
  public func interest(_ title: String) -> String {
    [
      "Reed Boathouse": "fishing", "Orchard Cottage": "gardening",
      "Lantern Workshop": "woodworking", "Honeysuckle Lodge": "meeting",
    ][title] ?? "walking"
  }
  public func supporters(_ title: String) -> [Person] {
    let subject = interest(title)
    return people.filter { $0.job == subject || $0.love == subject }.sorted {
      let lhs = $0.outings?[subject] ?? 0
      let rhs = $1.outings?[subject] ?? 0
      return lhs == rhs ? $0.name < $1.name : lhs > rhs
    }
  }
  public func evidence(_ title: String, includeEncounter: Bool = true) -> String {
    let group = supporters(title)
    let subject = interest(title)
    let names = group.map(\.name).joined(separator: " and ")
    let count = group.reduce(0) { $0 + ($1.outings?[subject] ?? 0) }
    var result =
      count > 0
      ? "\(names) spent \(count) \(count==1 ? "session" : "sessions") \(subject) between them."
      : "\(names) share an interest in \(subject)."
    for p in group {
      if let friend = group.first(where: { (p.friends[$0.name] ?? 0) > 0 }) {
        result += " \(p.name) remembers talking with \(friend.name)."
        break
      }
    }
    if includeEncounter, title == "Reed Boathouse", let sponsor = group.first,
      let sign = fishery?.inspiration(for: sponsor.name) {
      result += " " + sign.encounter.note
    }
    return result
  }
  func priority(_ title: String) -> Double {
    let group = supporters(title)
    var total = 0.0
    for p in group {
      let sessions = Double(p.outings?[interest(title)] ?? 0)
      let ties = group.reduce(0) { $0 + (p.friends[$1.name] ?? 0) }
      total += sqrt(sessions) + 0.35 * sqrt(Double(ties))
    }
    return total / Double(max(1, group.count))
  }
  func nextSlot(_ project: Project) -> Int? {
    var taken = Set((project.deliveries ?? []).map(\.slot))
    for person in people {
      if let slot = person.slot { taken.insert(slot) }
    }
    return (project.pieces..<project.supplies.count).first { !taken.contains($0) }
  }
}

public struct Design: Codable, Equatable {
  public enum Eaves: String, Codable { case carved, flowering, lanterns }
  public enum Roof: String, Codable { case slate, moss, clay }
  public enum Span: String, Codable { case compact, generous }
  public let eaves: Eaves
  public let roof: Roof
  public let span: Span
  public init(eaves: Eaves, roof: Roof, span: Span) {
    self.eaves = eaves
    self.roof = roof
    self.span = span
  }
  public init?(tokens: [String]) {
    let clean = tokens.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    guard clean.count == 3, let e = Eaves(rawValue: clean[0]), let r = Roof(rawValue: clean[1]),
      let s = Span(rawValue: clean[2])
    else { return nil }
    self.init(eaves: e, roof: r, span: s)
  }
  public var tint: String {
    switch roof {
    case .slate: return "586575"
    case .moss: return "636545"
    case .clay: return "924733"
    }
  }
}

extension Person {
  public var taste: String {
    switch name {
    case "Kit": return "weathered slate and lights that guide a boat home"
    case "Alden": return "close rooms, intricate hand-carved timber and slate"
    case "Elowen": return "low green rooftops and trailing flowers"
    case "Bram": return "wide gathering places, clay tiles and warm lanterns"
    default: return "a spacious garden, warm colours and climbing vines"
    }
  }
}
