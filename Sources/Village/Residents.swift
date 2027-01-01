import Foundation

/// The durable record of a personal undertaking. Unlike short-term memories,
/// these keep the names and materials even after the journal has moved on.
public struct Keepsake: Codable, Equatable {
  public let maker, recipient, material, item, place, color: String
  public let day, encounters: Int
  public var timber: Timber?
  public var story: String {
    "Day \(day) · After \(encounters) shared moments with \(recipient), \(maker) made a \(item) for them at \(place) using \(material)"
      + (timber.map { " from " + $0.origin } ?? "") + "."
  }
}

public struct Life: Codable {
  public var fireflyVisit: FireflyVisit?
  public var evening: EveningNote?
  public var lastDarter: BrookNote?
  public var brookTip: BrookNote?
  public var benchSeat: BenchSeat?
  public var lastBenchVisit: BenchVisit?
  public var conversation: Conversation?
  public var breadNotes: [String: BreadMemory]?
  public var lessons: Int?
  public var lastOuting: Passage?
  public var energy = 0.93
  public var appetite = 0.13
  public var company = 0.24
  public var practice = 0
  public var breaks = 0
  public var meals = 0
  public var lastChat = [String: Double]()
  public var made = [Keepsake]()
  public var received = [Keepsake]()
  public var promise: Keepsake?
  public var stage = 0
  public var settled = 0
  public var intention = "Finding a rhythm in the village"
  public var feeling: String {
    if energy < 0.23 { return "Sleepy" }
    if appetite > 0.77 { return "Hungry" }
    if company > 0.74 { return "Missing company" }
    if promise != nil { return "Absorbed in a project" }
    if energy > 0.7 && appetite < 0.4 { return "Well rested" }
    return "Content"
  }
}

extension Person {
  public var temperament: String {
    switch name {
    case "Alden": return "Patient and private. Finds crowds tiring and likes to fish alone."
    case "Bram":
      return "An early riser. Loves company, dislikes waste and looks after hungry neighbours."
    case "Elowen": return "Curious. Enjoys walks in gentle rain and dislikes felling trees."
    case "Kit": return "Restless and practical. Prefers a wet day outside to a long supper."
    default: return "Sociable and observant. Hates eating alone and notices neglected gardens."
    }
  }
  public var ambition: String {
    switch name {
    case "Alden": return "Carve a waterside bench for a friend"
    case "Bram": return "Build a bread cart to share the morning bake"
    case "Elowen": return "Grow a flowering arch at the orchard"
    case "Kit": return "Rig a beacon to guide friends back to the landing"
    default: return "Make a planter to welcome visitors to the lodge"
    }
  }
  var craft: (item: String, material: String, place: String) {
    switch name {
    case "Alden": return ("carved bench", "timber", "Reed Boathouse")
    case "Bram": return ("bread cart", "timber", "Lantern Workshop")
    case "Elowen": return ("flowering arch", "flowers", "Orchard Cottage")
    case "Kit": return ("harbour beacon", "glass", "Reed Boathouse")
    default: return ("welcome planter", "flowers", "Honeysuckle Lodge")
    }
  }
  public var closeFriend: String? {
    friends.keys.sorted().max { friends[$0, default: 0] < friends[$1, default: 0] }
  }
  public var nextRecipient: String? {
    let known = friends.keys.filter { friends[$0, default: 0] >= 2 }.sorted()
    func weight(_ friend: String) -> Double {
      let presents = life?.made.filter { $0.recipient == friend }.count ?? 0
      return Double(friends[friend, default: 0]) / Double(1 + 3 * presents)
    }
    return known.max { weight($0) < weight($1) }
  }
  public var carryingForFriend: String? {
    guard let life, life.stage == 2 else { return nil }
    return life.promise?.material
  }
  var social: Bool { love == "meeting" }
  public var selfPortrait: String {
    guard let life else { return temperament }
    let wish = life.promise.map { "Making a " + $0.item + " for " + $0.recipient } ?? ambition
    return [
      temperament, life.feeling + " · " + life.intention, wish,
      "Practice · " + String(life.practice) + " sessions", life.made.last?.story,
      life.received.last?.story, life.lastOuting?.story, life.lastBenchVisit?.story, life.lastDarter?.story,
    ].compactMap { $0 }.joined(separator: "\n\n")
  }
  mutating func passSecond() {
    if life == nil { life = Life() }
    if position.distance(destination) < 0.01 { life!.settled += 1 } else { life!.settled = 0 }
    let resting = activity == "resting" && position.distance(destination) < 0.01
    let eating =
      (activity == "lunch" || activity == "eating pie" || activity == "sharing supper")
      && position.distance(destination) < 0.01
    if resting {
      life!.energy = min(1, life!.energy + 0.014)
    } else {
      life!.energy = max(
        0, life!.energy - (carrying ? 0.00265 : activity == love ? 0.0005 : 0.00138))
    }
    if eating {
      life!.appetite = max(0, life!.appetite - 0.035)
    } else {
      life!.appetite = min(1, life!.appetite + 0.00222)
    }
    life!.company = min(1, life!.company + (social ? 0.005 : name == "Alden" ? 0.0015 : 0.003))
  }
}

