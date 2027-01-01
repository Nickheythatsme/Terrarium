import Foundation

/// A resident proposes a use for a previously occupied building. Snapshot
/// visits now so the explanation never changes as people keep visiting.
public struct Petition: Codable, Equatable {
  public let site, author: String
  public let day, visits, wetVisits: Int
  public let friend: String?
  public let meetings: Int
  public let submitted: Double
  public var choices: [Room] { Room.allCases.filter { $0.site == site } }
  public var caseForChange: String {
    var text = "Day \(day) · \(author) asked for more room after \(visits) visits to \(site)."
    if wetVisits > 0 { text += " \(wetVisits) ended in rain or snow." }
    if let friend { text += " \(author) and \(friend) had shared \(meetings) moments by then." }
    return text
  }
}

public enum Room: String, Codable, CaseIterable {
  case watch = "lantern lookout"
  case sail = "sail loft"
  case seed = "seed library"
  case glass = "winter garden"
  case carving = "carving gallery"
  case lights = "lamp studio"
  case tea = "tea veranda"
  case reading = "reading room"
  public var site: String {
    switch self {
    case .watch, .sail: return "Reed Boathouse"
    case .seed, .glass: return "Orchard Cottage"
    case .carving, .lights: return "Lantern Workshop"
    case .tea, .reading: return "Honeysuckle Lodge"
    }
  }
  public var pastime: String {
    switch self {
    case .watch: return "watching the pond"
    case .sail: return "stitching sails"
    case .seed: return "sorting seeds"
    case .glass: return "raising cuttings"
    case .carving: return "carving toys"
    case .lights: return "painting lamps"
    case .tea: return "taking tea"
    case .reading: return "reading by the window"
    }
  }
  public var glazed: Bool { [Room.sail, .glass, .lights, .reading].contains(self) }
  public var furnishing: String {
    switch self {
    case .watch, .lights: return "lanterns"
    case .glass, .seed: return "flowers"
    case .carving, .reading: return "timber"
    case .tea: return "tea set"
    case .sail: return "rope"
    }
  }
}

public struct Addition: Codable {
  public let petition: Petition
  public let room: Room
  public let design: Design
  public let modelChoice: Bool
  public let width: Double
  public var loads = [Delivery]()
  public var finished: Int?
  public var users = [String: Int]()
  public var firstUse: String?
  public var supplies: [String] {
    ["timber", "timber", "timber", "shingles"] + (room.glazed ? ["glass"] : []) + [
      "rope", room.furnishing,
    ]
  }
  public var steps: [String] {
    ["Bolting the floor beams", "Laying the deck", "Raising the gable", "Tiling the roof"]
      + (room.glazed ? ["Glazing the bays"] : []) + ["Fitting the ladder", "Furnishing the room"]
  }
  public var progress: String {
    guard let finished else { return steps[loads.count] + " · \(loads.count)/\(supplies.count)" }
    return "Open since day \(finished) · \(users.values.reduce(0,+)) visits"
  }
  public var history: String {
    var lines = [
      room.rawValue.capitalized + " · " + progress, petition.caseForChange,
      petition.author + " chose a " + design.span.rawValue + " " + room.rawValue + " for "
        + room.pastime + ", with " + design.roof.rawValue + " tiles and " + design.eaves.rawValue
        + " trim.",
    ]
    if let firstUse { lines.append(firstUse) }
    lines += loads.map { load in
      let source = load.timber.map { " from " + $0.origin } ?? ""
      return "Day \(load.day) · \(load.worker) brought \(load.material)\(source) · "
        + steps[load.slot]
    }
    return lines.joined(separator: "\n")
  }
}

public struct AdditionTask: Codable {
  public enum Phase: String, Codable { case fetching, hauling, installing }
  public let site: String
  public let slot: Int
  public var phase: Phase
}

public struct Upstairs: Codable {
  public let site: String
  public let duration: Double
  public var entered: Double?
  public func ascent(at time: Double) -> Double {
    guard let entered else { return 0 }
    return max(0, min(1, min(time - entered, duration - (time - entered)) / 4))
  }
}

