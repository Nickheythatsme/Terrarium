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

func testMallardThread() throws {
  func reopen(_ w: World) throws -> World {
    try JSONDecoder().decode(World.self, from: JSONEncoder().encode(w))
  }
  var town = World(seed: 28)
  town.give("blue pigment")
  var choseDuck = false, onWater = false
  var restored = Set<PennantWork.Phase>()
  let rose = town.people.firstIndex { $0.name == "Rose" }!
  for _ in 0..<120000 {
    town.tick(0.1)
    if !onWater, let encounter = town.crossing?.mallards, encounter.guest != nil {
      town = try reopen(town)
      precondition(town.crossing?.mallards == encounter)
      onWater = true
    }
    // Branch just before Rose decides what to sew. Her trip offers two designs.
    if !choseDuck, town.people[rose].wait <= 0.2,
      town.options(for: town.people[rose]).contains(PennantWork.duckAction) {
      var choice = town
      choice.people[rose].plan = PennantWork.duckAction
      for _ in 0..<5 { choice.tick(0.1) }
      if choice.people[rose].pennantWork?.stitchDuck == true {
        choice = try reopen(choice)
        for _ in 0..<1200 {
          choice.tick(0.1)
          if choice.people[rose].pennantWork == nil { break }
        }
        let flag = choice.projects.first { $0.isBoathouse }!.pennants!.first!
        precondition(flag.maker == "Rose" && flag.duckEmbroidery && !flag.passage.lilyColours.isEmpty)
        precondition(!flag.story.contains("embroidered the lilies"))
        choseDuck = true
      }
    }
    if let job = town.people.compactMap(\.pennantWork).first, job.stitchDuck == true,
      restored.insert(job.phase).inserted {
      town = try reopen(town)
      precondition(town.people.compactMap(\.pennantWork).first?.trip == job.trip)
      precondition(!town.landingStory.contains { $0.title.hasSuffix("’s mallard") })
    }
    if restored.count == 3, !town.people.contains(where: { $0.pennantWork != nil }) { break }
  }
  precondition(choseDuck && onWater && restored.count == 3)
  let house = town.projects.first { $0.isBoathouse }!
  let flags = house.pennants!
  precondition(flags.count == 2 && !flags[0].duckEmbroidery && flags[0].passage.mallards != nil)
  let duck = flags[1]
  precondition(duck.duckEmbroidery && duck.passage.mallards?.guest == duck.maker)
  precondition(duck.passage.mallards?.rower == duck.passage.rower && duck.passage.lilyColours.isEmpty)
  for _ in 0..<60000 { town.tick(0.2) }
  let later = try reopen(town)
  let landing = later.projects.first { $0.isBoathouse }!
  precondition(landing.passages?.contains(duck.passage) == false)
  precondition(landing.pennants?[1].duckEmbroidery == true)
  let chapters = later.landingStory.filter { $0.title == "\(duck.maker)’s mallard" }
  precondition(chapters.count == 1 && chapters[0].text.contains(duck.maker))
  print("Duck embroidery after reopening", chapters[0].text)
}
