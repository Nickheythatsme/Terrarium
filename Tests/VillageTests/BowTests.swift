import Foundation
import Village

func testBow() throws {
  func restored(_ world: World) throws -> World {
    try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
  }

  var town = World(seed: 1)
  town.give("blue pigment")
  var reserved: Timber?
  var carrier: String?
  var hauled = false
  var fitting = false
  for _ in 0..<48000 {
    let stock = town.coppice?.stock ?? []
    town.tick(0.1)
    guard let site = town.projects.last, site.isBoathouse else { continue }
    if site.completed != nil { break }
    precondition(site.bowMark == nil)
    if let worker = town.people.first(where: { $0.load == "blue hull planks" }) {
      precondition(worker.slot == site.supplies.count - 1)
      if carrier == nil {
        // Paint left over from the roof must still cost a length of wood.
        precondition(!worker.carrying && worker.destination == World.timber)
        precondition(worker.timber != nil && worker.timber == stock.first)
        precondition(town.coppice?.stock == Array(stock.dropFirst()))
        carrier = worker.name
        reserved = worker.timber
        town = try restored(town)
        let saved = town.people.first { $0.name == worker.name }
        precondition(saved?.timber == reserved && saved?.slot == worker.slot)
        precondition(town.coppice?.stock == Array(stock.dropFirst()))
      }
      precondition(worker.name == carrier && worker.timber == reserved)
      if worker.carrying && !hauled {
        precondition(abs(worker.destination.x - site.site.x) < 0.001)
        town = try restored(town)
        let saved = town.people.first { $0.name == worker.name }
        precondition(saved?.carrying == true && saved?.timber == reserved)
        hauled = true
      }
    }
    if !fitting, site.installation?.slot == site.supplies.count - 1 {
      let planks = site.deliveries?.first { $0.material == "blue hull planks" }
      precondition(hauled && planks?.timber == reserved && planks?.installedAt == nil)
      town = try restored(town)
      precondition(town.projects.last?.bowMark == nil)
      fitting = true
    }
  }

  town = try restored(town)
  guard fitting, let wood = reserved, let site = town.projects.last, site.isBoathouse,
    site.completed != nil, let mark = site.bowMark,
    let index = site.deliveries?.firstIndex(where: { $0.material == "blue hull planks" }),
    let load = site.deliveries?[index], let installer = load.installedBy
  else { preconditionFailure("Expected the village to launch a painted skiff") }
  precondition(load.installedAt != nil && load.timber == wood)
  precondition(mark.leaves == (wood.stool.map { $0 + 1 } ?? 0) && mark.cutter == wood.cutter)
  precondition(mark.carrier == carrier && load.worker == carrier && mark.maker == installer)
  precondition(mark.tint.count == 6 && mark.tint.allSatisfy { $0.isHexDigit })
  precondition(town.landingStory.contains { $0.text.contains(mark.story) })

  // Previously a painted hull could arrive without a timber reservation.
  // Do not infer its cutter or stool from the rest of the building.
  let last = town.projects.count - 1
  town.projects[last].deliveries![index].timber = Coppice().stock.first
  let oldStock = town.projects[last].bowMark
  precondition(oldStock?.leaves == 0 && oldStock?.cutter == nil)
  precondition(oldStock?.story.contains("plain crest") == true)
  town.projects[last].deliveries![index].timber = nil
  let legacy = try restored(town)
  precondition(legacy.projects[last].bowMark == nil)
  precondition(!legacy.landingStory.contains { $0.text.contains(mark.story) })
}
