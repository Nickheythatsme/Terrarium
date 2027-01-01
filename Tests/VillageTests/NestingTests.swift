import Foundation
import Village

func testNesting() throws {
  var town = World(seed: 403)
  town.give("blue pigment")
  var phases = [ShelfTask.Phase]()
  var source: Timber?
  var idea: SwallowSighting?
  var arrivals = [Double]()
  var sawOffer = false
  var fitted = false

  func restored(_ original: World) throws -> World {
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(original))
    precondition(copy.coppice?.stock == original.coppice?.stock)
    precondition(copy.swallowVisit == original.swallowVisit)
    precondition(copy.projects.map(\.shelf) == original.projects.map(\.shelf))
    for (before, after) in zip(original.people, copy.people) {
      precondition(before.shelfTask?.phase == after.shelfTask?.phase)
      precondition(before.shelfTask?.sighting == after.shelfTask?.sighting)
      precondition(before.timber == after.timber && before.load == after.load)
      precondition(before.destination == after.destination && before.wait == after.wait)
    }
    return copy
  }

  for _ in 0..<100_000 {
    let stock = town.coppice?.stock ?? []
    town.tick(0.1)
    if let visit = town.swallowVisit, visit.shelf {
      precondition(!(town.fishery?.swallows ?? []).contains { $0.time == town.time })
    }
    guard let site = town.projects.first(where: { $0.isBoathouse }) else { continue }
    let workers = town.people.filter { $0.shelfTask != nil }
    precondition(workers.count <= 1)
    if let worker = workers.first, let task = worker.shelfTask {
      precondition(site.addition?.finished != nil && site.shelf == nil)
      precondition(town.people.allSatisfy { town.shelfIdea($0) == nil })
      if phases.isEmpty {
        precondition(sawOffer && task.phase == .cutting)
        precondition(task.sighting.listener == worker.name && task.sighting.observer != worker.name)
        precondition(town.fishery?.swallows?.contains(task.sighting) == true)
        precondition(task.sighting.time < town.time)
        precondition(worker.timber != nil && worker.timber == stock.first)
        precondition(town.coppice?.stock == Array(stock.dropFirst()))
        source = worker.timber
        idea = task.sighting
      }
      precondition(task.sighting == idea && worker.timber == source)
      precondition(worker.carrying == (task.phase == .carrying))
      if phases.last != task.phase {
        switch task.phase {
        case .cutting: precondition(worker.destination == World.timber)
        case .carrying:
          precondition(
            worker.position.distance(World.timber) < 0.001 && worker.load == "shelf boards")
        case .fitting:
          precondition(worker.position.distance(worker.destination) < 0.001 && worker.load == nil)
        }
        phases.append(task.phase)
        town = try restored(town)
      }
    } else if let shelf = site.shelf {
      precondition(town.people.allSatisfy { town.shelfIdea($0) == nil })
      if !fitted {
        precondition(phases == [.cutting, .carrying, .fitting])
        let maker = town.people.first { $0.name == shelf.maker }!
        precondition(
          shelf.sighting == idea && shelf.maker == idea?.listener && shelf.trim == maker.coat)
        precondition(maker.timber == nil && !maker.carrying && maker.load == nil)
        precondition(shelf.timber == source && shelf.timber.cutter != nil)
        precondition(shelf.stage == 2 && shelf.fitted == town.time)
        precondition(
          site.history.contains(shelf.history) && shelf.history.contains(shelf.timber.origin))
        precondition(town.chronicleEntries.filter { $0.text == shelf.history }.count == 1)
        town = try restored(town)
        fitted = true
      }
      if shelf.visits.count != arrivals.count {
        guard let visit = town.swallowVisit, visit.shelf, visit.perched,
          visit.elapsed >= 10.5, visit.started > shelf.fitted, !arrivals.contains(visit.started)
        else { preconditionFailure("Nest changed without a new swallow delivery") }
        arrivals.append(visit.started)
        precondition(shelf.visits == arrivals && shelf.stage == 2 + arrivals.count)
        if arrivals.count == 1 {
          // Replay the same cast with and without the shelf. A bird under
          // the eaves must not count as sitting beside the fishing line.
          for onShelf in [true, false] {
            var sample = town
            sample.fishery = Fishery()
            if !onShelf {
              sample.projects[sample.projects.firstIndex(where: { $0.isBoathouse })!].shelf = nil
            }
            var angler = sample.people[0]
            angler.cast = nil
            angler.position = Point(-3.7, 4.85)
            angler.destination = angler.position
            angler.activity = "fishing"
            angler.wait = 10
            sample.angle(&angler)
            sample.time += 3
            sample.angle(&angler)
            precondition(sample.swallowVisit?.shelf == onShelf)
            precondition((sample.fishery?.swallows?.count ?? 0) == (onShelf ? 0 : 1))
          }
        }
        town = try restored(town)
      }
    } else if !sawOffer,
      let person = town.people.first(where: { $0.cutting == nil && town.shelfIdea($0) != nil })
    {
      precondition(town.options(for: person).contains(NestShelf.action))
      sawOffer = true
    }
  }
  let shelf = town.projects.first(where: { $0.isBoathouse })!.shelf!
  precondition(fitted && arrivals.count == 3 && shelf.stage == 5)
  precondition(shelf.history.contains("lined its nest with straw"))
  precondition(town.chronicleEntries.filter { $0.text == shelf.history }.count == 1)
  print("Swallow shelf", shelf.maker, shelf.timber.origin, "nest deliveries", arrivals.count)
}