extension Project {
  public var ladderOffset: Double {
    isBoathouse ? width * 0.41 : (addition?.width ?? 1.45) / 2 - 0.18
  }
  public var ladder: Point {
    // Orchard Cottage is smaller and turned slightly toward the mill.
    let dx = ladderOffset
    if name == "Orchard Cottage" {
      return Point(
        site.x + dx * 0.79 * cos(0.12) + 1.99 * 0.84 * sin(0.12),
        site.z - dx * 0.79 * sin(0.12) + 1.99 * 0.84 * cos(0.12))
    }
    // East lane adds its own bend on screen. Keep the jetty side clear.
    return Point(site.x + dx, site.z + (isBoathouse ? 1.53 : 1.99))
  }
}

extension World {
  public var rooms: [String] {
    projects.compactMap { $0.addition?.finished == nil ? nil : $0.addition?.room.pastime }
  }
  public var renovation: Project? {
    projects.first { $0.addition != nil && $0.addition?.finished == nil }
  }

  mutating func discussAdditions() {
    guard grownTown, year >= 1 else { return }
    if let request = petition {
      if time - request.submitted >= 96,
        let author = people.first(where: { $0.name == request.author })
      {
        let enclosed =
          request.wetVisits * 4 >= request.visits || author.name == "Alden"
          || author.name == "Elowen"
        let room = request.choices.first { $0.glazed == enclosed } ?? request.choices[0]
        let trim: Design.Eaves =
          author.job == "gardening" ? .flowering : author.name == "Alden" ? .carved : .lanterns
        let material: Design.Roof =
          author.job == "gardening" ? .moss : author.name == "Bram" ? .clay : .slate
        let span: Design.Span =
          author.name == "Bram" || author.name == "Rose" || request.meetings >= 12
          ? .generous : .compact
        _ = accept(
          request, room: room, design: Design(eaves: trim, roof: material, span: span),
          fromModel: false)
      }
      return
    }
    guard time >= (nextAddition ?? 4800), renovation == nil else { return }
    var best: Petition?
    var priority = 0
    for project in projects where project.addition == nil {
      for person in people {
        let visits = project.regulars?[person.name] ?? 0
        guard visits >= 3 else { continue }
        let wet = project.wetVisits?[person.name] ?? 0
        let friend = people.filter {
          $0.name != person.name && (project.regulars?[$0.name] ?? 0) > 0
            && person.friends[$0.name, default: 0] > 0
        }.max { person.friends[$0.name, default: 0] < person.friends[$1.name, default: 0] }
        let meetings = friend.map { person.friends[$0.name, default: 0] } ?? 0
        let weight =
          visits + wet + min(8, meetings) + (person.job == interest(project.name) ? 4 : 0)
        guard weight > priority else { continue }
        priority = weight
        best = Petition(
          site: project.name, author: person.name, day: day, visits: visits, wetVisits: wet,
          friend: friend?.name, meetings: meetings, submitted: time)
      }
    }
    if let best {
      petition = best
      log(best.author + " is drawing plans for " + best.site + ".")
    }
  }

  @discardableResult public mutating func accept(
    _ brief: Petition, room: Room, design: Design, fromModel: Bool
  ) -> Bool {
    guard brief == petition, brief.choices.contains(room),
      let i = projects.firstIndex(where: {
        $0.name == brief.site && $0.completed != nil && $0.addition == nil
      }), let owner = people.firstIndex(where: { $0.name == brief.author })
    else { return false }
    let width = min(projects[i].width - 0.32, design.span == .generous ? 2.1 : 1.51)
    projects[i].addition = Addition(
      petition: brief, room: room, design: design, modelChoice: fromModel, width: width)
    people[owner].remember("I drew the plans for the " + room.rawValue + " at " + brief.site + ".")
    log(brief.author + " designed a " + room.rawValue + " for " + brief.site + ".")
    petition = nil
    return true
  }

  mutating func helpBuild(_ p: inout Person) -> Bool {
    guard p.cutting == nil, let project = renovation, let job = project.addition,
      !people.contains(where: { $0.additionTask != nil }), p.plan == nil,
      p.name == job.petition.author || p.name == job.petition.friend || p.job == "woodworking"
        || p.love == "woodworking"
    else { return false }
    let n = job.loads.count
    let material = job.supplies[n]
    guard material != "timber" || reserveTimber(&p) else { return false }
    p.additionTask = AdditionTask(site: project.name, slot: n, phase: .fetching)
    p.destination = Self.depot[material] ?? Self.timber
    p.wait = 4
    p.activity = "collecting " + material
    p.life?.intention = "Helping build the " + job.room.rawValue
    return true
  }

