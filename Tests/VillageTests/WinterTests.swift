import Foundation
import Village

func testWinterLights() throws {
  var town = World(seed: 2)
  town.give("blue pigment")
  var resumed = Set<String>()
  var litYears = Set<Int>()
  var displayed = [WinterLamp]()
  var started = [String: WinterLamp]()
  var carried = Set<String>()
  var hanging = Set<String>()
  var planned = false
  var firstStory: String?

  func roundTrip(_ world: World) throws -> World {
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    precondition(copy.winterLights == world.winterLights)
    precondition(copy.chronicleEntries == world.chronicleEntries)
    for (p, q) in zip(world.people, copy.people) {
      precondition(p.lampWork?.lamp == q.lampWork?.lamp && p.lampWork?.phase == q.lampWork?.phase)
      precondition(p.position == q.position && p.destination == q.destination && p.route == q.route)
    }
    return copy
  }

  for step in 0..<120_000 {
    // Try a valid model plan in a copy. The village below still has to
    // carry out the entire tradition on its own.
    if !planned, town.season == .winter, town.year >= 2 {
      for i in town.people.indices {
        let p = town.people[i]
        guard p.position == p.destination, p.wait < 0.6, let choice = town.lampAction(p) else {
          continue
        }
        precondition(town.options(for: p).contains(choice))
        var branch = town
        branch.people[i].plan = choice
        for _ in 0..<5 { branch.tick(0.2) }
        if branch.people[i].lampWork?.phase == .crafting {
          planned = true
          break
        }
      }
    }
    town.tick(0.2)
    guard town.season == .winter && town.year >= 2 else {
      precondition(town.winterLights.isEmpty && town.people.allSatisfy { $0.lampWork == nil })
      if step % 300 == 0 { precondition(town.people.allSatisfy { town.lampAction($0) == nil }) }
      if !displayed.isEmpty {
        precondition(town.season == .spring)
        precondition(town.chronicleEntries.contains { $0.text.contains(firstStory!) })
        displayed.removeAll()
        started.removeAll()
        carried.removeAll()
        hanging.removeAll()
      }
      continue
    }
    for p in town.people {
      guard let work = p.lampWork else {
        precondition(p.load != "winter lantern")
        continue
      }
      let lamp = work.lamp
      precondition(lamp.maker == p.name && lamp.friend != p.name && lamp.year == town.year)
      precondition(!displayed.contains { $0.maker == p.name })
      precondition(p.carrying == (work.phase == .carrying))
      precondition((p.load == "winter lantern") == p.carrying)
      switch work.phase {
      case .crafting:
        precondition(!carried.contains(p.name))
        started[p.name] = lamp
      case .carrying:
        precondition(started[p.name] == lamp)
        carried.insert(p.name)
      case .hanging:
        precondition(carried.contains(p.name) && p.position == p.destination)
        hanging.insert(p.name)
      }
      if resumed.insert(String(describing: work.phase)).inserted {
        town = try roundTrip(town)
      }
    }
    let lights = town.winterLights
    precondition(displayed.allSatisfy { lights.contains($0) })
    for lamp in lights where !displayed.contains(lamp) {
      precondition(hanging.contains(lamp.maker) && started[lamp.maker] == lamp)
      precondition(!displayed.contains { $0.maker == lamp.maker || $0.point == lamp.point })
      let maker = town.people.first { $0.name == lamp.maker }!
      let friend = town.people.first { $0.name == lamp.friend }!
      precondition(maker.lampWork == nil && town.lampAction(maker) == nil)
      precondition(friend.coat == lamp.colour && ["star", "leaf", "wave"].contains(lamp.motif))
      precondition(
        town.chronicleEntries.contains { $0.day == town.day && $0.text.contains(lamp.story) })
      if litYears.insert(town.year).inserted {
        firstStory = lamp.story
        town = try roundTrip(town)
      }
      displayed.append(lamp)
    }
    precondition(displayed.count == lights.count)
  }
  precondition(planned && resumed.count == 3 && litYears.count >= 2)
  print("Winter lanterns resumed through all phases, winters", litYears.sorted())
}
