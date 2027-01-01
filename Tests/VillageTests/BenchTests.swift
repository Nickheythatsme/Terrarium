import Foundation
import Village

func testBench() throws {
  // No proposal, forced plans or prebuilt seats. Alden needs a real friendship,
  // a finished landing and a piece of timber before anyone can sit down.
  var town = World(seed: 608)
  let action = "sit by the pond"
  precondition(town.people.allSatisfy { !town.options(for: $0).contains(action) })
  var available = false
  var walked = false
  var shared = false

  func restored(_ world: World) throws -> World {
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    precondition(copy.benchVisits?.map(\.story) == world.benchVisits?.map(\.story))
    for (before, after) in zip(world.people, copy.people) {
      precondition(before.life?.benchSeat?.side == after.life?.benchSeat?.side)
      precondition(before.life?.benchSeat?.arrived == after.life?.benchSeat?.arrived)
      precondition(before.position == after.position && before.destination == after.destination)
      precondition(before.wait == after.wait && before.memories == after.memories)
    }
    return copy
  }

  for _ in 0..<144000 {
    town.tick(0.2)
    if !available && town.people.first(where: { $0.name == "Alden" })?.life?.made.isEmpty == false {
      available = town.people.contains { town.options(for: $0).contains(action) }
    }
    let reserved = town.people.filter { $0.life?.benchSeat != nil }
    guard !reserved.isEmpty else { continue }
    let sides = reserved.compactMap { $0.life?.benchSeat?.side }
    precondition(Set(sides).count == reserved.count && sides.allSatisfy { abs($0) == 1 })
    precondition(town.projects.contains { $0.isBoathouse && $0.completed != nil })
    let maker = town.people.first { $0.name == "Alden" }!
    let gifts = maker.life!.made.filter { $0.item == "carved bench" }
    precondition(!gifts.isEmpty && gifts.allSatisfy { $0.timber != nil })
    let visits = town.benchVisits ?? []
    for p in reserved {
      precondition(p.activity == "resting" && !p.carrying && p.slot == nil)
      let seat = p.life!.benchSeat!
      let goal = Point(World.benchPoint.x + seat.side * 0.33, World.benchPoint.z + 0.30)
      precondition(p.destination.distance(goal) < 0.001)
      guard let arrived = seat.arrived else {
        if !walked && p.position.distance(p.destination) > 0.25 {
          town = try restored(town)
          walked = true
        }
        continue
      }
      precondition(p.position.distance(p.destination) < 0.01)
      let records = visits.filter { $0.visitor == p.name && $0.arrived == arrived }
      precondition(records.count <= 1, "A single rest was logged twice")
      if town.time - arrived < 4.999 { precondition(records.isEmpty) }
      if town.time - arrived >= 6.1 { precondition(records.count == 1) }
    }

    let arrivals = reserved.compactMap { $0.life?.benchSeat?.arrived }
    guard arrivals.count == 2 else { continue }
    let overlap = town.time - arrivals.max()!
    if !shared && (1...3).contains(overlap) && reserved.allSatisfy({ $0.wait > 7 }) {
      town = try restored(town)
      shared = true
    }
    guard shared && overlap > 6.1 else { continue }
    for (person, other) in [(reserved[0], reserved[1]), (reserved[1], reserved[0])] {
      let record = visits.first {
        $0.visitor == person.name && $0.arrived == person.life!.benchSeat!.arrived
      }!
      precondition(record.companion == other.name && record.maker == maker.name)
      precondition(gifts.contains { $0.recipient == record.recipient && $0.day <= record.day })
      precondition(record.story.contains(person.name) && record.story.contains(other.name))
      precondition(
        person.memories.contains { $0.contains(other.name) && $0.lowercased().contains("bench") })
    }

    let conversation = town.conversation(with: reserved[0])!
    precondition(conversation == town.conversation(with: reserved[1]))
    let timber = gifts.first { $0.recipient == conversation.first }!.timber!
    precondition(conversation.reply.contains("hazel number " + String(timber.stool! + 1)))
    let closeness = reserved.map { $0.friends }
    // Restoring after the memory was formed must not credit the same visit again.
    town = try restored(town)
    for _ in 0..<10 { town.tick(0.2) }
    let listeners = town.people.filter { $0.life?.benchSeat != nil }
    precondition(listeners.map { $0.friends } == closeness)
    precondition(town.conversation(with: listeners[0]) == conversation)
    precondition(conversation.speaker(at: town.time) == conversation.second)
    for person in reserved {
      let matching = (town.benchVisits ?? []).filter {
        $0.visitor == person.name && $0.arrived == person.life!.benchSeat!.arrived
      }
      precondition(matching.count == 1 && matching[0].companion != nil)
    }
    precondition(available && walked)
    print("Shared bench", town.time, reserved.map(\.name))
    return
  }
  preconditionFailure("Neighbours never shared the finished bench")
}
