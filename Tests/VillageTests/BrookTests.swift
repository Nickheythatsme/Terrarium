import Foundation
import Village

func testBrook() throws {
  var town = World(seed: 2)
  town.give("blue pigment")
  var saves = Set<String>()
  var sightings = [BrookNote]()
  var chats = [Conversation]()
  var guided = 0

  func restored(_ world: World) throws -> World {
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    precondition(copy.brookNotes == world.brookNotes && copy.time == world.time)
    for (a, b) in zip(world.people, copy.people) {
      precondition(a.position == b.position && a.destination == b.destination && a.route == b.route)
      precondition(a.activity == b.activity && a.wait == b.wait)
      precondition(a.life?.brookTip == b.life?.brookTip && a.life?.lastDarter == b.life?.lastDarter)
      precondition(world.conversation(with: a) == copy.conversation(with: b))
    }
    return copy
  }

  for _ in 0..<150_000 {
    town.tick(0.2)
    guard town.year >= 1 else { continue }
    for p in town.people {
      if let chat = town.conversation(with: p), let source = chat.sighting, p.name == chat.second {
        precondition(sightings.contains(source) && source.observer == chat.first)
        precondition(p.life?.brookTip != source)
        if !chats.contains(chat) { chats.append(chat) }
        if saves.insert("chat").inserted { town = try restored(town) }
      }
      guard p.activity == World.brookAction else { continue }
      precondition(p.destination.distance(World.brookPoint) < 0.01)
      guard p.life?.lastDarter?.year != town.year else { continue }
      let phase = p.position.distance(World.brookPoint) < 0.01 ? "waiting" : "walking"
      if saves.insert(phase).inserted { town = try restored(town) }
    }
    guard let note = town.brookNotes.last, note.time == town.time else { continue }
    let observer = town.people.first { $0.name == note.observer }!
    precondition(observer.activity == World.brookAction && observer.life?.lastDarter == note)
    precondition(observer.position.distance(World.brookPoint) < 0.01)
    precondition(observer.destination.distance(World.brookPoint) < 0.01)
    precondition(town.darter(0).flight > 0.5 && town.darter(0).activity > 0.7)
    precondition(!sightings.contains { $0.observer == note.observer && $0.year == note.year })
    precondition(observer.memories.contains(note.story))
    if let guide = note.guide {
      precondition(guide != note.observer && observer.life?.brookTip == nil)
      precondition(chats.contains { chat in
        chat.first == guide && chat.second == note.observer && chat.sighting?.year == note.year
          && chat.started + Conversation.duration < note.time
      })
      guided += 1
    }
    sightings.append(note)
    if saves.insert("sighting").inserted { town = try restored(town) }
  }
  precondition(saves.count == 4 && guided > 0)
  print("Brook sightings", sightings.count, "after a tip", guided)
}
