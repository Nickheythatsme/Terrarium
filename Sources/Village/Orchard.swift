import Foundation

public enum Season: String, CaseIterable, Codable {
  case spring, summer, autumn, winter
}

public struct FruitTree: Codable {
  public let place: Point
  public let planted: Double
  public let gardener: String
  public var gifted: Bool
  public var watered = 0
  public var pickedYear: Int?
  public var lastCrop: Int?
  public var lastPicker: String?
  public var reservedBy: String?
  public func growth(at time: Double) -> Double {
    min(1, 0.17 + max(0, time - planted) / 2100 + 0.045 * Double(min(6, watered)))
  }
  public func ripe(at time: Double) -> Bool {
    let year = Int(time / 4800)
    return Int(time / 1200) % 4 == 2 && growth(at: time) > 0.73 && pickedYear != year
  }
}

/// Old baskets preserved the grower's name alone. Credit the base crop
/// without inventing a picker, a tree index or pollination history.
public struct AppleBatch: Codable, Equatable {
  public let grower: String
  public var tree: Int?
  public var year: Int?
  public var picker: String?
  public var count = 6
  public var pollinatedApples: Int { max(0, count - 6) }
}

public struct Gathering: Codable {
  public let occasion: String
  public let year: Int
  public let start: Double
  public let baker: String
  public let sources: [String]
  public let blue: Bool
  public var cloth: HarvestCloth?
  public var stitcher: String?
  public var stitchStart: Double?
  public var honey: Honey?
  public var guests = [String]()
  public var fruit: [AppleBatch]?
  public var lunches: [String]?
  public var apples: Int { fruit?.reduce(0) { $0 + $1.count } ?? 0 }
  public var pollinatedApples: Int { fruit?.reduce(0) { $0 + $1.pollinatedApples } ?? 0 }
  // Fold odd apples into the filling. Legacy feasts keep one slice per seat.
  public var portions: Int { fruit == nil ? max(5, guests.count) : apples / 3 }
  public var remaining: Int { max(0, portions - guests.count - (lunches?.count ?? 0)) }
  public var recollection: String {
    mealStory + (blue ? " " + clothStory : "")
  }
  public var mealStory: String {
    let names = guests.joined(separator: ", ")
    var harvest = ""
    if let fruit {
      harvest =
        " There were \(portions) slices from \(apples) apples, including \(pollinatedApples) extra thanks to the bees."
      for batch in fruit {
        if let picker = batch.picker, let tree = batch.tree, let year = batch.year {
          harvest +=
            " \(picker) picked \(batch.count) from \(batch.grower)'s tree #\(tree+1) in year \(year+1)."
        }
      }
    }
    if let lunches, !lunches.isEmpty {
      harvest += " Later slices went to " + lunches.joined(separator: ", ") + "."
    }
    return
      "Year \(year+1) · \(occasion)\n\(baker) baked with apples from \(sources.joined(separator:" and "))."
      + harvest
      + (guests.isEmpty ? "" : " Guests included " + names + ".")
      + (honey.map { " The pies were glazed with local honey. " + $0.note } ?? "")
  }
}

