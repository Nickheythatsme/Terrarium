import Foundation
import Village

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
    let before = town.people.map(\.carrying)
    town.tick(0.1)
    let after = town.people.map(\.carrying)
    delivered += zip(before, after).filter { $0 && !$1 }.count
    for p in town.people where p.position.z > 1.1 {
      precondition(abs(p.position.x + 4) < 0.61)
    }
    if tick == 1627 {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    }
  }
  precondition(town.projects.first?.name == "Orchard Cottage")
  precondition(town.projects.count == 4 && town.projects.last?.completed != nil)
  precondition(delivered == 64)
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
  for step in 0..<144000 {
    night.tick(0.2)
    if step == 24000 { night.give("blue pigment") }
    if !savedBasket && night.people.contains(where: { $0.basket != nil }) {
      night = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(night))
      savedBasket = true
    }
    if !savedFeast && night.orchard?.feast != nil {
      night = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(night))
      savedFeast = true
    }
  }
  let orchard = night.orchard!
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
