import Foundation
import Village

func testSwallow() throws {
  var town = World(seed: 403)
  var previous: SwallowVisit?
  var visits = 0
  var chats = 0
  var restored = false
  for _ in 0..<48000 {
    town.tick(0.1)
    if let site = town.projects.last, let job = site.installation, site.supplies[job.slot] == "shingles" {
      let roofer = town.people.first { $0.name == job.worker }!
      precondition(town.conversation(with: roofer) == nil)
    }
    let visit = town.swallowVisit
    if let visit {
      precondition(town.season == .spring || town.season == .summer)
      precondition(town.weather.drizzle < 0.15)
      if previous == nil { visits += 1 }
      if let previous { precondition(abs(visit.elapsed - previous.elapsed - 0.1) < 0.001) }
    }
    previous = visit
    if let last = town.fishery?.swallows?.last, last.time == town.time {
      precondition(visit?.perched == true)
      let person = town.people.first { $0.name == last.observer }!
      precondition(person.activity == "fishing" && person.memories.contains(last.note))
      precondition(town.fishery!.history.contains(last.note))
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(town.swallowVisit == visit && town.fishery?.swallows?.last == last)
    }
    if !restored,
      let speaker = town.people.first(where: { town.conversation(with: $0)?.swallow != nil }),
      let chat = town.conversation(with: speaker)
    {
      precondition(chat.first == chat.swallow?.observer)
      let listener = town.people.first { $0.name == chat.second }!
      precondition(town.swallowContext(listener) == nil)
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(town.people.filter { town.conversation(with: $0) == chat }.count == 2)
      restored = true
    }
    if restored, chats == 0, let last = town.fishery?.swallows?.last, let name = last.listener {
      let listener = town.people.first { $0.name == name }!
      precondition(town.swallowContext(listener)?.contains(last.observer) == true)
      if town.season == .autumn {
        precondition(town.swallowContext(listener)?.contains("next spring") == true)
      }
      precondition(listener.memories.contains { $0.contains("swallow") })
      precondition(town.chronicleEntries.filter { $0.title == "A visitor on the pier" }.count == 1)
      chats += 1
    }
  }
  precondition(visits > 5 && chats == 1 && town.fishery?.swallows?.count == 1)
  precondition(town.people.allSatisfy { town.swallowContext($0) == nil })
  print("Seasonal swallow circuits", visits, "saved pier conversation", chats)
}
