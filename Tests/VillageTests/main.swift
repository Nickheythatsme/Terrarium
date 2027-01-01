import Foundation
import Village

var planted = World(seed: 831)
for _ in 0..<1500 { planted.tick(0.1) }
let reopened = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(planted))
precondition(reopened.landscapeSeed == 831 && reopened.seed != 831)
try testVillageStore()
testNavigation()
try testMallards()
try testMallardThread()
try testRoses()
try testBrook()
try testFireflies()
try testEveningWalk()
try testSwallow()
try testNesting()
try testLandingStory()
try testLoftGlass()
try testLinen()
try testHearth()
try testNetPact()
try testReedReserve()
try testSkim()
try testPierTrack()
try testAppleWood()
try testBow()
try testEaves()
try testFrontPlans()
try testSuppers()
try testThanks()
try testWinterLights()
try testBench()
try testLilies()
try testReturnTrip()
func testCoppice() throws {
  var town = World(seed: 71)
  town.coppice = Coppice()
  precondition(town.coppice!.stock.count == 8)
  town.coppice!.stock.removeLast(7)
  var first = town.people[0]
  var second = town.people[1]
  precondition(town.reserveTimber(&first))
  precondition(first.timber != nil && town.coppice!.stock.isEmpty)
  precondition(!town.reserveTimber(&second) && second.timber == nil)
  town.returnTimber(&first)
  town.returnTimber(&first)
  precondition(first.timber == nil && town.coppice!.stock.count == 1)
  precondition(town.reserveTimber(&second))

  // Start the landing with an empty rack. Every beam must come from a real cut.
  town.proposal = "Reed Boathouse"
  var resumed: (worker: String, tree: Int)?
  var recovered = false
  for _ in 0..<18000 {
    town.tick(0.2)
    precondition(town.coppice!.stock.count <= 12)
    let jobs = town.people.compactMap(\.cutting)
    precondition(Set(jobs).count == jobs.count)
    if resumed == nil, let worker = town.people.first(where: { $0.cutting != nil }),
      let tree = worker.cutting
    {
      resumed = (worker.name, tree)
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      let restored = town.people.first { $0.name == worker.name }!
      precondition(restored.cutting == tree && restored.destination == worker.destination)
    }
    if !recovered, let task = resumed {
      let stool = town.coppice!.stools[task.tree]
      if stool.growth(at: town.time) < 0.01 {
        let shoots = stool.growth(at: town.time + 300)
        precondition(shoots > 0 && shoots < 1)
        precondition(stool.growth(at: town.time + 601) == 1)
        recovered = true
      }
    }
    if town.projects.first?.completed != nil { break }
  }
  guard let task = resumed, recovered, let house = town.projects.first,
    house.isBoathouse, house.completed != nil
  else { preconditionFailure("An empty rack should trigger harvest and sustain construction") }
  let saved = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  let beams = saved.projects[0].deliveries!.filter { $0.material == "timber" }
  let cutters = beams.compactMap { $0.timber?.cutter }
  precondition(cutters.count == beams.count && cutters.contains(task.worker))
  precondition(Set(cutters).isSubset(of: Set(saved.people.map(\.name))))
  print("Coppice resumed, regrew and supplied", beams.count, "landing timbers")
}
try testCoppice()

func testInstallation() throws {
  var town = World(seed: 47)
  town.proposal = "Reed Boathouse"
  var delayed = false
  var queued = false
  var legacy: World?
  var installed = [Int]()
  for _ in 0..<72000 {
    let before = town.projects.first
    town.tick(0.05)
    guard let site = town.projects.first else { continue }
    precondition(site.isBoathouse)
    // Hold back the first pile so the decking reaches the landing ahead of it.
    if !delayed, let i = town.people.firstIndex(where: { $0.slot == 0 && $0.carrying }) {
      town.people[i].wait += 120
      delayed = true
    }
    let loads = site.deliveries ?? []
    if !loads.isEmpty && !loads.contains(where: { $0.slot == 0 }) {
      precondition(site.pieces == 0 && site.installation == nil)
      queued = true
    }
    if let work = before?.installation {
      if site.pieces == work.slot {
        precondition(site.installation == work)
      } else {
        let load = loads.first { $0.slot == work.slot }!
        precondition(site.pieces == work.slot + 1 && load.installedBy == work.worker)
        precondition(abs(load.installedAt! - (work.started + work.duration)) < 0.051)
        precondition(town.time + 0.000001 >= work.started + work.duration)
        installed.append(work.slot)
      }
    }
    precondition(site.pieces == installed.count)
    for load in loads {
      precondition((load.installedAt != nil) == (load.slot < site.pieces))
      precondition((load.installedBy != nil) == (load.slot < site.pieces))
    }
    if site.completed != nil {
      precondition(site.installation == nil && installed == Array(site.supplies.indices))
      break
    }
    precondition(town.crossing == nil && site.pieces < site.supplies.count)
    guard let work = site.installation else { continue }
    let worker = town.people.first { $0.name == work.worker }!
    precondition(worker.activity == "building" && worker.wait > 0)
    precondition(!worker.carrying && worker.slot == nil)
    precondition(worker.position.distance(worker.destination) < 0.001)
    precondition(work.slot == site.pieces && loads.contains { $0.slot == work.slot })
    let phase = work.progress(at: town.time)
    precondition((0...1).contains(phase) && work.duration > 0)
    if legacy == nil && site.pieces > 0 && (0.3...0.7).contains(phase) {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(town.projects[0].installation == work && town.projects[0].pieces == site.pieces)
      precondition(town.projects[0].installation!.progress(at: town.time) == phase)
      legacy = town
    }
  }
  precondition(delayed && queued && town.projects.first?.completed != nil)

  // A partial save without a delivery ledger must retain installed pieces.
  var repaired = legacy!
  let existing = repaired.projects[0].pieces
  repaired.projects[0].deliveries = nil
  for _ in 0..<18000 {
    repaired.tick(0.2)
    if repaired.projects[0].completed != nil { break }
  }
  let site = repaired.projects[0]
  precondition(site.completed != nil && site.installation == nil)
  precondition(site.deliveries!.map(\.slot).sorted() == Array(existing..<site.supplies.count))
  print("Boathouse assembled in order, resumed and recovered", installed.count, "stages")
}
try testInstallation()

