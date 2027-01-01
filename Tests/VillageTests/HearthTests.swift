import Foundation
import Village

func testHearth() throws {
  func reopen(_ world: World) throws -> World {
    var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    copy.resumeVisit()
    return copy
  }

  var world = World(seed: 1)
  var first = [String: (keeper: String, day: Int, lit: Double)]()
  var visitors = [String: Set<String>]()
  var installing = Set<String>()
  var styles = [String: Hearth.Style]()
  for _ in 0..<48000 {
    world.tick(0.2)
    for i in world.projects.indices {
      let site = world.projects[i]
      if site.isBoathouse {
        precondition(site.hearth == nil)
        continue
      }
      guard let hearth = site.hearth else { preconditionFailure("Missing hearth plan") }
      if let style = styles[site.name] {
        precondition(hearth.style == style)
      } else {
        styles[site.name] = hearth.style
      }
      if site.installation?.slot == 11 && installing.insert(site.name).inserted {
        world = try reopen(world)
        precondition(world.projects[i].hearth?.style == hearth.style)
        precondition(world.projects[i].hearth?.firstFire == nil)
      }
      if site.completed == nil {
        precondition(hearth.firstFire == nil && hearth.heat(at: world.time) == 0)
        continue
      }
      if let original = first[site.name] {
        precondition(hearth.firstFire?.lit == original.lit)
        precondition(hearth.firstFire?.keeper == original.keeper)
        precondition(hearth.firstFire?.day == original.day)
        continue
      }
      for p in world.people where p.activity == site.custom && p.position.distance(p.destination) < 0.01 {
        visitors[site.name, default: []].insert(p.name)
      }
      guard let fire = hearth.firstFire else { continue }
      precondition(visitors[site.name]?.contains(fire.keeper) == true)
      precondition(fire.day == 1 + Int(fire.lit / 1200) && fire.lit <= world.time)
      guard let stone = site.deliveries?.first(where: { $0.slot == 11 }),
        let placed = stone.installedAt else { preconditionFailure("No installed chimney stone") }
      precondition(stone.material == "stone" && placed <= fire.lit)
      precondition(site.hearthStory?.contains(fire.keeper) == true)

      // Sample the snapshot alone so subsequent visitors cannot stoke the fire.
      let curve = (0...300).map { hearth.heat(at: fire.lit + Double($0)) }
      precondition(curve.allSatisfy { $0.isFinite && (0...1).contains($0) })
      precondition(hearth.heat(at: fire.lit - 1) == 0 && curve.max()! > curve[0] && curve.last == 0)
      first[site.name] = (fire.keeper, fire.day, fire.lit)
      world = try reopen(world)
      let restored = world.projects[i]
      precondition(restored.hearthStory == site.hearthStory)
      precondition(restored.hearth?.firstFire?.lit == fire.lit)
      precondition(restored.hearth?.heat(at: fire.lit + 8) == curve[8])
    }
    if world.grownTown && first.count == 3 && world.time > first.values.map(\.lit).max()! + 300 {
      break
    }
  }
  precondition(world.grownTown && first.count == 3 && installing == Set(first.keys))
  precondition(world.time > first.values.map(\.lit).max()! + 300)
  print("First fires", first.keys.sorted().map { $0 + " · " + first[$0]!.keeper })
}

func testAppleWood() throws {
  var world = World(seed: 1)
  world.give("apple seeds")
  var savedBasket = false
  var savedCarrier = false
  var savedFire = false
  var gifted: String?
  var count = 0
  for _ in 0..<24000 {
    world.tick(0.2)
    guard let grove = world.orchard, grove.harvests > 0 else { continue }
    let bundles = world.people.compactMap(\.kindling)
    let rack = grove.prunings ?? []
    let burning = world.projects.compactMap(\.hearth).reduce(0) { $0 + max(0, $1.fires - 1) }
    precondition(grove.harvests == burning + bundles.count + rack.count)
    precondition(Set(bundles + rack).count == bundles.count + rack.count)
    count = burning
    var restore = false
    if !savedBasket && world.people.contains(where: { $0.kindling != nil && $0.basket != nil }) {
      savedBasket = true
      restore = true
    }
    if !savedCarrier, let person = world.people.first(where: {
      $0.kindling?.contains("your apple seeds") == true && $0.basket == nil
    }) {
      gifted = person.kindling
      savedCarrier = true
      restore = true
    }
    if let gifted, !savedFire, let site = world.projects.first(where: { $0.hearth?.latest?.fuel == gifted }) {
      precondition(site.hearthStory!.contains(gifted) && !rack.contains(gifted) && !bundles.contains(gifted))
      savedFire = true
      restore = true
    }
    if restore {
      world = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
      world.resumeVisit()
      precondition(world.people.compactMap(\.kindling) == bundles)
      precondition((world.orchard?.prunings ?? []) == rack)
    }
  }
  precondition(savedBasket && savedCarrier && savedFire && count > 1)
  print("From the orchard to", count, "fires", gifted!)
  for i in world.projects.indices { world.projects[i].hearth = nil }
  world = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
  world.resumeVisit()
  precondition(world.projects.filter { !$0.isBoathouse }.allSatisfy {
    $0.hearth?.inherited == true && $0.hearth?.firstFire == nil
  })
  for span in [Design.Span.compact, .generous] {
    var town = World(seed: 1)
    town.proposal = "Orchard Cottage"
    town.proposedDesign = Design(eaves: .carved, roof: .moss, span: span, chimney: .twin)
    for _ in 0..<300 { town.tick(0.2) }
    precondition(town.projects.first?.hearth?.style == (span == .compact ? .cowl : .twin))
  }
}
