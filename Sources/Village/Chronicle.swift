import Foundation

/// A snapshot of what was known at the time. Never rewrite earlier entries
/// when later events add to a pennant or a building's living history.
public struct ChronicleEntry: Codable, Equatable {
  public let day: Int
  public let time: Double
  public let kind, title, text: String
  let residents: [String]
  let milestone: Bool
}

extension World {
  public var chronicleEntries: [ChronicleEntry] { chronicle ?? [] }

  /// Older saves know the day of a dedication but not its time of day.
  /// Recover only documented events and keep their original dates.
  public mutating func resumeVisit() {
    for i in projects.indices where !projects[i].isBoathouse && projects[i].hearth == nil {
      projects[i].hearth = Hearth(existing: projects[i])
    }
    lastVisit = max(time, chronicle?.last?.time ?? 0)
    guard chronicle == nil else { return }
    chronicle = []
    for project in projects {
      if let opening = project.completed { recordOpening(project, on: opening) }
      for flag in project.pennants ?? [] {
        if let date = flag.returnTrip?.day ?? flag.raised {
          record(
            "Pond", "\(flag.maker)’s pennant", flag.story,
            [flag.maker, flag.passage.rower], milestone: true, on: date)
        }
      }
    }
    for p in people {
      for item in p.life?.made ?? [] { recordKeepsake(item, on: item.day) }
    }
    chronicle?.sort { $0.time < $1.time }
  }

  mutating func record(
    _ kind: String, _ title: String, _ text: String, _ residents: [String] = [],
    milestone: Bool = false, on date: Int? = nil
  ) {
    // A gift can arrive before the first tick, even while paused.
    let stamp = date.map { Double($0 - 1) * 1200 } ?? max(time, lastVisit?.nextUp ?? time)
    let entry = ChronicleEntry(
      day: date ?? day, time: stamp,
      kind: kind, title: title, text: text, residents: residents, milestone: milestone)
    if chronicle == nil { chronicle = [] }
    chronicle!.append(entry)
    // Founding moments have a finite upper bound (one per building, room,
    // pennant or first occurrence). Leave the rest for life in later years.
    if chronicle!.count > 96 {
      let oldest = chronicle!.firstIndex { !$0.milestone } ?? 0
      chronicle!.remove(at: oldest)
    }
  }

  mutating func recordOpening(_ site: Project, on date: Int? = nil) {
    var sentences = [String]()
    if !site.builders.isEmpty {
      sentences.append(site.builders.formatted(.list(type: .and)) + " built " + site.name + ".")
    }
    if let sign = site.commission?.sign, site.isBoathouse {
      sentences.append(sign.encounter.note + " The lintel carries a carving of \(sign.name).")
    }
    if let paint = site.commission?.savedPaint, let roof = site.commission?.paintSource,
      let load = site.deliveries?.first(where: { $0.material == "blue hull planks" })
    {
      sentences.append(
        "\(load.worker) brought the hull planks, stained with your \(paint.label) left over from \(roof)."
      )
    }
    record(
      "Building", site.name + " opens",
      sentences.isEmpty ? site.reason : sentences.joined(separator: " "),
      site.builders, milestone: true, on: date)
  }

  mutating func recordKeepsake(_ item: Keepsake, on date: Int? = nil) {
    let place = ["village green", "bakery"].contains(item.place) ? "the " + item.place : item.place
    var note = "\(item.maker) made a \(item.item) at \(place) for \(item.recipient)."
    if let wood = item.timber, let cutter = wood.cutter, let tree = wood.stool, let cut = wood.day {
      note += " \(cutter) cut the wood from hazel number \(tree + 1) on day \(cut)."
    }
    record(
      "Friendship", "A \(item.item) for \(item.recipient)", note,
      [item.maker, item.recipient], on: date)
  }

  mutating func recordReturn(_ pennant: Pennant) {
    guard let trip = pennant.returnTrip else { return }
    let old = pennant.passage
    var note = "On day \(old.day), \(old.rower) took \(pennant.maker) to the lily beds."
    if old.lilyColours.isEmpty { note += " They saw no open flowers." }
    note += " This time \(pennant.maker) took the oars and rowed \(old.rower) back."
    if let blooms = trip.lilies { note += " " + blooms }
    note += " Look for the crossed oars above \(pennant.maker)’s pennant."
    record("Pond", "A kindness returned", note, [pennant.maker, old.rower], milestone: true)
  }

  /// Keep a resident's own history distinct from the public noticeboard.
  public func recollection(for person: Person) -> String? {
    guard let note = chronicle?.last(where: { $0.residents.contains(person.name) }) else {
      return nil
    }
    return "Day \(note.day) · \(note.title). \(note.text)"
  }
}