var w = World(seed: 2)
w.give("blue pigment")
for _ in 0..<72000 { w.tick(0.1) }
precondition(w.projects.count == 4)
precondition(w.projects.first?.roof == "386B89")
precondition(
  w.projects.allSatisfy { $0.completed != nil && $0.pieces == 16 && !$0.builders.isEmpty })
precondition(!w.people.contains { $0.carrying })
let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(w))
precondition(copy.journal == w.journal)

for seed in 1...12 {
  var town = World(seed: UInt64(seed))
  town.give("apple seeds")
  var delivered = 0
  for tick in 0..<36000 {
    let before = town.people.map { $0.carrying && $0.slot != nil }
    town.tick(0.1)
    let after = town.people.map { $0.carrying && $0.slot != nil }
    delivered += zip(before, after).filter { $0 && !$1 }.count
    for p in town.people where p.position.z > 1.1 {
      if p.activity == "rowing" {
        precondition(p.name == town.crossing?.rower && p.position == town.boatPose?.seat)
        continue
      }
      if let landing = town.projects.first(where: { $0.isBoathouse && $0.completed != nil }),
        abs(p.position.x - (8 - landing.width * 0.41)) < 0.001
      {
        precondition(p.position.z <= 2.381)
        continue
      }
      precondition(abs(p.position.x + 4) < 0.61)
    }
    if tick == 1627 {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    }
  }
  precondition(town.projects.first?.name == "Orchard Cottage")
  let expected = town.reedReserve == nil ? 4 : 3
  precondition(town.projects.count == expected && town.grownTown && town.available.isEmpty)
  precondition(delivered == 16 * expected)
  precondition(town.projects.contains { $0.isBoathouse } == (town.reedReserve == nil))
  precondition(town.projects.allSatisfy { ($0.visits ?? 0) > 0 })
}
print("Simulation checks passed")

if let file = CommandLine.arguments.dropFirst().first {
  var legacy = try JSONDecoder().decode(
    World.self, from: Data(contentsOf: URL(fileURLWithPath: file)))
  let current = legacy.projects[0]
  for _ in 0..<36000 { legacy.tick(0.1) }
  precondition(legacy.projects.count == 4 && legacy.projects.allSatisfy { $0.completed != nil })
  precondition(legacy.projects[0].deliveries?.count == 16 - current.pieces)
  precondition(legacy.projects[0].roof == current.roof)
  print("Legacy construction resumed")
}

var starts = Set<String>()
for seed in 1...32 {
  var town = World(seed: UInt64(seed))
  for _ in 0..<460 { town.tick(0.1) }
  starts.insert(town.projects[0].name)
}
print("Unprompted first projects", starts.sorted())
precondition(starts.count >= 3 && starts.contains("Reed Boathouse"))
for site in w.projects {
  let loads = site.deliveries ?? []
  precondition(loads.count == site.supplies.count)
  precondition(Set(loads.map(\.slot)).count == loads.count)
  let stages = loads.sorted { $0.slot < $1.slot }
  precondition(stages.allSatisfy { $0.installedBy != nil && $0.installedAt != nil })
  precondition(zip(stages, stages.dropFirst()).allSatisfy { $0.installedAt! < $1.installedAt! })
  precondition(
    loads.allSatisfy { site.supplies[$0.slot] == $0.material && site.history.contains($0.worker) })
}

precondition(Design(tokens: ["carved", "plastic", "compact"]) == nil)
precondition(Design(tokens: ["carved", "clay"]) == nil)
for trim in ["carved", "flowering", "lanterns"] {
  for roof in ["clay", "slate", "moss"] {
    for span in ["compact", "generous"] {
      let design = Design(tokens: [trim, roof, span])!
      var world = World(seed: 61)
      world.proposedDesign = design
      world.proposal = "Lantern Workshop"
      for _ in 0..<460 { world.tick(0.1) }
      let building = world.projects[0]
      precondition(building.roof == design.tint && building.design == design)
      precondition((building.width > 2.7) == (span == "generous"))
    }
  }
}
print("All 18 design combinations and invalid input checks passed")

// Test both hill paths while the whole village is occupied.
var traffic = World(seed: 891)
for _ in 0..<36000 {
  traffic.tick(0.1)
  for person in traffic.people {
    let p = person.position
    precondition(!(p.x > -2.25 && p.x < 0.56 && p.z < -1.52 && p.z > -3.05), "Crossed bakery")
    precondition(
      !(p.x > 1.66 && p.x < 3.61 && p.z < -2.12 && p.z > -3.64), "Crossed riverside house")
    if traffic.projects.first(where: { $0.isBoathouse })?.completed != nil {
      precondition(!(p.x > 6.9 && p.x < 9.1 && p.z < -0.17 && p.z > -1.68), "Crossed boathouse")
    }
  }
}
precondition(traffic.projects.allSatisfy { ($0.visits ?? 0) > 0 })
print("Hill routes clear")

