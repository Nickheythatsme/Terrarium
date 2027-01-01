import Foundation
import Village

func testSuppers() throws {
  var town = World(seed: 61)
  town.proposal = "Honeysuckle Lodge"
  town.nextCouncil = 0
  for _ in 0..<15_000 {
    town.tick(0.1)
    if town.projects.first?.completed != nil { break }
  }
  guard let lodge = town.projects.first, lodge.name == "Honeysuckle Lodge", lodge.completed != nil
  else { preconditionFailure("The supper needs an open lodge") }

  // Keep the real building but clear errands and previous conversations. Start
  // on a five-second boundary so the first meeting is exactly five seconds away.
  town.people = World(seed: 61).people
  town.time = ceil(town.time / 5) * 5
  town.nextCouncil = town.time + 120
  for i in town.people.indices {
    town.people[i].wait = 110
    if i < 2 {
      let place = Point(lodge.site.x + Double(i) * 0.55, lodge.site.z + 1.32)
      town.people[i].activity = "sharing supper"
      town.people[i].position = place
      town.people[i].destination = place
    } else {
      town.people[i].activity = "resting"
    }
  }

  func advance(_ town: inout World, seconds: Int) {
    for _ in 0..<(seconds * 8) { town.tick(0.125) }
  }
  func restored(_ town: World) throws -> World {
    try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  }

  advance(&town, seconds: 4)
  precondition(town.conversation(with: town.people[0]) == nil)
  advance(&town, seconds: 1)
  guard let chat = town.conversation(with: town.people[0]), let plate = chat.plate else {
    preconditionFailure("No plate proposed over supper")
  }
  precondition(chat.started == town.time && plate.day == town.day)
  let coats = Dictionary(uniqueKeysWithValues: town.people.prefix(2).map { ($0.name, $0.coat) })
  precondition(plate.first != plate.second && coats[plate.first] == plate.firstColour)
  precondition(coats[plate.second] == plate.secondColour && !plate.pattern.isEmpty)
  advance(&town, seconds: 2)
  town = try restored(town)
  for guest in town.people.prefix(2) { precondition(town.conversation(with: guest) == chat) }
  precondition(town.projects[0].plates?.isEmpty ?? true)

  var interrupted = town
  interrupted.people[1].activity = "walking"
  interrupted.people[1].destination = World.places["walking"]!
  advance(&interrupted, seconds: 3)
  precondition(interrupted.people[0].position.distance(interrupted.people[1].position) > 1)
  precondition(interrupted.projects[0].plates?.isEmpty ?? true)

  advance(&town, seconds: 1)
  precondition(town.projects[0].plates?.isEmpty ?? true)
  advance(&town, seconds: 1)
  precondition(town.projects[0].plates == [plate])
  let history = town.projects[0].history
  precondition(
    history.contains(plate.first) && history.contains(plate.second)
      && history.contains(plate.pattern))
  for guest in town.people.prefix(2) {
    precondition(guest.memories.contains { $0.contains(plate.pattern) })
  }

  // Let the same pair talk again after the normal conversation cooldown.
  town = try restored(town)
  advance(&town, seconds: 76)
  precondition(town.projects[0].plates == [plate])

  town.time += 4800
  town.nextCouncil = town.time + 120
  town = try restored(town)
  advance(&town, seconds: 10)
  let renewed = town.projects[0].plates!
  precondition(renewed.count == 1 && renewed[0].reunions == [town.day])
  precondition(renewed[0].day == plate.day && renewed[0].pattern == plate.pattern)
  precondition(town.projects[0].history.contains("added gold"))
}
