import Foundation
import Village

func testSkim() throws {
  func reopen(_ town: World) throws -> World {
    var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
    copy.resumeVisit()
    return copy
  }

  var town = World(seed: 12)
  town.give("blue pigment")
  for _ in 0..<150000 {
    town.tick(0.1)
    if let trip = town.crossing, trip.skimming == true, trip.leaves(at: town.time) >= 2 { break }
  }
  guard let trip = town.crossing, trip.skimming == true, let launch = trip.launch,
    let index = town.projects.firstIndex(where: { $0.isBoathouse }),
    let pact = town.projects[index].netPact
  else { preconditionFailure("Expected the fishers to take their net out in autumn") }
  precondition(town.season == .autumn && [pact.first, pact.second].contains(trip.rower))
  precondition(town.projects[index].lastSkim == nil)
  var catchCount = trip.leaves(at: town.time)
  precondition((2...8).contains(catchCount))

  // Reload among the leaves. The net should still be aboard and no
  // catch should be credited to the west wall before the skiff returns.
  town = try reopen(town)
  precondition(town.crossing?.skimming == true && town.crossing?.launch == launch)
  precondition(town.crossing?.leaves(at: town.time) == catchCount)
  for _ in 0..<800 {
    guard let underway = town.crossing else { break }
    precondition(underway.rower == trip.rower && underway.skimming == true)
    let count = underway.leaves(at: town.time)
    precondition(count >= catchCount && count <= 8)
    catchCount = count
    precondition(town.projects[index].lastSkim == nil)
    town.tick(0.1)
  }
  guard town.crossing == nil, let run = town.projects[index].lastSkim else {
    preconditionFailure("Expected a recorded leaf run on returning to the landing")
  }
  precondition(run.rower == trip.rower && run.count == catchCount)
  precondition(abs(run.returned - town.time) < 0.11)
  let site = town.projects[index]
  precondition(site.wetness(at: run.returned) == 1)
  precondition(site.wetness(at: run.returned + 130) == 0)

  town = try reopen(town)
  precondition(town.projects[index].lastSkim?.story == run.story)
  precondition(town.projects[index].passages?.last?.skim == run)
  precondition(run.count == town.autumnLeaves && town.runner == nil)
  precondition(trip.spread(at: launch) == 0 && trip.spread(at: launch + 24) == 1)
  precondition(trip.spread(at: launch + trip.duration) == 0)
  precondition(town.landingStory.contains { $0.text.contains(run.story) })
  for _ in 0..<12001 {
    if town.season != .autumn { break }
    precondition(town.crossing?.skimming != true)
    town.tick(0.1)
  }
  precondition(town.season == .winter && town.projects[index].lastSkim?.returned == run.returned)
  while town.time < run.spring + 139 { town.tick(0.1) }
  precondition(town.runner == nil)
  for _ in 0..<20 { town.tick(0.1) }
  town = try reopen(town)
  precondition(town.runner == run && town.landingStory.contains { $0.text == run.newGrowth })
  precondition(town.autumnLeaves != run.count)
  // A later autumn must not change the identity of the first clearing.
  // Check the sighting against the clock at the bend, not the return time.
  var witnessed = false
  for _ in 0..<95000 {
    let before = town.crossing
    town.tick(0.1)
    guard town.crossing == nil, let trip = before, let start = trip.launch,
      let note = town.projects[index].passages?.last else { continue }
    let turn = start + trip.duration / 2
    let visible = !trip.farBank && run.shoot.flower(at: turn) > 0.55
      && trip.pose(at: turn).point.distance(run.shoot.centre) < 2.65
    precondition(visible == (note.runnerSeen != nil))
    guard visible, town.projects[index].lastSkim != run else { continue }
    precondition(note.runnerSeen == run && note.story.contains(run.rower))
    for name in [note.rower, note.guest].compactMap({ $0 }) {
      precondition(town.people.first { $0.name == name }!.memories.contains(note.story))
    }
    town = try reopen(town)
    precondition(town.projects[index].passages?.last == note)
    witnessed = true
    break
  }
  precondition(witnessed)
  print("Autumn net returned with", run.count, "leaves after a mid-trip save by", run.rower)
}