for seed in [2, 403, 777, 821] {
  var night = World(seed: UInt64(seed))
  night.give("apple seeds")
  var savedBasket = false
  var savedFeast = false
  var director = PondDirector()
  var lastCut = 0
  var shown = [PondShot: Int]()
  var pondSeconds = 0
  var bridgeSteps = 0
  for step in 0..<144000 {
    let previous = night.people.map { $0.bridgeStep }
    night.tick(0.2)
    if step % 5 == 4 {
      let second = (step + 1) / 5
      let before = director.shot
      let shot = director.advance(in: night, elapsed: 1)
      if shot == .pond { pondSeconds += 1 }
      if before != shot {
        let duration = second - lastCut
        if before == .pond {
          precondition(duration >= (lastCut == 0 ? 15 : 24))
          if let previous = shown[shot] { precondition(second - previous >= 80) }
          shown[shot] = second
          switch shot {
          case .resident(let i): precondition(night.people.indices.contains(i))
          case .building(let i): precondition(night.projects.indices.contains(i))
          case .skiff: precondition(night.crossing?.launch != nil)
          case .bench: precondition(!night.benchGifts.isEmpty)
          case .harvest: precondition(night.orchard?.feast?.guests.isEmpty == false)
          case .bakery:
            precondition(night.bakery!.shelves.contains { $0?.steam(at: night.time) == 1 })
          default: break
          }
        } else {
          precondition(shot == .pond && (12...22).contains(duration))
        }
        lastCut = second
      }
    }
    for (person, before) in zip(night.people, previous) {
      guard let a = before, let b = person.bridgeStep else { continue }
      precondition(hypot(b.x - a.x, b.side - a.side) <= 0.244001, "Skipped a bridge stride")
      precondition(abs(b.side) <= 0.291)
      bridgeSteps += 1
    }
    if step == 24000 { night.give("blue pigment") }
    if !savedBasket, let carrier = night.people.first(where: { $0.basket != nil }) {
      let batch = carrier.appleBatch!
      precondition(batch.picker == carrier.name && batch.grower == carrier.basket)
      precondition(batch.count == night.meadow?.fruitCount(batch.tree!, year: batch.year!))
      night = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(night))
      precondition(night.people.first { $0.name == carrier.name }?.appleBatch == batch)
      savedBasket = true
    }
    if !savedFeast, let feast = night.orchard?.feast, !feast.guests.isEmpty {
      night = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(night))
      precondition(
        night.orchard?.feast?.fruit == feast.fruit
          && night.orchard?.feast?.remaining == feast.remaining)
      savedFeast = true
    }
  }
  print("Cinematic subjects", seed, shown.count, "pond seconds", pondSeconds)
  precondition(shown[.bakery] != nil)
  precondition(shown.count >= 8 && pondSeconds > 14400 && pondSeconds < 26000)
  let entries = night.chronicleEntries
  let openings = entries.filter { $0.title.hasSuffix(" opens") }
  let reserves = entries.filter { $0.title == "A bank for the reeds" }
  precondition(entries.count <= 96 && openings.count == night.projects.count)
  precondition(openings.count + reserves.count == 4 && reserves.count == (night.reedReserve == nil ? 0 : 1))
  if let bank = night.reedReserve {
    precondition(bank.flowered != nil && night.rooms.count == 3)
    precondition(shown[.skiff] == nil && reserves.first?.text == bank.decision)
  }
  precondition(zip(entries, entries.dropFirst()).allSatisfy { $0.time <= $1.time })
  precondition(entries.contains { $0.kind == "Harvest" })
  let orchard = night.orchard!
  precondition(bridgeSteps > 1000)
  let plates = night.projects.flatMap { $0.plates ?? [] }
  let pairs = Set(plates.map { [$0.first, $0.second].sorted() })
  precondition(pairs.count == plates.count && plates.count <= 10)
  print("Shared suppers", seed, plates.count, plates.map { $0.pattern })
  print("Bridge steps", bridgeSteps)
  print(
    "Eight hours", seed, "trees", orchard.trees.count, "fruit baskets", orchard.harvests,
    "celebrations", orchard.records.map { $0.occasion })
  precondition(savedBasket && savedFeast)
  precondition(orchard.trees.first?.gifted == true && orchard.trees.count == 5)
  precondition(orchard.records.count >= 5 && orchard.records.contains { $0.blue })
  precondition(
    orchard.records.allSatisfy { $0.guests.count >= 2 && !$0.sources.isEmpty && $0.baker == "Bram" }
  )
  precondition(
    orchard.harvests == orchard.used + orchard.baskets.count
      + night.people.filter { $0.basket != nil }.count)
  precondition(orchard.trees.allSatisfy { $0.reservedBy == nil })
  precondition(orchard.batches.map(\.grower) == orchard.baskets)
  precondition(orchard.records.contains { ($0.lunches?.count ?? 0) > 0 })
  for feast in orchard.records {
    let fruit = feast.fruit!
    precondition(feast.apples == fruit.count * 6 + feast.pollinatedApples)
    precondition(feast.portions == feast.apples / 3)
    precondition(
      feast.remaining + feast.guests.count + (feast.lunches?.count ?? 0) == feast.portions)
    precondition(fruit.allSatisfy { $0.tree != nil && $0.picker != nil && $0.year != nil })
  }
  var legacy = orchard
  legacy.baskets = ["Elowen"]
  legacy.deliveries = nil
  precondition(legacy.appleCount == 6 && legacy.batches.first?.picker == nil)
}

// Build a long record and restore while someone is physically moving a parcel.
var community = World(seed: 608)
var restored = false
var original: Keepsake?
for _ in 0..<48000 {
  community.tick(0.2)
  if !restored, let person = community.people.first(where: { $0.carryingForFriend != nil }) {
    original = person.life!.promise
    community = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(community))
    restored = true
  }
}
precondition(restored)
for p in community.people {
  let life = p.life!
  print(
    p.name, "made", life.made.map { $0.item + " for " + $0.recipient }, "meals", life.meals,
    "breaks", life.breaks)
  precondition(life.meals > 0 && life.breaks > 0 && !life.made.isEmpty)
  for item in life.made {
    precondition(item.encounters >= 2 && item.maker != item.recipient)
    let friend = community.people.first { $0.name == item.recipient }!
    precondition(friend.life!.received.filter { $0 == item }.count == 1)
  }
}
precondition(
  community.people.flatMap { $0.life!.made }.contains {
    $0.maker == original!.maker && $0.recipient == original!.recipient
      && $0.material == original!.material
  })