public struct Orchard: Codable {
  public var trees = [FruitTree]()
  public var baskets = [String]()
  public var deliveries: [AppleBatch]?
  public var batches: [AppleBatch] { deliveries ?? baskets.map { AppleBatch(grower: $0) } }
  public var appleCount: Int { batches.reduce(0) { $0 + $1.count } }
  public var prunings: [String]?
  public var harvests = 0
  public var used = 0
  public var nextPlanting = 0.0
  public var seedParcels = 0
  public var pigmentParcels = 0
  public var dyes: [Parcel]?
  public var linen: [String: HarvestCloth]?
  public var feast: Gathering?
  public var records = [Gathering]()
  public var choice: String?
  public var baking = false
  public var proposedYear: Int?
  public var seasonNoted: Int?
  public var archive = [String]()
  public var lastGraft: Int?
  public var rainSlot: Int?
  public var suggestion: String?
  public var mostRecent: String {
    if let feast {
      return feast.occasion + " · " + String(feast.guests.count)
        + " guests · \(feast.remaining) slices left"
    }
    if baking { return "Bram is baking apple pies" }
    if let choice { return "Preparing the " + choice.lowercased() }
    if let suggestion { return "Suggested for the harvest · " + suggestion }
    return String(trees.count) + " trees · " + String(baskets.count)
      + " baskets · \(appleCount) apples at the bakery"
  }
  public var deliberatingSince: Double?
  public var history: String {
    let origins = trees.map { tree in
      var note =
        "Day \(Int(tree.planted/1200)+1) · \(tree.gardener) planted "
        + (tree.gifted ? "your apple seeds." : "a sapling from the nursery.")
      if let count = tree.lastCrop, let who = tree.lastPicker, let y = tree.pickedYear {
        note += " Year \(y+1) · \(who) picked \(count) apples."
      }
      return note
    }
    let meals = records.map(\.recollection) + (feast.map { [$0.recollection] } ?? [])
    return (origins + archive + meals).joined(separator: "\n\n")
  }
}

extension World {
  public var season: Season { Season.allCases[(day - 1) % 4] }
  public var year: Int { (day - 1) / 4 }
  public var orchardOpen: Bool {
    projects.contains { $0.name == "Orchard Cottage" && $0.completed != nil }
  }
  public var grownTown: Bool {
    projects.count + (reedReserve == nil ? 0 : 1) == Self.titles.count && projects.last?.completed != nil
  }
  public mutating func suggest() {
    if available.contains("Orchard Cottage") {
      proposedDesign = nil
      proposal = "Orchard Cottage"
      log("You suggested an orchard cottage.")
    } else if orchard != nil {
      let choices = Self.occasions.filter { $0 != orchard?.records.last?.occasion }
      let current = choices.firstIndex(of: orchard?.suggestion ?? "") ?? -1
      let idea = choices[(current + 1) % choices.count]
      orchard?.suggestion = idea
      log("You suggested a " + idea.lowercased() + " for the harvest.")
    } else {
      log("The orchard cottage is already underway.")
    }
  }
  public static let occasions = ["Orchard supper", "Lantern picnic", "Harvest market"]
  public var harvestAgenda: [String] {
    guard grownTown, let o = orchard, o.proposedYear != year, o.choice == nil, o.feast == nil,
      !o.baskets.isEmpty || (season == .autumn && o.trees.contains(where: { $0.ripe(at: time) }))
    else { return [] }
    let recent = o.records.last?.occasion
    return Self.occasions.filter { $0 != recent }
  }
  public var gardenChoices: [String] {
    guard let o = orchard else { return [] }
    var result = [String]()
    if canPlant { result.append("planting a tree") }
    if o.trees.contains(where: { $0.ripe(at: time) && $0.reservedBy == nil }) {
      result.append("picking apples")
    }
    if season != .winter && weather.drizzle < 0.1 && !o.trees.isEmpty {
      result.append("watering the orchard")
    }
    if let feast = o.feast, feast.remaining > 0 { result.append("joining the table") }
    return result
  }
  static let plots = [
    Point(-5.31, -0.81), Point(1.39, -0.8), Point(-2.77, -0.84), Point(6.05, -1.72),
    Point(3.42, -1.1),
  ]
  private var canPlant: Bool {
    guard let o = orchard else { return false }
    return season != .winter && o.trees.count < Self.plots.count && time >= o.nextPlanting
      && !people.contains { $0.activity == "planting a tree" }
  }
  public mutating func chooseOccasion(_ occasion: String) {
    guard harvestAgenda.contains(occasion) else { return }
    if let idea = orchard?.suggestion {
      log(
        idea == occasion
          ? "The council took up your harvest suggestion."
          : "The council considered your suggestion and chose another gathering.")
      orchard?.suggestion = nil
    }
    orchard?.choice = occasion
    let currentYear = year
    orchard?.proposedYear = currentYear
    log("The council chose a " + occasion.lowercased() + " for the harvest.")
  }
  mutating func cycleGarden() {
    if orchard == nil {
      guard orchardOpen else { return }
      orchard = Orchard()
      if projects.contains(where: {
        $0.commission?.parcel?.item == "apple seeds"
          || ($0.commission == nil && $0.reason.contains("apple seeds"))
      }) {
        orchard?.seedParcels = 1
      }
      distributeParcels()
    }
    finishHem()
    guard let snapshot = orchard else { return }
    if weather.drizzle > 0.25 && snapshot.rainSlot != Int(time / 300) && !snapshot.trees.isEmpty {
      orchard!.rainSlot = Int(time / 300)
      for i in snapshot.trees.indices { orchard!.trees[i].watered += 1 }
      log("Rain soaked the orchard soil.")
    }
    if snapshot.seasonNoted != day {
      let currentDay = day
      orchard?.seasonNoted = currentDay
      log(season.rawValue.capitalized + " · Year " + String(year + 1))
    }
    if let f = snapshot.feast, time - f.start > 142 {
      orchard?.records = Array((snapshot.records + [f]).suffix(12))
      if let cloth = f.cloth {
        if orchard!.linen == nil { orchard!.linen = [:] }
        orchard!.linen![f.occasion] = cloth
      }
      orchard?.feast = nil
      let company = f.guests.isEmpty ? "" : " At the table sat " + f.guests.formatted(.list(type: .and)) + "."
      let cloth = f.blue ? " " + f.clothStory : ""
      record("Harvest", f.occasion, f.baker + " baked with apples from " + f.sources.joined(separator: " and ") + "." + company + cloth, [f.baker] + f.guests)
      log(f.occasion + " ended with " + String(f.guests.count) + " neighbours at the table.")
    }
    if !harvestAgenda.isEmpty {
      if snapshot.deliberatingSince == nil { orchard!.deliberatingSince = time }
    } else {
      orchard!.deliberatingSince = nil
    }
    if let start = snapshot.deliberatingSince, time - start > 65, !snapshot.baskets.isEmpty {
      let options = harvestAgenda
      if !options.isEmpty {
        if let idea = snapshot.suggestion, options.contains(idea), random() < 0.78 {
          chooseOccasion(idea)
        } else if weather.drizzle > 0.24 && options.contains("Harvest market") {
          chooseOccasion("Harvest market")
        } else {
          chooseOccasion(options[Int(random() * Double(options.count))])
        }
      }
    }
  }