extension World {
  public func options(for person: Person) -> [String] {
    guard person.cutting == nil else { return [] }
    var result = options + ["resting", "lunch"]
    if canPlantIrises(person) { result.append(ReedReserve.planting) }
    result += roseIdeas(person).map(\.action)
    if season == .winter { result += lampChoices(person).map(\.action) }
    if let lamp = thanksVisit(person) { result.append(lamp.thanksAction) }
    if shelfIdea(person) != nil { result.append(NestShelf.action) }
    if canWatchFireflies(person) { result.append(Self.fireflyAction) }
    if canWatch(person) { result.append(Self.brookAction) }
    if benchChoice(person) != nil { result.append(Self.benchAction) }
    if let task = millWork(for: person) { result.append(task.rawValue) }
    if let bakery, mill?.stores.isEmpty == false, bakery.count < Bakehouse.capacity {
      result += bakery.menu.map(\.request)
    }
    if person.closeFriend != nil { result.append("visiting a friend") }
    if canSow && person.job == "gardening" { result.append("sowing wildflowers") }
    if canRow(person) {
      result.append("rowing")
      if skimReason(person) != nil { result.append(Self.skimAction) }
      if let visit = returnVisit(person) { result.append(visit.returnAction) }
      if let trip = lilyOuting { result.append(trip) }
      if let action = companionAction(person) { result.append(action) }
    }
    if let action = acceptanceAction(person) { result.append(action) }
    if let trip = pennantTrip(person) {
      result.append(PennantWork.Phase.sewing.rawValue)
      if trip.mallards != nil && !trip.lilyColours.isEmpty { result.append(PennantWork.duckAction) }
    }
    if canMake(person), person.craft.material != "timber" || coppice?.stock.isEmpty != true {
      result.append("making a keepsake")
    }
    return result
  }

  // Proximity during travel is not a meeting. Both participants must remain
  // at their destinations for several seconds and be available to talk.
  mutating func updateNeedsAndFriendships() {
    for i in people.indices { people[i].passSecond() }
    finishConversations()
    if Int(time) % 5 != 0 { return }
    let here = people.indices.filter { i in
      let p = people[i]
      return (p.life?.settled ?? 0) >= 4 && p.position.distance(p.destination) < 0.01 && p.wait > 0
        && p.cutting == nil && p.pennantWork == nil && p.upstairs == nil && p.additionTask == nil && p.shelfTask == nil
        && p.slot == nil
        && p.activity != "rowing"
        && p.activity != "resting" && p.activity != "riding in the skiff"
        && p.activity != "eating pie" && p.basket == nil
    }
    var involved = Set<Int>()
    for i in here where !involved.contains(i) {
      guard
        let j = here.first(where: { j in
          j > i && !involved.contains(j) && people[i].position.distance(people[j].position) < 1
            && time - (people[i].life?.lastChat[people[j].name] ?? -90) > 72
        })
      else { continue }
      beginConversation(i, j)
      involved.insert(i)
      involved.insert(j)
      let activity = people[i].activity
      for (a, b) in [(i, j), (j, i)] {
        let neighbour = people[b].name
        people[a].friends[neighbour, default: 0] += 1
        people[a].life!.lastChat[neighbour] = time
        people[a].life!.company = 0
        people[a].remember("Spent time with " + neighbour + " during " + activity + ".")
      }
    }
  }