var passers = World(seed: 210)
for i in passers.people.indices {
  passers.people[i].position = Point(0, 0)
  passers.people[i].destination = Point(Double(i + 1), 0)
  passers.people[i].wait = 60
}
for _ in 0..<51 { passers.tick(0.1) }
precondition(passers.people.allSatisfy { $0.friends.isEmpty })
print("Friendship, needs and personal craft checks passed")

for gathering in ["meeting", "fishing", "baking"] {
  var neighbours = World(seed: 123)
  for i in neighbours.people.indices { neighbours.people[i].plan = gathering }
  neighbours.tick(0.05)
  for (i, p) in neighbours.people.enumerated() {
    precondition(p.activity == gathering)
    for other in neighbours.people.dropFirst(i + 1) {
      precondition(p.destination.distance(other.destination) > 0.48)
    }
  }
}
print("Groups reserved separate places on the pier, lane and bakery steps")

// No project proposal. Save a gift, then restore both before council and on the pond.
var inheritedPaint = 0
for seed in 1...8 {
  var town = World(seed: UInt64(seed))
  town.give("blue pigment")
  town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  var saved = false
  var carrier: String?
  var prior: Point?
  for _ in 0..<48000 {
    town.tick(0.1)
    if carrier == nil,
      let worker = town.people.first(where: { $0.load == "blue hull planks" && $0.carrying })
    {
      carrier = worker.name
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(town.people.first { $0.name == worker.name }?.load == "blue hull planks")
    }
    if let trip = town.crossing, let start = trip.launch, let boat = town.boatPose {
      precondition(town.people.filter { $0.activity == "rowing" }.map(\.name) == [trip.rower])
      precondition(
        boat.point.z >= 2.039 && boat.point.z < 7 && boat.point.x > -1.5 && boat.point.x < 8.35)
      if let prior { precondition(boat.point.distance(prior) < 0.16) }
      prior = boat.point
      if town.time - start > 13 && !saved {
        let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
        precondition(copy.boatPose?.point == boat.point && copy.crossing?.rower == trip.rower)
        town = copy
        saved = true
      }
    }
    if saved && town.crossing == nil { break }
  }
  let site = town.projects.first { $0.isBoathouse }!
  precondition(saved && site.sailings == 1 && site.passages?.count == 1)
  let record = site.commission!
  precondition(site.history.contains(record.sponsor))
  if town.projects.first?.isBoathouse == false {
    inheritedPaint += 1
    precondition(
      carrier != nil
        && site.deliveries?.first { $0.material == "blue hull planks" }?.worker == carrier)
    precondition(site.history.contains(carrier! + " brought the skiff planks"))
    precondition(
      record.savedPaint == town.projects.first?.commission?.parcel && record.savedPaint?.serial == 1
    )
    precondition(record.paintSource == town.projects.first?.name && site.history.contains("skiff"))
  }
  if seed == 1 {
    let sign = site.commission!.sign!
    precondition(sign.encounter.angler == record.sponsor && site.history.contains(sign.encounter.note))
    precondition(site.history.contains("carving of " + sign.name))
    let first = site.firstPassage
    for _ in 0..<96000 { town.tick(0.1) }
    let later = town.projects.first { $0.isBoathouse }!
    precondition(
      later.sailings! > 8 && later.firstPassage == first && later.history.contains(first!.story))
    precondition(later.commission?.account == record.account)
    precondition(later.commission?.sign == sign && later.history.contains(sign.encounter.note))
    print("Remembered on the lintel", sign.encounter.note)
  }
  print(
    "Skiff", seed, town.projects.map(\.name), record.sponsor, record.sessions, record.shared,
    site.passages![0].story, Int(town.time))
}
precondition(inheritedPaint > 0)
var parcels = World(seed: 31)
parcels.give("blue pigment")
parcels.give("apple seeds")
parcels.give("apple seeds")
parcels.proposal = "Lantern Workshop"
for _ in 0..<36000 { parcels.tick(0.1) }
precondition(parcels.projects[0].commission?.parcel?.serial == 1)
precondition(parcels.projects[1].commission?.parcel?.serial == 2)
precondition(parcels.orchard!.trees.filter(\.gifted).count == 2 && parcels.waitingParcels.isEmpty)
print("Three gifts traced from arrival to roof and trees")

var meadowWorld = World(seed: 403)
meadowWorld.give("wildflower seeds")
meadowWorld.give("apple seeds")
var checkpoints = Set<String>()
var honeyTime = 0
for i in 0..<51600 {
  meadowWorld.tick(0.1)
  let garden = meadowWorld.meadow!
  let step: String?
  if !checkpoints.contains("sowing")
    && meadowWorld.people.contains(where: { $0.activity == "sowing wildflowers" })
  {
    step = "sowing"
  } else if !checkpoints.contains("foraging") && garden.flights.contains(where: { $0.patch >= 3 }) {
    step = "foraging"
  } else if !checkpoints.contains("honey")
    && meadowWorld.people.contains(where: { $0.activity == "bringing honey" })
  {
    step = "honey"
  } else {
    step = nil
  }
  if let step {
    checkpoints.insert(step)
    let restored = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(meadowWorld))
    precondition(
      restored.meadow?.nectar == garden.nectar
        && restored.meadow?.flights.count == garden.flights.count)
    meadowWorld = restored
  }
  if i % 100 == 0 && meadowWorld.season == .winter { precondition(garden.flights.isEmpty) }
  if honeyTime == 0 && meadowWorld.orchard?.feast?.honey != nil {
    honeyTime = Int(meadowWorld.time) + 5
  }
}
let wild = meadowWorld.meadow!
print("Wildflowers", checkpoints, wild.almanac, "harvest frame", honeyTime)
precondition(
  checkpoints.count == 3 && wild.beds.count == 4 && wild.beds[3].visits > 0 && wild.blossoms > 0)