  // Installation follows delivery. A save during any phase retains the
  // worker's reservation until that particular joint is complete.
  mutating func advanceAddition(_ p: inout Person) {
    guard let task = p.additionTask, let i = projects.firstIndex(where: { $0.name == task.site }),
      var job = projects[i].addition, job.finished == nil, job.loads.count == task.slot
    else {
      returnTimber(&p)
      p.additionTask = nil
      p.carrying = false
      p.load = nil
      return
    }
    let material = job.supplies[task.slot]
    switch task.phase {
    case .fetching:
      p.additionTask?.phase = .hauling
      p.carrying = true
      p.load = material
      p.destination = projects[i].ladder
      p.wait = 2
      p.activity = "hauling " + material
    case .hauling:
      p.additionTask?.phase = .installing
      p.carrying = false
      p.load = nil
      p.activity = job.steps[task.slot].lowercased()
      p.wait = 13
    case .installing:
      job.loads.append(
        Delivery(worker: p.name, day: day, slot: task.slot, material: material, timber: p.timber))
      p.timber = nil
      p.remember(
        "Helped with " + job.room.rawValue + " · " + job.steps[task.slot].lowercased() + ".")
      if job.loads.count == job.supplies.count {
        job.finished = day
        record("Building", "Upstairs at " + job.petition.site, job.petition.author + " chose a " + job.room.rawValue + " for " + job.room.pastime + ". " + p.name + " finished furnishing it.", [job.petition.author, p.name], milestone: true)
        nextAddition = time + 840
        log("The " + job.room.rawValue + " is ready for " + job.room.pastime + ".")
      }
      projects[i].addition = job
      p.additionTask = nil
      p.life?.practice += 1
      p.activity = "putting tools away"
      p.wait = 4
    }
  }

  mutating func visitRoom(_ p: inout Person) -> Bool {
    guard p.cutting == nil else { return false }
    let open = projects.filter { site in
      site.addition?.finished != nil && !people.contains { $0.upstairs?.site == site.name }
    }
    guard !open.isEmpty else { return false }
    var choice = open.first { $0.addition?.room.pastime == p.plan }
    if p.plan == nil, random() < 0.21 {
      choice = open.max { a, b in
        func value(_ site: Project) -> Int {
          let room = site.addition!
          return (room.petition.author == p.name ? 6 : 0) + (room.petition.friend == p.name ? 3 : 0)
            + (room.room.glazed && weather.drizzle > 0.15 ? 4 : 0)
            - min(8, room.users[p.name, default: 0])
        }
        return value(a) < value(b)
      }
    }
    guard let site = choice, let room = site.addition else { return false }
    p.upstairs = Upstairs(site: site.name, duration: 36)
    p.destination = site.ladder
    p.activity = "heading to the " + room.room.rawValue
    p.plan = nil
    p.wait = 0
    return true
  }

  mutating func useRoom(_ p: inout Person) {
    guard let stay = p.upstairs, let i = projects.firstIndex(where: { $0.name == stay.site }),
      var room = projects[i].addition
    else {
      p.upstairs = nil
      return
    }
    if stay.entered == nil {
      p.upstairs?.entered = time
      p.activity = room.room.pastime
      p.life?.intention = "Visiting the " + room.room.rawValue
      p.wait = stay.duration
      return
    }
    room.users[p.name, default: 0] += 1
    if room.firstUse == nil {
      room.firstUse = "Day \(day) · \(p.name) was first to spend time \(room.room.pastime)."
      log(room.firstUse!)
    }
    if room.room == .tea {
      let before = p.life?.appetite ?? 1
      p.life?.appetite = max(0, before - 0.42)
    }
    if room.room == .reading {
      let before = p.life?.energy ?? 0
      p.life?.energy = min(1, before + 0.38)
    }
    if room.room == .glass || room.room == .seed,
      let tree = orchard?.trees.indices.min(by: {
        orchard!.trees[$0].watered < orchard!.trees[$1].watered
      })
    {
      orchard!.trees[tree].watered += 1
    }
    if room.users[p.name] == 1 {
      p.remember("My first time " + room.room.pastime + " at " + stay.site + ".")
    }
    projects[i].addition = room
    p.upstairs = nil
    p.activity = "leaving the " + room.room.rawValue
    p.wait = 1
  }
}
