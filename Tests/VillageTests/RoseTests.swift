import Foundation
import Village

func testRoses() throws {
  var town = World(seed: 403)
  var steps = [String: Int]()
  var delivered = [String: Timber]()
  var restored = Set<Int>()
  var completed = Set<String>()
  var heard = Set<String>()
  var thanked = Set<String>()

  func reopen(_ village: World) throws -> World {
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(village))
    precondition(copy.projects.map(\.rose) == village.projects.map(\.rose))
    precondition(copy.coppice?.stock == village.coppice?.stock)
    for (before, after) in zip(village.people, copy.people) {
      precondition(after.roseWork?.site == before.roseWork?.site)
      precondition(after.roseWork?.stage == before.roseWork?.stage)
      precondition(after.roseWork?.phase == before.roseWork?.phase)
      precondition(after.load == before.load && after.timber == before.timber)
    }
    return copy
  }

  // Let the villagers decide which friendships to celebrate without a player plan.
  for _ in 0..<144_000 {
    town.tick(0.2)
    var busy = Set<String>()
    var save = false
    for person in town.people {
      if let chat = town.conversation(with: person), let site = chat.roseSite,
         heard.insert(site).inserted {
        let rose = town.projects.first { $0.name == site }!.rose!
        precondition(rose.noticed != nil && rose.thanked == nil)
        precondition(rose.friend == chat.first && rose.gardener == chat.second)
        save = true
      }
      guard let work = person.roseWork else { continue }
      precondition(busy.insert(work.site).inserted, "Two people reserved one rose")
      let house = town.projects.first { $0.name == work.site }!
      precondition(!house.isBoathouse && town.rooms.count == 4)
      precondition(work.stage == (house.rose?.stage ?? 0) + 1)
      // Two deliveries, each followed by work at the door. Training only needs a visit.
      let phase: Int
      switch work.phase {
      case .fetching: phase = 1
      case .hauling:
        phase = 2
        precondition(person.carrying && person.load != nil)
        if work.stage == 2 {
          guard let timber = person.timber else { preconditionFailure("Missing trellis timber") }
          delivered[work.site] = timber
        }
      case .working: phase = 3
      }
      precondition(work.stage < 3 || phase == 3)
      let step = work.stage == 3 ? 7 : 3 * (work.stage - 1) + phase
      let last = steps[work.site, default: 0]
      precondition(step == last || step == last + 1, "Skipped a rose delivery or fitting")
      steps[work.site] = step
      if restored.insert(step).inserted { save = true }
    }

    for house in town.projects {
      guard let rose = house.rose else { continue }
      precondition(!house.isBoathouse && house.name == rose.site)
      precondition(rose.gardener != rose.friend && rose.visits >= 3)
      precondition((house.regulars?[rose.friend] ?? 0) >= rose.visits)
      precondition((1...3).contains(rose.stage))
      let required = rose.stage == 3 ? 7 : rose.stage * 3
      precondition(steps[house.name, default: 0] >= required)
      if rose.stage == 1 {
        precondition(rose.timber == nil)
      } else {
        precondition(rose.timber != nil && rose.timber == delivered[house.name])
      }
      if let day = rose.thanked {
        precondition(heard.contains(house.name) && day >= rose.noticed!)
        thanked.insert(house.name)
      }
      guard rose.stage == 3, completed.insert(house.name).inserted else { continue }
      precondition(rose.story.contains(rose.friend) && rose.story.contains(rose.gardener))
      precondition(house.history.contains(rose.story))
      let spring = Double(town.year + 1) * 4800
      precondition(rose.flowering(at: spring + 1800))
      precondition(!rose.flowering(at: spring + 4200))
      precondition(rose.flowering(at: spring + 4800 + 1800))
      save = true
    }
    if save { town = try reopen(town) }
    if completed.count == 3 && !thanked.isEmpty { break }
  }
  precondition(!completed.isEmpty && restored.count == 7 && !thanked.isEmpty)
  print("Trained climbing roses", completed.sorted())
}