let sweet = meadowWorld.orchard!.records.first!.honey!
precondition(
  sweet.parcels == [1] && sweet.gardeners == [wild.beds[3].gardener!] && sweet.collectedBy == "Bram"
)
precondition(meadowWorld.orchard!.history.contains(sweet.note))
print(sweet.note)

// Packets queue through dormancy. Renewal keeps the number of beds bounded.
var rotations = World(seed: 104)
for _ in 0..<18050 { rotations.tick(0.2) }
for _ in 0..<9 { rotations.give("wildflower seeds") }
for _ in 0..<5100 { rotations.tick(0.2) }
precondition(
  rotations.season == .winter && rotations.meadow?.packets.count == 9
    && rotations.meadow?.flights.isEmpty == true)
for _ in 0..<58000 { rotations.tick(0.2) }
let renewed = rotations.meadow!
precondition(renewed.beds.count == 7 && renewed.packets.isEmpty)
precondition(Set(renewed.beds.compactMap { $0.seeds?.serial }) == Set(6...9))
precondition(
  renewed.harvested.allSatisfy { !$0.flowers.isEmpty && Set($0.parcels).count == $0.parcels.count })
print("Verified winter dormancy and renewal of all four gifted flower beds")

let pollination = meadowWorld.meadow!
precondition(pollination.pollinationYear == meadowWorld.year && !pollination.pollinated.isEmpty)
let expected = meadowWorld.orchard!.trees.indices.map {
  pollination.fruitCount($0, year: meadowWorld.year)
}
precondition(expected.contains { $0 > 6 } && expected.allSatisfy { (6...12).contains($0) })
for _ in 0..<15000 { meadowWorld.tick(0.2) }
let autumn = meadowWorld.orchard!
for (i, tree) in autumn.trees.enumerated() {
  precondition(
    tree.lastCrop == meadowWorld.meadow?.fruitCount(i, year: meadowWorld.year)
      && tree.pickedYear == meadowWorld.year)
}
print("Pollination and recorded harvest agree", autumn.trees.compactMap(\.lastCrop))

func testUpperRooms() throws {
  var town = World(seed: 403)
  var phases = Set<String>()
  var selected = false
  for _ in 0..<78000 {
    town.tick(0.2)
    if let brief = town.petition, !selected {
      let site = town.projects.first { $0.name == brief.site }!
      precondition(brief.visits >= 3 && site.regulars?[brief.author] == brief.visits)
      let style = Design(eaves: .flowering, roof: .clay, span: .compact)
      let wrong = Room.allCases.first { $0.site != brief.site }!
      precondition(!town.accept(brief, room: wrong, design: style, fromModel: true))
      precondition(town.accept(brief, room: brief.choices[1], design: style, fromModel: true))
      precondition(!town.accept(brief, room: brief.choices[0], design: style, fromModel: true))
      selected = true
    }
    var restore = false
    for person in town.people {
      if let task = person.additionTask {
        let job = town.renovation!.addition!
        precondition(job.loads.count == task.slot)
        if task.phase == .hauling {
          precondition(person.carrying && person.load == job.supplies[task.slot])
        }
        if phases.insert(task.phase.rawValue).inserted { restore = true }
      }
      if let visit = person.upstairs, (0.4...0.6).contains(visit.ascent(at: town.time)),
        phases.insert("climbing").inserted
      {
        restore = true
      }
    }
    if restore { town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town)) }
  }
  print("Upstairs", town.rooms, phases)
  precondition(selected && town.rooms.count == 4 && phases.count == 4)
  precondition(town.projects.filter { $0.addition?.modelChoice == true }.count == 1)
  for site in town.projects {
    let job = site.addition!
    precondition(
      job.loads.map(\.material) == job.supplies
        && job.loads.map(\.slot) == Array(job.supplies.indices))
    precondition(
      job.firstUse != nil && !job.users.isEmpty && site.history.contains(job.petition.caseForChange)
    )
  }
}
try testUpperRooms()

