import Foundation
import Village

func testThanks() throws {
  var town = World(seed: 2)
  town.give("blue pigment")
  var discoveries = [WinterLamp]()
  var exchanges = [Conversation]()
  var completed = [WinterLamp]()
  var saves = Set<String>()

  func restored(_ world: World) throws -> World {
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    precondition(copy.noticedLights == world.noticedLights)
    precondition(copy.thankedLights == world.thankedLights)
    for (before, after) in zip(world.people, copy.people) {
      precondition(world.conversation(with: before) == copy.conversation(with: after))
      precondition(before.memories == after.memories)
    }
    return copy
  }

  for _ in 0..<120_000 {
    // The village must make and discover its own dedications. No forced meetings.
    let positions = town.people.map(\.position)
    town.tick(0.2)
    guard town.year >= 2 else { continue }
    let seen = town.noticedLights
    let thanked = town.thankedLights
    for lamp in seen where !discoveries.contains(lamp) {
      let i = town.people.firstIndex { $0.name == lamp.friend }!
      precondition(town.winterLights.contains(lamp))
      // Discovery is sampled before movement within this tick.
      precondition(positions[i].distance(lamp.point) < 1.19)
      discoveries.append(lamp)
      if saves.insert("discovery").inserted { town = try restored(town) }
    }

    for person in town.people {
      guard let chat = town.conversation(with: person), let lamp = chat.dedication else { continue }
      precondition(seen.contains(lamp) && !thanked.contains(lamp))
      precondition(chat.first == lamp.friend && chat.second == lamp.maker)
      guard person.name == lamp.friend else { continue }
      let maker = town.people.first { $0.name == lamp.maker }!
      precondition(town.conversation(with: maker) == chat && maker.position.distance(person.position) < 1)
      if !exchanges.contains(chat) {
        precondition(!exchanges.contains { $0.dedication == lamp }, "Repeated lantern thanks")
        exchanges.append(chat)
      }
      let elapsed = town.time - chat.started
      let opening = elapsed < Conversation.duration / 2
      precondition(chat.speaker(at: town.time) == (opening ? lamp.friend : lamp.maker))
      precondition(chat.line(at: town.time) == (opening ? chat.opening : chat.reply))
      let phase = opening ? "opening" : "reply"
      if elapsed >= (opening ? 1.0 : 3.0), saves.insert(phase).inserted {
        town = try restored(town)
      }
    }
    for lamp in thanked {
      precondition(seen.contains(lamp) && thanked.filter { $0 == lamp }.count == 1)
      guard !completed.contains(lamp) else { continue }
      let chat = exchanges.first { $0.dedication == lamp }!
      precondition(town.time >= chat.started + Conversation.duration)
      let story = lamp.friend + " thanked " + lamp.maker + " for the " + lamp.motif + " lantern."
      for name in [lamp.friend, lamp.maker] {
        let person = town.people.first { $0.name == name }!
        precondition(person.memories.contains(story))
        precondition(!town.pendingThanks(person).contains(lamp))
      }
      precondition(town.chronicleEntries.contains {
        $0.text.contains(story) && $0.text.contains(chat.opening) && $0.text.contains(chat.reply)
      })
      completed.append(lamp)
      if saves.insert("thanks").inserted { town = try restored(town) }
    }
    // Conversation resolution runs on the next whole second after the final line.
    for chat in exchanges where town.time > chat.started + Conversation.duration + 1.2 {
      precondition(completed.contains(chat.dedication!))
    }
  }
  precondition(saves.count == 4 && !completed.isEmpty)
  print("Lantern discoveries", discoveries.count, "completed exchanges", completed.count)
}