  // Each action has a physical end point. Credit fruit only after picking,
  // and credit the bakery only when the grower walks the basket there.
  mutating func gardenTask(_ p: inout Person) -> Bool {
    guard orchard != nil else { return false }
    let inProgress = projects.last?.completed == nil
    func go(_ activity: String, _ whereTo: Point, _ duration: Double) {
      p.activity = activity
      p.destination = whereTo
      p.wait = duration
      p.plan = nil
    }
    switch p.activity {
    case "planting a tree":
      guard let o = orchard, o.trees.count < Self.plots.count else { break }
      let gifted = o.seedParcels > 0
      if gifted { orchard!.seedParcels -= 1 }
      orchard!.trees.append(
        FruitTree(place: p.position, planted: time, gardener: p.name, gifted: gifted))
      orchard!.nextPlanting = time + 560
      p.remember(gifted ? "Planted the seeds from the parcel." : "Planted an apple sapling.")
      log(p.name + " planted " + (gifted ? "your apple seeds." : "a young apple tree."))
    case "grafting a tree":
      if let index = orchard!.trees.firstIndex(where: { $0.place == p.destination }),
        orchard!.seedParcels > 0
      {
        let entry =
          "Day " + String(day) + " · " + p.name + " grafted a seedling from your parcel onto "
          + orchard!.trees[index].gardener + "'s tree."
        orchard!.seedParcels -= 1
        orchard!.lastGraft = index
        orchard!.archive = Array((orchard!.archive + [entry]).suffix(10))
        p.remember(entry)
        log(entry)
      }
    case "watering the orchard":
      if let index = orchard!.trees.firstIndex(where: { $0.place == p.destination }) {
        orchard!.trees[index].watered += 1
      }
    case "picking apples":
      if let index = orchard!.trees.firstIndex(where: { $0.reservedBy == p.name }) {
        orchard!.trees[index].reservedBy = nil
        let picked = year
        let count = meadow?.fruitCount(index, year: picked) ?? 6
        orchard!.trees[index].lastCrop = count
        orchard!.trees[index].lastPicker = p.name
        orchard!.trees[index].pickedYear = picked
        orchard!.harvests += 1
        let tree = orchard!.trees[index]
        let source = tree.gifted ? " grown from your apple seeds" : ""
        let fuel = "prunings from \(tree.gardener)'s tree #\(index + 1)\(source), cut by \(p.name) in year \(picked + 1)"
        p.kindling = fuel
        p.basket = orchard!.trees[index].gardener
        p.appleBatch = AppleBatch(
          grower: orchard!.trees[index].gardener, tree: index, year: picked, picker: p.name,
          count: count)
        go("bringing apples", Self.places["baking"]!, 4)
        return true
      }
    case "bringing apples":
      if let name = p.basket {
        let batch = p.appleBatch ?? AppleBatch(grower: name)
        orchard!.deliveries = orchard!.batches + [batch]
        orchard!.baskets.append(name)
        if let bundle = p.kindling {
          let pile = orchard!.prunings ?? []
          orchard!.prunings = Array((pile + [bundle]).suffix(10))
          p.kindling = nil
        }
        p.appleBatch = nil
        p.basket = nil
        p.remember("Delivered \(batch.count) apples from " + name + "'s tree.")
        log(p.name + " brought a basket from " + name + "'s tree to the bakery.")
      }
    case "collecting honey":
      if meadow?.ready == true {
        let today = day
        p.honey = meadow!.gather(p, day: today)
        p.remember(p.honey!.note)
        go("bringing honey", Self.places["baking"]!, 3)
      } else {
        go("baking pies", Self.places["baking"]!, 38)
      }
      return true
    case "bringing honey":
      go("baking pies", Self.places["baking"]!, 38)
      return true
    case "baking pies":
      if let choice = orchard!.choice, orchard!.baking {
        let fruit = orchard!.batches
        let sources = Array(Set(orchard!.baskets)).sorted().map { $0 + "'s tree" }
        let harvestYear = year
        let (dyed, cloth) = orchard!.layCloth(for: choice, year: harvestYear)
        orchard!.used += fruit.count
        orchard!.deliveries = []
        orchard!.baskets = []
        orchard!.baking = false
        orchard!.choice = nil
        orchard!.feast = Gathering(
          occasion: choice, year: year, start: time, baker: p.name, sources: sources, blue: dyed, cloth: cloth,
          honey: p.honey, fruit: fruit)
        p.honey = nil
        log(p.name + " opened the " + choice.lowercased() + " with warm apple pies.")
      }
    case "collecting a slice":
      // Claim only on arrival, so simultaneous trips cannot spend the same slice.
      if let last = orchard!.records.last, last.remaining > 0, last.fruit != nil,
        time - last.start < 1200
      {
        let index = orchard!.records.count - 1
        orchard!.records[index].lunches = (last.lunches ?? []) + [p.name]
        p.life?.meals += 1
        p.remember(
          "Had a slice of \(last.baker)'s apple pie saved from the \(last.occasion.lowercased()).")
        go("eating pie", p.position, 24)
        return true
      }
    case "joining the table":
      if let feast = orchard!.feast, feast.remaining > 0, !feast.guests.contains(p.name) {
        for guest in feast.guests {
          p.friends[guest, default: 0] += 1
          if let other = people.firstIndex(where: { $0.name == guest }) {
            people[other].friends[p.name, default: 0] += 1
            people[other].remember(
              "Shared pie with " + p.name + " at the " + feast.occasion.lowercased() + ".")
          }
        }
        if feast.stitcher == nil, p.name != feast.baker, let cloth = feast.cloth, cloth.maker == nil,
          time - feast.start < 128 {
          let now = time
          orchard!.feast!.stitcher = p.name
          orchard!.feast!.stitchStart = now
        }
        if let cloth = feast.cloth, cloth.uses > 1, let maker = cloth.maker {
          p.remember(maker == p.name ? "They laid out my embroidered cloth again."
                     : "Recognised " + maker + "'s stitching at the " + feast.occasion.lowercased() + ".")
        }
        orchard!.feast!.guests.append(p.name)
        p.remember("Joined " + feast.baker + "'s " + feast.occasion.lowercased() + ".")
        go("eating pie", p.position, 52)
        return true
      }
    default: break
    }

    guard let o = orchard else { return false }
    let garden = p.job == "gardening"
    if let feast = o.feast, feast.remaining > 0, !feast.guests.contains(p.name),
      time - feast.start < 100
        && (feast.cloth?.maker == p.name || p.love == "meeting" || p.plan == "joining the table" || random() < 0.84)
    {
      let seat = Double(people.firstIndex(where: { $0.name == p.name }) ?? 0)
      go("joining the table", Point(-1.82 + seat * 0.49, -0.68), 6)
      return true
    }
    if p.job == "baking" && o.choice != nil && !o.baking
      && (o.baskets.count >= 2 || (season != .autumn && !o.baskets.isEmpty))
    {
      orchard!.baking = true
      if meadow?.ready == true {
        go("collecting honey", Meadow.hive, 8)
      } else {
        go("baking pies", Self.places["baking"]!, 38)
      }
      return true
    }
    if o.feast == nil, let last = o.records.last, last.fruit != nil, last.remaining > 0,
      time - last.start < 1200,
      p.plan == "lunch" || (p.plan == nil && (p.life?.appetite ?? 0) > 0.84)
    {
      let seat = Double(people.firstIndex(where: { $0.name == p.name }) ?? 0)
      go("collecting a slice", Point(-1.86 + seat * 0.46, -0.74), 1)
      return true
    }
    if garden || p.plan == "picking apples" {
      if let index = o.trees.firstIndex(where: { $0.ripe(at: time) && $0.reservedBy == nil }) {
        orchard!.trees[index].reservedBy = p.name
        go("picking apples", o.trees[index].place, 13)
        return true
      }
    }
    if (garden || p.plan == "planting a tree") && canPlant {
      go("planting a tree", Self.plots[o.trees.count], 20)
      return true
    }
    if garden && o.trees.count == Self.plots.count && o.seedParcels > 0 && season != .winter
      && !people.contains(where: { $0.activity == "grafting a tree" })
    {
      let tree = o.trees[((o.lastGraft ?? -1) + 1) % o.trees.count]
      go("grafting a tree", tree.place, 20)
      return true
    }
    if !o.trees.isEmpty && season != .winter && weather.drizzle < 0.1
      && (p.plan == "watering the orchard" || (garden && !inProgress && random() < 0.16))
    {
      let tree = o.trees.min { $0.watered < $1.watered }!
      go("watering the orchard", tree.place, 10)
      return true
    }
    // A missed feast or a reserved tree can invalidate an orchard request.
    // Other plans are validated by their own activity when the resident is free.
    if let plan = p.plan, ["planting a tree", "picking apples", "watering the orchard",
      "joining the table"].contains(plan) {
      p.plan = nil
    }
    return false
  }
}