func testCompanions() throws {
  var town = World(seed: 1)
  town.give("blue pigment")
  var checkpoints = Set<String>()
  var voyages = 0
  var first: Passage?
  var learned = Set<String>()
  var newRower = false
  var before = 0
  var prior: Point?
  for _ in 0..<180000 {
    let old = town.crossing
    town.tick(0.2)
    if let trip = town.crossing, let name = trip.invited {
      let host = town.people.first { $0.name == trip.rower }!
      let guest = town.people.first { $0.name == name }!
      precondition(host.name != guest.name && host.friends[name, default: 0] >= 2)
      let mark: String
      if let launch = trip.launch {
        precondition(
          trip.companion == name && guest.activity == "riding in the skiff"
            && host.activity == "rowing")
        precondition(
          host.position == town.boatPose!.seat && guest.position == trip.passenger(at: town.time))
        let distance = guest.position.distance(host.position)
        precondition(abs(distance - 0.85) < 0.001)
        if let prior { precondition(guest.position.distance(prior) < 0.36) }
        prior = guest.position
        before = host.friends[name, default: 0]
        let elapsed = town.time - launch
        mark = elapsed < 2 ? "boarding" : elapsed > trip.duration - 2 ? "landing" : "afloat"
      } else {
        mark = trip.companion == nil ? "invited" : "accepted"
        precondition(town.time - trip.askedAt! < 80)
      }
      if checkpoints.insert(mark).inserted {
        if mark == "invited" {
          let index = town.people.firstIndex { $0.name == name }!
          precondition(town.options(for: guest).contains(town.acceptanceAction(guest)!))
          var late = town
          late.people[index].wait = 100
          for _ in 0..<195 { late.tick(0.2) }
          precondition(late.crossing?.invited == nil && late.crossing?.launch != nil)
          var declined = town
          declined.people[index].plan = "resting"
          declined.people[index].position = guest.destination
          declined.people[index].route = nil
          declined.people[index].wait = 0
          declined.tick(0.1)
          precondition(
            declined.crossing?.invited == nil && declined.people[index].activity == "resting")
        }
        if mark == "accepted" {
          var cold = town
          let count = cold.projects.first { $0.isBoathouse }!.sailings
          cold.time = 8401
          cold.tick(0.1)
          precondition(
            cold.crossing == nil && cold.projects.first { $0.isBoathouse }!.sailings == count)
          precondition(cold.people.filter { $0.activity == "leaving the landing" }.count == 2)
        }
        let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
        precondition(copy.crossing?.invited == name && copy.crossing?.launch == trip.launch)
        town = copy
      }
    }
    if let old, let name = old.companion, old.launch != nil, town.crossing == nil {
      prior = nil
      voyages += 1
      let site = town.projects.first { $0.isBoathouse }!
      let host = town.people.first { $0.name == old.rower }!
      let guest = town.people.first { $0.name == name }!
      let record = site.passages!.last!
      if first == nil {
        first = record
        print("First shared trip", record.story)
      }
      precondition(host.friends[name] == before + 1 && record.guest == name)
      precondition(host.life?.lastOuting == record && guest.life?.lastOuting == record)
      precondition(site.firstShared == first && site.history.contains(first!.story))
      precondition(host.position == old.jetty && guest.position == old.guestJetty)
      if guest.life?.lessons == 2 { learned.insert(name) }
    }
    if let trip = town.crossing, trip.launch != nil, learned.contains(trip.rower),
      ["Rose", "Elowen", "Bram"].contains(trip.rower)
    {
      newRower = true
    }
  }
  print("Shared trips", voyages, checkpoints, learned, newRower)
  precondition(voyages > 8 && checkpoints.count == 5 && newRower)
}
try testCompanions()

func testBakehouse() throws {
  func restored(_ w: World) throws -> World {
    try JSONDecoder().decode(World.self, from: JSONEncoder().encode(w))
  }
  var town = World(seed: 403)
  precondition(!town.bakery!.menu.contains(.sour))
  precondition(town.bakery!.ovenHeat(at: town.time) == 0)
  precondition(town.bakery!.shelves.allSatisfy { $0?.steam(at: town.time) == 0 })
  town.give("sourdough starter")
  town.give("blue pigment")
  precondition(
    town.waitingParcels.map(\.serial) == [2] && town.bakery!.starters.map(\.serial) == [1])
  town.people[0].plan = "lunch"
  town.tick(0.1)
  precondition(town.people[0].activity == "lunch" && town.bakery!.served == 0)
  for _ in 0..<250 {
    town.tick(0.1)
    if town.people[0].lunchStarted == true { break }
  }
  precondition(town.people[0].lunchLoaf?.kind == .oat)
  town = try restored(town)
  let total = town.bakery!.served
  town.tick(0.1)
  precondition(town.bakery!.served == total && town.people[0].lunchLoaf?.kind == .oat)
  let baker = town.people.firstIndex { $0.name == "Bram" }!
  let choice = Bread.sour.request
  precondition(town.options(for: town.people[baker]).contains(choice))
  town.people[baker].plan = choice
  for _ in 0..<2400 {
    town.tick(0.1)
    if town.people[baker].recipe == .sour { break }
  }
  precondition(town.people[baker].recipe == .sour)
  town = try restored(town)
  for _ in 0..<60000 {
    town.tick(0.2)
    let shop = town.bakery!
    precondition(shop.count + shop.served == Bakehouse.capacity + shop.baked)
    precondition(shop.shelves.count == Bakehouse.capacity && shop.events.count <= 10)
  }
  let shop = try restored(town).bakery!
  precondition(
    shop.sourdoughs > 6 && shop.firstSourdough?.starter == shop.starters.first
      && shop.firstShare != nil)
  precondition(shop.ledger.contains("parcel 1"))
  let warm = shop.firstSourdough!
  let time = warm.bakedAt!
  precondition(warm.steam(at: time - 1) == 0 && warm.steam(at: time) == 1)
  precondition(warm.steam(at: time + 16) > 0 && warm.steam(at: time + 18) == 0)
  let fired = shop.lastBake!
  precondition(shop.ovenHeat(at: fired - 1) == 0 && shop.ovenHeat(at: fired) == 1)
  precondition(shop.ovenHeat(at: fired + 42) == 0.5 && shop.ovenHeat(at: fired + 84) == 0)
  print(
    "Bakery", shop.baked, "baked", shop.served, "served", shop.sourdoughs, "sourdough loaves",
    shop.firstShare!)
}
try testBakehouse()

