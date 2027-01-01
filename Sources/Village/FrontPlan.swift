/// A commission freezes the palette and pattern before any boards arrive.
public struct FrontPlan: Codable, Equatable {
  public enum Door: String, Codable, CaseIterable { case round, stable, panelled }
  public enum Window: String, Codable, CaseIterable { case oriel, diamond, arched }
  public let sponsor: String
  public let friend: String?
  public let paint, accent: String
  public let door: Door
  public let window: Window

  init(owner: Person, record: Commission, design: Design, people: [Person]) {
    sponsor = record.sponsor
    paint = owner.coat
    friend = record.friend
    accent = people.first { $0.name == record.friend }?.coat ?? "D5A65F"
    let preferred: Door
    switch owner.name {
    case "Elowen", "Rose": preferred = .stable
    case "Alden": preferred = .panelled
    default: preferred = design.eaves == .carved ? .panelled : .round
    }
    door = design.door ?? preferred
    window = design.eaves == .carved ? .diamond : design.span == .generous ? .oriel : .arched
  }
}

extension Project {
  var frontStory: String? {
    guard let plan = frontPlan else { return nil }
    var lines = ["The door paint matches \(plan.sponsor)’s coat."]
    if let friend = plan.friend { lines[0] += " The window trim picks up \(friend)’s colour." }
    if let wood = deliveries?.first(where: { $0.slot == 12 }), wood.installedAt != nil {
      lines.append("The \(plan.door.rawValue) door · \(wood.timber?.origin ?? "yard timber")")
    } else {
      lines.append("Planned · a \(plan.door.rawValue) door")
    }
    if let glass = deliveries?.first(where: { $0.slot == 13 }), glass.installedAt != nil {
      lines.append("\(glass.worker) brought the glass for the \(plan.window.rawValue) window.")
    }
    return lines.joined(separator: "\n")
  }
}
