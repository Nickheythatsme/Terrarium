import Foundation
import Village

func testFireflies() throws {
  var town = World(seed: 403)
  func at(_ time: Double) -> [Firefly] {
    town.time = time
    return town.fireflies
  }

  let spring = at(200)
  precondition(spring.count == 16 && spring.contains { $0.patch == nil })
  precondition(Set(spring.compactMap(\.patch)) == Set(town.meadow!.beds.indices))
  var neighbour = World(seed: 404)
  neighbour.time = town.time
  precondition(neighbour.fireflies != spring)
  let seed = town.seed
  precondition(town.fireflies == spring && town.seed == seed)
  precondition(at(900).isEmpty)
  precondition(!at(1400).isEmpty && town.season == .summer)
  precondition(at(1600).isEmpty && town.weather.drizzle >= 0.36)
  let autumn = at(2980)
  precondition(town.season == .autumn && !autumn.isEmpty && autumn.allSatisfy { $0.glow < 0.15 })
  precondition(at(3900).isEmpty && town.season == .winter)

  // A complete exchange must have two distinct, ordered flashes. Check
  // across several cycles, including a save between the call and reply.
  var calls = [Double]()
  var replies = [Double]()
  var previous = [Firefly]()
  var saved = false
  for i in 0...600 {
    let lights = at(180 + Double(i) / 25)
    precondition(lights.count == spring.count && lights.count <= 24)
    for (a, b) in zip(previous, lights) {
      precondition(a.pair == b.pair && a.answering == b.answering)
      precondition(a.point.distance(b.point) < 0.02 && abs(a.height - b.height) < 0.02)
      precondition((0...1).contains(b.glow) && b.height > 0 && b.height < 1.1)
      if b.pair == 0 && a.glow <= 0.65 && b.glow > 0.65 {
        if b.answering { replies.append(town.time) } else { calls.append(town.time) }
      }
    }
    if !saved, let call = calls.first, town.time - call > 1 {
      town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(town.fireflies == lights)
      saved = true
    }
    previous = lights
  }
  precondition(saved && calls.count >= 3)
  for call in calls.dropLast() {
    let answers = replies.filter { (1.2...2.1).contains($0 - call) }
    precondition(answers.count == 1)
  }

  // A packet earns its own pair only once a villager sows it and the bed blooms.
  town = World(seed: 403)
  town.give("wildflower seeds")
  for _ in 0..<6000 {
    town.tick(0.1)
    if town.meadow!.beds.contains(where: { $0.seeds != nil }) { break }
  }
  let beds = town.meadow!.beds
  guard let index = beds.firstIndex(where: { $0.seeds?.serial == 1 }) else {
    preconditionFailure("Missing sown flower bed")
  }
  let bed = beds[index]
  precondition(bed.gardener != nil && bed.bloom(at: town.time) == 0)
  precondition(!town.fireflies.contains { $0.patch == index })
  let summer = at(1400)
  let visitors = summer.filter { $0.patch == index }
  precondition(visitors.count == 2 && Set(visitors.map(\.answering)) == [false, true])
  precondition(visitors.allSatisfy { $0.point.distance(bed.place) < 0.5 })
  var original = World(seed: 403)
  original.time = town.time
  precondition(summer.filter { $0.patch != index } == original.fireflies)
  let restored = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
  precondition(restored.fireflies == summer)
}