func testMill() throws {
  var town = World(seed: 403)
  town.give("sourdough starter")
  var checkpoints = Set<String>()
  var tasted: Loaf?
  var first: Loaf?
  var carried = 0
  var millingStart: Double?
  var previousTask: MillTask?
  var years = Set<Int>()
  for _ in 0..<144000 {
    let old = town.mill!
    town.tick(0.2)
    let current = town.mill!
    precondition(current.flour + current.used == GrainMill.opening + current.delivered)
    precondition(current.used == town.bakery!.baked)
    if let t = current.task {
      let worker = town.people.first { $0.name == current.worker }!
      precondition(worker.activity == t.rawValue)
      if let cargo = t.cargo {
        precondition(worker.carrying && worker.load == cargo && worker.slot == nil)
      }
      if t == .haul { precondition(current.hopper?.received == nil) }
      if t == .cut || t == .sow {
        let row = current.row!
        precondition(worker.destination == GrainMill.stop(row, current.section))
        if t == .cut {
          for part in 0..<4 { precondition(current.cut(row, part) == (part < current.section)) }
        }
      }
      if t == .deliver { precondition(current.delivered == old.delivered) }
    }
    if let start = current.hopper?.received { millingStart = start }
    if old.hopper != nil && current.hopper == nil {
      precondition((town.time - millingStart!) * GrainMill.angularSpeed >= 2 * Double.pi)
      precondition(current.sacks.last?.received == millingStart)
    }
    if current.delivered != old.delivered {
      let lot = current.recent.last!
      precondition(
        previousTask == .deliver && old.worker == lot.courier && lot.delivered == town.day)
      precondition(lot.year == 0 || lot.sower != nil)
      precondition(town.people.first { $0.name == lot.courier }!.position == World.places["baking"])
      precondition(current.delivered - old.delivered == lot.portions)
      years.insert(lot.year)
      carried += 1
    }
    previousTask = current.task
    let mark = current.task?.rawValue ?? (current.hopper?.received != nil ? "grinding" : nil)
    if let mark, checkpoints.insert(mark).inserted {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(
        town.mill!.worker == current.worker && town.mill!.hopper == current.hopper
          && town.mill!.sacks == current.sacks)
    }
    if let loaf = current.firstLoaf {
      if first == nil { first = loaf }
      precondition(first == loaf)
    }
    if tasted == nil,
      let loaf = town.people.compactMap(\.lunchLoaf).first(where: {
        $0.flour?.sower != nil && $0.starter != nil
      })
    {
      tasted = try JSONDecoder().decode(Loaf.self, from: JSONEncoder().encode(loaf))
      precondition(tasted == loaf && loaf.label.contains(loaf.flour!.story.dropLast()))
    }
  }
  print("Mill", years.sorted(), carried, "sacks", town.mill!.flour, "left", tasted?.label ?? "none")
  precondition(checkpoints.count == 6 && years.count >= 5 && first != nil && tasted != nil)
  let resume = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  precondition(resume.mill!.history.contains(tasted!.label))
  var empty = World(seed: 14)
  empty.mill!.stores = []
  empty.bakery!.shelves[0] = nil
  empty.people[0].activity = "baking"
  empty.tick(0.1)
  precondition(empty.bakery!.baked == 0 && empty.bakery!.count == 11)
}
try testMill()

// A gait cycle is two steps, including a shorter final movement at a stop.
var footpath = World(seed: 403)
var loadedSteps = 0
var freeSteps = 0
for tick in 0..<6000 {
  let before = footpath.people
  footpath.tick(1.0 / 30)
  for (old, p) in zip(before, footpath.people) {
    let d = old.position.distance(p.position)
    let cycle = p.gaitCycle ?? 0
    precondition((0..<1).contains(cycle))
    if d == 0 {
      precondition(old.gaitCycle == p.gaitCycle)
      continue
    }
    let expected = ((old.gaitCycle ?? 0) + d / (2 * p.stepLength)).truncatingRemainder(
      dividingBy: 1)
    let diff = abs(cycle - expected)
    precondition(min(diff, 1 - diff) < 0.000001)
    if p.carrying { loadedSteps += 1 } else { freeSteps += 1 }
  }
  if tick == 2000 {
    let saved = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(footpath))
    precondition(saved.people.map(\.gaitCycle) == footpath.people.map(\.gaitCycle))
    footpath = saved
  }
}
precondition(loadedSteps > 0 && freeSteps > 0)
print("Walking samples", freeSteps, "carrying", loadedSteps)

func testConversations() throws {
  var town = World(seed: 403)
  town.give("sourdough starter")
  var resumed = false
  var seen = Set<String>()
  for _ in 0..<36000 {
    town.tick(0.1)
    for p in town.people {
      if let chat = town.conversation(with: p), !chat.preferences.isEmpty, !resumed {
        let peer = town.people.first { $0.name == chat.second }!
        precondition(town.conversation(with: peer) == chat)
        precondition(chat.speaker(at: town.time) == chat.first)
        precondition(
          chat.preferences.allSatisfy { note in
            town.people.first { $0.name == note.listener }!.life?.breadNotes?[note.speaker] == nil
          })
        town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
        for _ in 0..<26 { town.tick(0.1) }
        let restored = town.conversation(with: town.people.first(where: { $0.name == chat.first })!)
        precondition(restored == chat && restored?.speaker(at: town.time) == chat.second)
        for _ in 0..<26 { town.tick(0.1) }
        for note in chat.preferences {
          let listener = town.people.first(where: { $0.name == note.listener })!
          precondition(listener.life?.breadNotes?[note.speaker] == note)
          precondition(note.words == (note.speaker == chat.first ? chat.opening : chat.reply))
        }
        resumed = true
        break
      }
    }
    for loaf in town.bakery!.shelves.compactMap({ $0 }) {
      guard let note = loaf.inspiration else { continue }
      precondition(
        note.bread == loaf.kind && note.listener == loaf.baker && note.speaker == loaf.forFriend)
      let baker = town.people.first(where: { $0.name == note.listener })!
      precondition(baker.life?.breadNotes?[note.speaker] == note && loaf.label.contains(note.story))
      seen.insert(note.listener)
    }
  }
  let saved = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  precondition(resumed && !seen.isEmpty && saved.bakery?.rememberedLunch != nil)
  print("Conversations", seen.sorted(), saved.bakery!.rememberedLunch!)
}
try testConversations()

