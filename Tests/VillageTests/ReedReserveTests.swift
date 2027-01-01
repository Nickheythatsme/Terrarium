import Foundation
import Village

func testReedReserve() throws {
  func advance(_ town: inout World, until done: (World) -> Bool) {
    for _ in 0..<30000 {
      if done(town) { return }
      town.tick(0.1)
    }
    preconditionFailure("Missed a stage of the east bank vote or planting")
  }

  func reopen(_ town: World) throws -> World {
    var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    copy.resumeVisit()
    precondition(copy.reedReserve == town.reedReserve && copy.landingStory == town.landingStory)
    return copy
  }

  var town = World(seed: 1)
  precondition(!town.councilOptions.contains(ReedReserve.action))
  advance(&town) { $0.bankPetition != nil }
  precondition(town.reedReserve == nil && town.landingStory.isEmpty)
  precondition(Set(town.councilOptions) == ["Reed Boathouse", ReedReserve.action])

  // The council may choose either outcome from precisely the same evidence.
  var built = town
  built.proposal = "Reed Boathouse"
  advance(&built) { $0.projects.count == 4 }
  precondition(built.projects.last?.isBoathouse == true && built.reedReserve == nil)
  var voted = town
  voted.proposal = ReedReserve.action
  advance(&voted) { $0.reedReserve != nil }
  precondition(voted.reedReserve?.council == true && voted.proposal == nil)

  // Follow the unaided decision through a relaunch during each leg of the trip.
  advance(&town) { $0.people.contains { $0.activity == ReedReserve.collecting } }
  guard let bank = town.reedReserve, let planter = bank.planter else {
    preconditionFailure("Expected a gardener to collect iris roots")
  }
  precondition(!bank.council && bank.gardeners.contains(planter) && bank.planted == nil)
  precondition(town.councilOptions.isEmpty && town.landingStory.count == 1)
  town = try reopen(town)
  advance(&town) { $0.people.contains { $0.name == planter && $0.activity == ReedReserve.planting } }
  precondition(town.reedReserve?.planted == nil)
  town = try reopen(town)
  advance(&town) { $0.reedReserve?.planted != nil }
  let planted = town.reedReserve!.planted!
  precondition(town.landingStory.count == 2 && town.reedReserve?.flowered == nil)
  town = try reopen(town)
  advance(&town) { $0.reedReserve?.flowered != nil }
  precondition(town.reedReserve!.flowered! >= planted + 155)
  let history = town.landingStory
  precondition(history.map(\.title) == ["A bank for the reeds", "The first planting", "Water irises"])
  town.give("blue pigment")
  advance(&town) { $0.season == .winter }
  town = try reopen(town)
  precondition(town.landingStory == history && town.projects.count == 3)
  precondition(town.pendingNet == nil && !town.projects.contains { $0.isBoathouse })

  // Paint offered before the vote changes this village's future.
  var painted = World(seed: 1)
  painted.give("blue pigment")
  advance(&painted) { $0.projects.count == 4 }
  precondition(painted.projects.last?.isBoathouse == true && painted.reedReserve == nil)
  precondition(painted.projects.last?.commission?.savedPaint?.serial == 1)

  // The growers' evidence must trace to a real planting, including the parcel.
  var garden = World(seed: 15)
  garden.give("wildflower seeds")
  advance(&garden) { $0.reedReserve != nil }
  garden = try reopen(garden)
  guard let vote = garden.reedReserve, let seeds = vote.seeds,
    let bed = garden.meadow?.beds.first(where: { $0.seeds == seeds }) else {
    preconditionFailure("Expected sown wildflowers to support the petition")
  }
  precondition(seeds.serial == 1 && seeds.item == "wildflower seeds")
  precondition(bed.gardener == vote.sower && bed.variety == vote.variety)
  precondition(garden.landingStory.first?.text.contains(seeds.label) == true)
}
