import Foundation
import Village

func testMallards() throws {
  var world = World(seed: 1)
  world.give("blue pigment")
  var previous = [world.mallard(0), world.mallard(1)]
  var dives = [0, 0], departures = 0, resumed = false
  var nearest = Double.infinity
  var encounter: MallardEncounter?
  for step in 0..<48000 {
    world.tick(0.1)
    let pair = [world.mallard(0), world.mallard(1)]
    precondition(pair[0].point.distance(pair[1].point) > 0.46)
    for (i, bird) in pair.enumerated() {
      precondition(bird.point.distance(previous[i].point) < 0.062 && bird.yaw.isFinite)
      if bird.dabble > 0.95 && previous[i].dabble <= 0.95 { dives[i] += 1 }
      if let boat = world.boatPose {
        nearest = min(nearest, boat.point.distance(bird.point))
        precondition(nearest > 1.45)
        if boat.rowing && boat.point.distance(bird.point) < 2 {
          precondition(world.liftedOars == 1)
          let house = world.projects.first { $0.isBoathouse }!
          let note = house.mallards!
          precondition(house.history.contains(note.story))
          if encounter == nil {
            precondition(note.rower == world.crossing!.rower && note.guest == world.crossing!.companion)
            encounter = note
          }
          precondition(note == encounter)
        }
        if !resumed && boat.point.x < 4 {
          world = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
          precondition(world.mallard(0) == pair[0] && world.mallard(1) == pair[1])
          resumed = true
        }
      }
      if step % 10 == 0 { precondition(world.mallard(i) == bird) }
    }
    if world.crossing?.launch == world.time { departures += 1 }
    previous = pair
  }
  print("Dabbling", dives, "voyages", departures, "nearest boat", nearest)
  precondition(resumed && departures > 0 && dives.min()! > 20 && encounter != nil)
  let restored = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
  precondition(restored.projects.first { $0.isBoathouse }?.mallards == encounter)
}