func testPennants() throws {
  var town = World(seed: 1)
  town.give("blue pigment")
  var phases = Set<String>()
  var trips = [Passage]()
  var completed = [Pennant]()
  for _ in 0..<180000 {
    let trip = town.crossing
    town.tick(0.2)
    guard let house = town.projects.first(where: { $0.isBoathouse }) else { continue }
    if trip?.companion != nil && trip?.launch != nil && town.crossing == nil {
      trips.append(house.passages!.last!)
    }
    let workers = town.people.filter { $0.pennantWork != nil }
    precondition(workers.count <= 1)
    if let person = workers.first, let task = person.pennantWork {
      precondition(task.trip.guest == person.name && trips.contains(task.trip))
      precondition(!completed.contains(where: { $0.maker == person.name }))
      precondition(person.carrying == (task.phase == .carrying))
      precondition((person.load == "pennant") == person.carrying)
      if task.phase == .rigging {
        precondition(person.position == person.destination && task.cloth?.raised == nil)
      }
      if phases.insert(task.phase.rawValue).inserted {
        town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
        let restored = town.people.first(where: { $0.name == person.name })!.pennantWork!
        precondition(
          restored.trip == task.trip && restored.phase == task.phase && restored.cloth == task.cloth
        )
      }
    }
    if let flags = house.pennants {
      for i in completed.indices where flags[i] != completed[i] {
        // Only an actual invitation or a completed crossing can alter an existing flag.
        if flags[i].offeredYear != completed[i].offeredYear {
          precondition(town.crossing?.returningFavour == true && town.crossing?.rower == flags[i].maker)
          precondition(town.crossing?.invited == flags[i].passage.rower && flags[i].offeredYear == town.year)
          completed[i].offeredYear = town.year
        }
        if let back = flags[i].returnTrip, completed[i].returnTrip == nil {
          precondition(trip?.returningFavour == true && trip?.companion == back.guest)
          precondition(town.crossing == nil && back == trips.last && back.rower == flags[i].maker)
          precondition(back.guest == flags[i].passage.rower && back.turningPoint == "the lily beds")
          completed[i].returnTrip = back
        }
        precondition(flags[i] == completed[i])
      }
    }
    if let flags = house.pennants, flags.count > completed.count {
      let flag = flags.last!
      precondition(flags.dropLast().elementsEqual(completed) && flag.raised == town.day)
      let maker = town.people.first(where: { $0.name == flag.maker })!
      precondition(maker.activity == "watching the pennants" && maker.position.z == 1.93)
      precondition(
        flag.field == maker.coat
          && flag.edging == town.people.first(where: { $0.name == flag.passage.rower })!.coat)
      precondition(trips.contains(flag.passage) && flag.passage.guest == maker.name)
      completed = flags
    }
  }
  let saved = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  let house = saved.projects.first(where: { $0.isBoathouse })!
  print("Landing pennants", phases, completed.map(\.maker))
  precondition(phases.count == 3 && completed.count >= 2 && house.pennants == completed)
  precondition(Set(completed.map(\.maker)).count == completed.count)
  precondition(completed.allSatisfy { house.history.contains($0.story) })
  precondition(!house.passages!.contains(completed[0].passage))
}
try testPennants()

func testFishing() throws {
  var town = World(seed: 83)
  town.fishery = nil  // A save from before the pond had individual trout.
  town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  let original = Fishery().trout
  var visits = Array(repeating: Set<String>(), count: original.count)
  var caught = 0
  var repeatEncounters = 0
  var missed = false
  var resumed = Set<Bool>()
  for _ in 0..<180000 {
    let previous = town.fishery
    town.tick(0.2)
    guard let pond = town.fishery else { continue }
    var hooked = Set<Int>()
    for p in town.people {
      guard let cast = p.cast else { continue }
      precondition(p.activity == "fishing" && p.position.distance(p.destination) < 0.001)
      let phase = cast.phase(at: town.time)
      precondition((0...1).contains(phase) && cast.duration > 0)
      guard let fish = cast.fish else {
        if phase > 0.9 { missed = true }
        continue
      }
      precondition(hooked.insert(fish).inserted)
      if !cast.credited { precondition(pond.trout[fish].shyUntil <= cast.started) }
      if phase > 0.3 && resumed.insert(cast.credited).inserted {
        town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
        let restored = town.people.first { $0.name == p.name }!.cast!
        precondition(restored == cast && restored.phase(at: town.time) == phase)
        precondition(town.fishery == pond)
      }
    }
    precondition(pond.records.count == min(24, pond.catches))
    for record in pond.records.suffix(pond.catches - caught) {
      let fish = pond.trout[record.fish]
      let old = previous!.trout[record.fish]
      let angler = town.people.first { $0.name == record.angler }!
      precondition(angler.cast?.fish == record.fish && angler.cast?.credited == true)
      precondition(fish.name == original[record.fish].name && fish.pattern == old.pattern)
      precondition(
        record.time == town.time && record.length >= old.length && record.length == fish.length)
      precondition(old.shyUntil <= angler.cast!.started && fish.shyUntil > town.time)
      precondition(fish.catches == old.catches + 1 && record.note.contains(fish.name))
      precondition(angler.memories.contains(record.note) && pond.history.contains(record.note))
      let first = visits[record.fish].insert(record.angler).inserted
      precondition(record.recognized == !first)
      if !first { repeatEncounters += 1 }
      caught += 1
    }
    if caught > 24 && repeatEncounters > 0 && missed && resumed.count == 2 { break }
  }
  let saved = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  let pond = saved.fishery!
  precondition(pond == town.fishery)
  precondition(missed && resumed.count == 2 && repeatEncounters > 0)
  precondition(caught > 24 && pond.casts > caught && pond.catches == caught)
  precondition(pond.trout.reduce(0) { $0 + $1.catches } == caught)
  print("Pond releases", caught, "recognized trout", repeatEncounters)
}
try testFishing()
