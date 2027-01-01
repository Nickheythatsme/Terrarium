import Foundation

public struct Point: Codable, Equatable {
  public var x, z: Double
  public init(_ x: Double, _ z: Double) {
    self.x = x
    self.z = z
  }
  public func distance(_ p: Point) -> Double { hypot(x - p.x, z - p.z) }
}
public struct Person: Codable {
  public let name, job, love, coat: String
  public var position: Point
  public var destination: Point
  public var life: Life?
  public var route: [Point]?
  public var roseWork: RoseWork?
  public var lampWork: LampWork?
  public var shelfTask: ShelfTask?
  public var pennantWork: PennantWork?
  public var cast: FishingCast?
  public var gaitCycle: Double?
  public var bridgeStep: BridgeStep?
  public var activity = "wandering"
  public var wait = 0.0
  public var carrying = false
  public var memories = [String]()
  public var friends = [String: Int]()
  public var plan: String?
  public var lunchStarted: Bool?
  public var lunchLoaf: Loaf?
  public var recipe: Bread?
  public var cutting: Int?
  public var timber: Timber?
  public var slot: Int?
  public var additionTask: AdditionTask?
  public var upstairs: Upstairs?
  public var load: String?
  public var packet: Parcel?
  public var honey: Honey?
  public var basket: String?
  public var appleBatch: AppleBatch?
  public var kindling: String?
  public var outings: [String: Int]?
  mutating func remember(_ s: String) {
    memories = Array((memories + [s]).suffix(15))
  }
}
public struct Project: Codable {
  public var firstSkim, lastSkim: LeafRun?
  public internal(set) var bankDebate: BankDebate?
  public var netPact: NetPact?
  public var loftGlass: LoftGlass?
  public var mallards: MallardEncounter?
  public var rose: HouseRose?
  public var plates: [SupperPlate]?
  public var shelf: NestShelf?
  public var pennants: [Pennant]?
  public var firstShared: Passage?
  public var addition: Addition?
  public var regulars: [String: Int]?
  public var wetVisits: [String: Int]?
  public var name, reason, roof: String
  public var site: Point
  public var pieces = 0
  public var builders = [String]()
  public var completed: Int?
  public var visits: Int?
  public var changes: [String]?
  public var custom: String {
    switch name {
    case "Reed Boathouse": return "mending nets"
    case "Orchard Cottage": return "tending saplings"
    case "Lantern Workshop": return "making lanterns"
    default: return "sharing supper"
    }
  }
  public var hullMemory: HullMemory?
  public var firstPassage: Passage?
  public var sailings: Int?
  public var passages: [Passage]?
  public var commission: Commission?
  public var flowerRope: Bool?
  public var design: Design?
  public var hearth: Hearth?
  public var frontPlan: FrontPlan?
  public var deliveries: [Delivery]?
  public var installation: Installation?
  var queuedInstallations: [Installation]?
  public var width: Double
  public var story: String {
    reason + (changes?.last.map { " " + $0 } ?? "")
      + (builders.isEmpty ? "" : "\nBuilt by " + builders.joined(separator: ", "))
      + (completed.map { " · Day \($0)" } ?? "")
  }
}
public struct World: Codable {
  public var coppice: Coppice? = Coppice()
  public var mill: GrainMill? = GrainMill()
  public var bakery: Bakehouse? = Bakehouse()
  public var petition: Petition?
  public var nextAddition: Double?
  public static let timber = Point(-8, 0)
  public static let places = [
    "fishing": Point(-4, 4.85), "gardening": Point(3, -0.1), "baking": Point(-1, -1),
    "woodworking": timber, "walking": Point(7, 0), "meeting": Point(-2, 0),
  ]
  public var people: [Person]
  public var projects = [Project]()
  public var time = 0.0
  public var day: Int { 1 + Int(time / 1200) }
  var observations: [BrookNote]?
  var winter: WinterTradition?
  var chronicle: [ChronicleEntry]?
  public internal(set) var lastVisit: Double?
  public var journal = [String]()
  public var meadow: Meadow? = Meadow()
  public var benchVisits: [BenchVisit]?
  public internal(set) var pierTrack: PierTrack?
  public var fishery: Fishery? = Fishery()
  public var orchard: Orchard?
  public var crossing: Crossing?
  public var nextPassage: Double?
  public var parcels: [Parcel]?
  public var parcelNumber: Int?
  public var gift: String?
  public var proposedDesign: Design?
  public var proposal: String?
  public internal(set) var reedReserve: ReedReserve?
  public var pendingNet: NetPact?
  public var nextCouncil = 45.0
  // Keep the original planting layout independent of the advancing decision RNG.
  // Villages saved before this field retain their original fixed planting seed.
  public private(set) var landscapeSeed: UInt64?
  public var seed: UInt64
  public init(seed: UInt64 = .random(in: 1...UInt64.max)) {
    chronicle = []
    self.seed = seed
    landscapeSeed = seed
    people = [
      ("Alden", "woodworking", "fishing", "B65833"), ("Elowen", "gardening", "walking", "829638"),
      ("Bram", "baking", "meeting", "EAAC42"), ("Kit", "fishing", "woodworking", "477785"),
      ("Rose", "gardening", "meeting", "BB5261"),
    ].enumerated().map { i, v in
      let p = Point(Double(i * 2 - 5), 0)
      return Person(name: v.0, job: v.1, love: v.2, coat: v.3, position: p, destination: p)
    }
  }
  mutating func random() -> Double {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Double(seed >> 11) / 9_007_199_254_740_992
  }
  public mutating func log(_ s: String) {
    journal = Array((journal + ["Day \(day) · " + s]).suffix(100))
  }
  public static let titles = [
    "Reed Boathouse", "Orchard Cottage", "Lantern Workshop", "Honeysuckle Lodge",
  ]
  public var available: [String] {
    Self.titles.filter { title in (reedReserve == nil || title != "Reed Boathouse") && !projects.contains { $0.name == title } }
  }
  public var options: [String] {
    Self.places.keys.sorted() + projects.filter { $0.completed != nil }.map { $0.custom }
      + gardenChoices + rooms
  }
  mutating func finishVisit(_ p: inout Person) {
    guard let index = projects.firstIndex(where: { $0.completed != nil && $0.custom == p.activity })
    else { return }
    let count = (projects[index].visits ?? 0) + 1
    projects[index].visits = count
    noticeRose(&p, at: index)
    if projects[index].regulars == nil { projects[index].regulars = [:] }
    projects[index].regulars![p.name, default: 0] += 1
    if weather.drizzle > 0.15 || weather.snowfall > 0.15 {
      if projects[index].wetVisits == nil { projects[index].wetVisits = [:] }
      projects[index].wetVisits![p.name, default: 0] += 1
    }
    if count == 1 {
      log(
        p.name + " was the first to spend time " + p.activity + " at " + projects[index].name + ".")
    }
  }
  mutating func council() {
    guard projects.last?.completed != nil || projects.isEmpty, !available.isEmpty else { return }
    if resolveBank() { return }
    let ordinary = available.max { priority($0) < priority($1) }
    let preferred =
      available.contains("Orchard Cottage")
        && waitingParcels.contains(where: { $0.item == "apple seeds" })
      ? "Orchard Cottage" : available.max { priorityWithPledges($0) < priorityWithPledges($1) }
    let title =
      [proposal, preferred].compactMap { $0 }.first(where: available.contains) ?? available[0]
    let index = Self.titles.firstIndex(of: title)!
    let site = [Point(8, -0.86), Point(-4.37, -2.93), Point(8.77, -4.22), Point(0.66, -5.8)][index]
    let reason =
      evidence(title, includeEncounter: false) + " "
      + [
        "The landing will give fishing crews shelter for their nets.",
        "A garden plot will make room for fruit trees.",
        "The workshop will give woodworkers space for lantern frames.",
        "The lodge will give neighbours a place to share supper.",
      ][index]
    guard let owner = supporters(title).first else { return }
    let defaults: [Design] = [
      Design(eaves: owner.name == "Kit" ? .lanterns : .carved, roof: .slate, span: .compact),
      Design(eaves: .flowering, roof: .moss, span: .compact),
      Design(eaves: owner.name == "Kit" ? .lanterns : .carved, roof: .clay, span: .generous),
      Design(eaves: owner.name == "Rose" ? .flowering : .lanterns, roof: .clay, span: .generous),
    ]
    let debate = title == "Reed Boathouse" ? bankPetition.map {
      BankDebate(petition: $0, local: proposal == nil, trim: proposal == title ? proposedDesign?.eaves : nil)
    } : nil
    let design = debate?.paintDecisive == true
      ? Design(eaves: .flowering, roof: .slate, span: .compact)
      : (proposal == title ? proposedDesign : nil) ?? defaults[index]
    var pact: NetPact?
    if title == "Reed Boathouse" {
      pact = pendingNet
      if proposal == nil, ordinary != title {
        pact?.displaced = ordinary
        if pact?.paint != nil {
          let withoutPaint = available.max {
            priorityWithPledges($0, countPaint: false) < priorityWithPledges($1, countPaint: false)
          }
          pact?.paintDecisive = withoutPaint != title
        }
      }
      pendingNet = nil
    } else {
      pendingNet?.deferred.append(title)
    }
    let record = commission(title, owner: owner)
    let color = record.parcel?.item == "blue pigment" ? "386B89" : design.tint
    let width = (design.span == .generous ? 2.76 : 2.3) + random() * 0.34
    let front = index == 0 ? nil : FrontPlan(owner: owner, record: record, design: design, people: people)
    projects.append(
      Project(
        bankDebate: debate, netPact: pact, name: title,
        reason: reason,
        roof: color, site: site, commission: record,
        flowerRope: title == "Reed Boathouse" && design.eaves == .flowering ? true : nil,
        design: design,
        hearth: front.map { Hearth(title, record, design, $0) }, frontPlan: front,
        width: width))
    if let debate {
      for i in people.indices where debate.petition.gardeners.contains(people[i].name) {
        people[i].remember(debate.flowerBoxes
          ? "We lost the reed bed, but the builders made room for our cuttings above the slip."
          : "We asked for reeds beside the bridge. The council chose a landing for the fishing boats.")
      }
    }
    if let patron = people.firstIndex(where: { $0.name == record.sponsor }) {
      people[patron].remember(
        "The council chose " + title + " after " + String(record.sessions) + " of my "
          + record.interest + " sessions.")
    }
    self.record("Building", "Plans for " + title, record.account.replacingOccurrences(of: "Day \(day) · ", with: ""), [record.sponsor], milestone: true)
    log("Work begins on " + title + ". " + reason)
    distributeParcels()
    proposedDesign = nil
    proposal = nil
  }
  // Fixed time steps keep travel and construction independent of the frame rate.
  public mutating func tick(_ dt: Double) {
    if coppice == nil { coppice = Coppice() }
    if bakery == nil { bakery = Bakehouse() }
    if mill == nil { mill = GrainMill(year: year) }
    let previousSecond = Int(time)
    time += dt
    if crossing != nil { rememberMallards() }
    if projects.last?.installation != nil {
      let j = projects.count - 1
      let today = day
      let before = projects[j].pieces
      projects[j].installThrough(time, day: today)
      if projects[j].isBoathouse {
        if before < 5 && projects[j].pieces >= 5 { settleGlass() }
        if before < 14 && projects[j].pieces >= 14,
          let pane = projects[j].loftGlass, let story = projects[j].glassStory {
          record("Building", "The loft catches the light", story, [pane.artist, pane.sponsor])
        }
      }
      if projects[j].completed != nil {
        recordOpening(projects[j])
        log(projects[j].name + " is ready.")
      }
    }
    if mill?.hopper?.received != nil { mill?.grind(at: time) }
    if Int(time) != previousSecond {
      if reedReserve != nil { checkIrises() }
      winterEvening()
      cycleGarden()
      if meadow == nil { meadow = Meadow() }
      let clear = weather.drizzle < 0.16 && season != .winter && sin(time * Double.pi / 600) < 0.33
      meadow?.visit(
        time, trees: orchard?.trees ?? [], clear: clear,
        sowing: people.contains { $0.packet != nil })
      updateNeedsAndFriendships()
      visitHearths()
      if Int(time) % 10 == 0 { discussAdditions() }
    }
    if time >= nextCouncil {
      council()
      nextCouncil = time + 60
    }
    for i in people.indices {
      var p = people[i]
      if p.life == nil { p.life = Life() }
      defer {
        if p.activity != people[i].activity {
          if p.activity != "lunch" {
            p.lunchStarted = nil
            p.lunchLoaf = nil
          }
          if p.activity != Self.fireflyAction { p.life?.fireflyVisit = nil }
          p.life!.settled = 0
          if p.slot != nil || p.activity == "building" {
            p.life!.intention = "Helping with " + (projects.last?.name ?? "construction")
          } else if p.additionTask == nil && p.shelfTask == nil && p.upstairs == nil
            && p.life!.intention == people[i].life?.intention && p.life!.promise == nil
          {
            p.life!.intention = p.activity.capitalized
          }
        }
        if p.destination != people[i].destination {
          if mill?.worker == p.name && (mill?.section ?? 0) > 0
            && (mill?.task == .cut || mill?.task == .sow)
          {
            p.route = []
          } else {
            p.prepareRoute()
          }
        }
        people[i] = p
      }
      if sail(&p) { continue }
      if p.route == nil && p.position.distance(p.destination) > 0.001 { p.prepareRoute() }
      if orchard?.prunings?.isEmpty == false && abs(p.position.x - Self.woodRack.x) < 0.33 {
        takeKindling(&p)
      }
      if p.walk(dt) {
        markPierWalk(p, from: people[i])
        continue
      }
      if p.life?.benchSeat != nil && p.life?.benchSeat?.arrived == nil {
        p.life?.benchSeat?.arrived = time
      }
      if p.activity == Self.fireflyAction && p.wait > 0 { watchFlowers(&p) }
      if p.activity == Self.brookAction { observeBrook(&p) }
      if p.activity == "fishing" { angle(&p) }
      serveLunch(&p)
      p.wait -= dt
      if p.wait > 0 { continue }
      if p.life?.benchSeat != nil { p.life?.benchSeat = nil }
      p.cast = nil
      if sail(&p) { continue }
      if let index = p.cutting {
        advanceCut(&p, index: index)
        continue
      }
      if mill?.worker == p.name {
        advanceMillWork(&p)
        continue
      }
      if reedReserve != nil && tendIrises(&p) { continue }
      if let work = p.roseWork { tendRose(&p, work: work); continue }
      if p.lampWork != nil {
        advanceLamp(&p)
        continue
      }
      if let task = p.shelfTask { advanceShelf(&p, task: task); continue }
      if p.pennantWork != nil {
        advancePennant(&p)
        continue
      }
      if p.additionTask != nil {
        advanceAddition(&p)
        continue
      }
      if p.upstairs != nil {
        useRoom(&p)
        continue
      }
      if Self.places[p.activity] != nil {
        if p.outings == nil { p.outings = [:] }
        p.outings![p.activity, default: 0] += 1
      }
      if p.life?.promise != nil && continueCraft(&p) { continue }
      if p.activity == p.job || p.activity == p.love || p.activity == "building" {
        p.life?.practice += 1
      }
      finishBread(&p)
      finishVisit(&p)
      if p.slot == nil && !p.carrying && tendMeadow(&p) { continue }
      if p.slot == nil && !p.carrying && gardenTask(&p) { continue }
      if p.slot == nil && !p.carrying && beginMillWork(&p) { continue }
      if p.slot == nil && !p.carrying && startCut(&p) { continue }
      if p.slot == nil && !p.carrying && personalChoice(&p) { continue }
      if p.slot == nil && !p.carrying && (helpBuild(&p) || visitRoom(&p)) { continue }
      if let plan = p.plan, rooms.contains(plan) { p.plan = nil }
      let j = projects.count - 1
      if j >= 0 && projects[j].completed == nil {
        // Migrate carriers from saves made before material reservations.
        if p.slot == nil && (p.carrying || p.activity == "collecting timber"),
          let slot = nextSlot(projects[j])
        {
          p.slot = slot
          p.load = projects[j].supplies[slot]
        }
        if p.slot != nil && !p.carrying {
          p.carrying = true
          p.activity = "hauling " + (p.load ?? "timber")
          p.destination = Point(
            projects[j].site.x, projects[j].site.z > 0 ? 0 : projects[j].site.z + 1.15)
          p.wait = 2
          continue
        }
        if p.carrying {
          p.carrying = false
          p.activity = "building"
          p.wait = 5
          if let slot = p.slot, let material = p.load {
            let delivery = Delivery(
              worker: p.name, day: day, slot: slot, material: material, timber: p.timber)
            p.wait = projects[j].receive(delivery, at: time)
            p.timber = nil
            p.remember("Brought " + material + " to " + projects[j].name)
          }
          p.slot = nil
          p.load = nil
          // The council reconvenes four minutes after the final delivery.
          // Opening the building still depends on installing that load.
          if projects[j].finalStageScheduled { nextCouncil = time + 240 }
          continue
        }
        if let slot = nextSlot(projects[j]),
          p.job == "woodworking" || p.love == "woodworking" || random() < 0.14
        {
          let material = projects[j].supplies[slot]
          if (material == "timber" || material == "blue hull planks") && !reserveTimber(&p) {
            p.activity = "waiting for timber"
            p.wait = 4
            continue
          }
          p.load = material
          p.slot = slot
          p.activity = "collecting " + material
          p.destination = Self.depot[material] ?? Self.timber
          p.wait = 3
          continue
        }
      }
      let destinations = projects.filter { $0.completed != nil }
      if p.plan == nil && !destinations.isEmpty && random() < 0.36 {
        let fond = destinations.filter { project in
          let interest = [
            "Reed Boathouse": "fishing", "Orchard Cottage": "gardening",
            "Lantern Workshop": "woodworking", "Honeysuckle Lodge": "meeting",
          ][project.name]
          return p.job == interest || p.love == interest
        }
        let choices = fond.isEmpty || random() < 0.3 ? destinations : fond
        p.plan = choices[Int(random() * Double(choices.count))].custom
      }
      if p.plan == nil && (weather.drizzle > 0.22 || weather.snowfall > 0.35) && random() < 0.55 {
        p.plan =
          p.job == "fishing" && destinations.contains(where: { $0.isBoathouse })
          ? "mending nets" : "baking"
      }
      if let request = p.plan, let kind = bakery?.menu.first(where: { $0.request == request }) {
        p.plan = "baking"
        p.recipe = kind
      }
      let choice = p.plan ?? (random() < 0.5 ? p.job : random() < 0.8 ? p.love : "meeting")
      p.plan = nil
      p.life?.intention =
        choice == p.love
        ? "Taking time for " + choice
        : choice == p.job ? "Practising " + p.job : "Spending time " + choice
      p.activity = choice
      p.destination = Self.places[choice] ?? Point(0, 0)
      if let place = destinations.first(where: { $0.custom == choice }) {
        p.destination = Point(place.site.x, place.site.z + 1.32)
      }
      p.destination = gatheringSpot(near: p.destination, for: p, preference: random() * 0.7 - 0.35)
      p.wait = 8 + random() * 22
    }
    if Int(time) != previousSecond { rememberBench() }
    if let shelf = projects.first(where: { $0.isBoathouse })?.shelf, shelf.stage < 5 { buildNest() }
    if crossing?.invited != nil { advanceSharedTrip() }
    advanceBridgeSteps(dt)
  }
}
