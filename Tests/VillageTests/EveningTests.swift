import Foundation
import Village

func testEveningWalk() throws {
  var town = World(seed: 403)
  town.give("wildflower seeds")
  var resumed = false
  for _ in 0..<30000 {
    town.tick(0.1)
    if !resumed, let guest = town.people.first(where: { $0.life?.fireflyVisit?.firstFlash != nil }) {
      precondition(guest.activity == World.fireflyAction && guest.position.distance(guest.destination) < 0.01)
      precondition(guest.life?.evening == nil)
      precondition(town.meadow?.beds.last?.evening == nil)
      let saved = try JSONEncoder().encode(town)
      town = try JSONDecoder().decode(World.self, from: saved)
      precondition(town.people.first { $0.name == guest.name }?.life?.fireflyVisit == guest.life?.fireflyVisit)
      var left = town
      let index = left.people.firstIndex { $0.name == guest.name }!
      left.people[index].wait = 0
      for _ in 0..<24 { left.tick(0.1) }
      precondition(left.meadow?.beds.last?.evening == nil && left.people[index].life?.evening == nil)
      resumed = true
    }
    if let bed = town.meadow?.beds.last, let note = bed.evening {
      precondition(resumed && note.parcel == 1 && note.gardener == bed.gardener && note.variety == bed.variety)
      precondition(town.fireflies.contains { $0.patch == 3 && $0.answering && $0.glow > 0.46 })
      let visitor = town.people.first { $0.name == note.visitor }!
      precondition(visitor.life?.evening == note && visitor.memories.contains(note.story))
      precondition(town.chronicleEntries.contains { $0.text == note.story })
      precondition(town.meadow!.almanac.contains(note.story))
      for _ in 0..<450 { town.tick(0.1) }
      precondition(town.chronicleEntries.filter { $0.text == note.story }.count == 1)
      print("By the bank", note.time, note.story)
      return
    }
  }
  preconditionFailure("No reply observed in the planted bed")
}