  func canMake(_ p: Person) -> Bool {
    guard p.cutting == nil, let life = p.life, life.stage == 0, life.practice >= 3,
      let friend = p.nextRecipient, p.friends[friend, default: 0] >= 2,
      projects.contains(where: { $0.name == p.craft.place && $0.completed != nil })
    else { return false }
    if p.name == "Alden" && people.contains(where: { $0.life?.benchSeat != nil }) { return false }
    if let prior = life.made.last { return (prior.day - 1) / 4 < year && day > prior.day + 1 }
    return true
  }

  public func craftPoint(_ p: Person) -> Point {
    let site = projects.first { $0.name == p.craft.place }?.site ?? p.position
    switch p.name {
    case "Alden": return Self.benchPoint
    case "Bram": return Point(-2.83, -0.61)
    case "Kit": return Point(8.88, 0.66)
    case "Rose": return Point(1.04, -0.9)
    default: return Point(site.x, site.z + 1.46)
    }
  }

  // A single owner holds the job until installation so that urgent work
  // can't strand a parcel in transit or assign it to another resident.
  mutating func continueCraft(_ p: inout Person) -> Bool {
    guard let promise = p.life?.promise else { return false }
    switch p.life!.stage {
    case 1:
      p.life!.stage = 2
      p.activity = "carrying " + promise.material
      let site = craftPoint(p)
      p.destination = p.name == "Alden" ? Point(site.x + 0.33, site.z + 0.30) : Point(site.x + 0.46, site.z - 0.27)
      p.wait = 1
    case 2:
      p.life!.stage = 3
      p.activity = "making a " + promise.item
      p.wait = 24
    default:
      let done = Keepsake(
        maker: p.name, recipient: promise.recipient, material: promise.material, item: promise.item,
        place: promise.place, color: promise.color, day: day, encounters: promise.encounters,
        timber: p.timber)
      p.timber = nil
      p.life!.made = Array((p.life!.made + [done]).suffix(12))
      p.life!.promise = nil
      p.life!.stage = 0
      p.remember("Finished the " + promise.item + " for " + promise.recipient + ".")
      if let other = people.firstIndex(where: { $0.name == promise.recipient }) {
        var life = people[other].life ?? Life()
        life.received = Array((life.received + [done]).suffix(12))
        people[other].life = life
        people[other].remember(p.name + " made me a " + promise.item + ".")
      }
      recordKeepsake(done)
      log(done.story)
      p.activity = "admiring the " + promise.item
      p.life!.intention = "Thinking of " + promise.recipient
      p.wait = 8
    }
    return true
  }
  mutating func personalChoice(_ p: inout Person) -> Bool {
    guard p.cutting == nil, let life = p.life else { return false }
    let rest = p.plan == "resting" || life.energy < 0.19
    let meal = p.plan == "lunch" || life.appetite > 0.84
    if answerInvitation(&p, unavailable: rest || meal) { return true }
    if !meal && takeBench(&p, tired: rest) { return true }
    if rest || meal {
      p.plan = nil
      if rest {
        p.activity = "resting"
        p.destination = gatheringSpot(
          near: Point(p.name == "Alden" ? -3.24 : 2.02, -0.52), for: p, preference: 0)
        p.life!.intention = "Taking a quiet break"
        p.life!.breaks += 1
        p.wait = 54
      } else {
        p.activity = "lunch"
        p.lunchStarted = nil
        p.lunchLoaf = nil
        let seat = people.firstIndex(where: { $0.name == p.name }) ?? 0
        p.destination = Point(-1.86 + Double(seat) * 0.46, -0.74)
        p.life!.intention = "Stopping for warm bread"
        p.life!.meals += 1
        p.wait = 24
      }
      return true
    }
    if reedReserve != nil && plantIrises(&p) { return true }
    if p.plan == ReedReserve.planting { p.plan = nil }
    if startRose(&p) { return true }
    if season == .winter && startLamp(&p) { return true }
    if inviteBack(&p) { return true }
    if startPennant(&p) { return true }
    // Another guest may have taken the sewing spot while a plan was pending.
    if p.plan == PennantWork.duckAction || p.plan == PennantWork.Phase.sewing.rawValue { p.plan = nil }
    if startShelf(&p) { return true }
    if p.plan == NestShelf.action { p.plan = nil }
    if visitFlowers(&p) { return true }
    if visitBrook(&p) { return true }
    if canMake(p) && (p.plan == "making a keepsake" || random() < 0.28),
      let name = p.nextRecipient, let other = people.first(where: { $0.name == name })
    {
      let craft = p.craft
      guard craft.material != "timber" || reserveTimber(&p) else {
        if p.plan == "making a keepsake" { p.plan = nil }
        return false
      }
      let title = p.name == "Bram" ? "bakery" : p.name == "Rose" ? "village green" : craft.place
      let promise = Keepsake(
        maker: p.name, recipient: name, material: craft.material, item: craft.item, place: title,
        color: other.coat, day: day, encounters: p.friends[name, default: 0])
      p.life!.promise = promise
      p.life!.stage = 1
      p.activity = "gathering " + craft.material
      p.life!.intention = "Making a " + craft.item + " for " + name
      p.destination = Self.depot[craft.material]!
      p.plan = nil
      p.wait = 6
      return true
    }
    if bookSkiff(&p) { return true }
    if p.plan == Self.skimAction { p.plan = nil }
    let visit = thanksVisit(p).flatMap { lamp in
      p.plan == lamp.thanksAction || (p.plan == nil && life.company > 0.32) ? lamp : nil
    }
    if visit != nil || life.company > 0.79 || p.plan == "visiting a friend" {
      let candidates = people.filter { other in
        let dist = p.position.distance(other.destination)
        if let visit { return other.name == visit.maker }
        return other.name != p.name && other.activity != "resting"
          && other.position.distance(other.destination) < 0.01 && other.wait > dist / 0.92 + 6
          && other.cutting == nil && other.upstairs == nil && other.additionTask == nil && other.shelfTask == nil
          && other.slot == nil
          && abs(other.position.z) < 0.95
      }
      if let friend = candidates.max(by: {
        p.friends[$0.name, default: 0] < p.friends[$1.name, default: 0]
      }) {
        p.destination = friend.destination
        let side = friend.position.x > 0 ? -0.55 : 0.55
        let preferred = Point(friend.position.x + side, friend.position.z)
        p.destination =
          people.contains { $0.name != p.name && $0.destination.distance(preferred) < 0.48 }
          ? Point(friend.position.x - side, friend.position.z) : preferred
        p.plan = nil
        p.activity = "visiting " + friend.name
        p.life!.intention = visit.map { "Hoping to " + $0.thanksAction } ?? "Looking for company"
        p.wait = 15
        return true
      }
    }
    if let plan = p.plan, !options.contains(plan),
      bakery?.menu.contains(where: { $0.request == plan }) != true
    {
      p.plan = nil
    }
    if p.plan == nil, life.company > 0.9 && random() < 0.40 { p.plan = "meeting" }
    return false
  }
}
