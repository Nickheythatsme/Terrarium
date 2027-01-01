import Foundation
import Village

func testLilies() throws {
  for bed in LilyBed.beds {
    precondition(bed.growth(at: 0) == 0 && bed.growth(at: 900) == 1)
    precondition(bed.flower(at: 1040) > 0.55 && bed.flower(at: 1510) < 0.2)
    precondition(bed.growth(at: 3700) == 0 && bed.flower(at: 3700) == 0)
    precondition(bed.growth(at: 200) == bed.growth(at: 5000))
  }
  let old =
    #"{"rower":"Kit","day":6,"turningPoint":"the lily beds","weather":"Clear","lilies":"The rose water lilies were open by the skiff."}"#
  let saved = try JSONDecoder().decode(Passage.self, from: Data(old.utf8))
  precondition(saved.lilyColours == ["rose"])
  var town = World(seed: 1)
  town.give("blue pigment")
  var choseRoute = false
  var sawFlowers = false
  var passedBuds = false
  for _ in 0..<144000 {
    // Exercise the same constrained plan a resident model can return.
    // Keep the untouched world running separately to sample natural trips.
    if !choseRoute, let action = town.lilyOuting,
      let index = town.people.firstIndex(where: {
        $0.name == "Alden" && $0.wait < 1 && $0.position == $0.destination
          && town.options(for: $0).contains(action)
      })
    {
      var choice = town
      choice.people[index].plan = action
      for _ in 0..<10 { choice.tick(0.2) }
      if let trip = choice.crossing, trip.rower == "Alden" {
        precondition(!trip.farBank && trip.invited == nil)
        choseRoute = true
      }
    }
    let journey = town.crossing
    town.tick(0.2)
    guard town.crossing == nil, let trip = journey, let launch = trip.launch else { continue }
    let house = town.projects.first { $0.isBoathouse }!
    let passage = house.passages!.last!
    guard !trip.farBank else {
      precondition(passage.lilies == nil)
      continue
    }
    let t = launch + trip.duration / 2
    let open = LilyBed.beds.filter {
      $0.centre.distance(trip.pose(at: t).point) < 2.65 && $0.flower(at: t) > 0.55
    }
    precondition(open.isEmpty == (passage.lilies == nil))
    precondition(passage.lilyColours == Set(open.map(\.colour)).sorted())
    if open.isEmpty {
      passedBuds = true
    } else {
      for patch in open { precondition(passage.story.contains(patch.colour)) }
      let restored = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      let archive = restored.projects.first { $0.isBoathouse }!
      precondition(archive.passages?.last == passage && archive.history.contains(passage.lilies!))
      sawFlowers = true
    }
    if sawFlowers && passedBuds && choseRoute { break }
  }
  precondition(sawFlowers && passedBuds && choseRoute)
  print("Skiff log distinguishes buds from open water lilies")
}

func testReturnTrip() throws {
  // Simulate both an unflowered first crossing and a remembered display.
  try returnTrip(seed: 37, maker: "Alden", originalBlooms: [])
  try returnTrip(seed: 46, maker: "Elowen", originalBlooms: [])
  try returnTrip(seed: 22, maker: "Alden", originalBlooms: ["ivory", "rose"])
  try returnTrip(seed: 39, maker: "Bram", originalBlooms: [], kitEarnsOars: true)
}

private func returnTrip(
  seed: UInt64, maker: String, originalBlooms: [String], kitEarnsOars: Bool = false
) throws {
  var town = World(seed: seed)
  town.give("blue pigment")
  var refused = false
  var resumed = false
  func pennant(_ w: World) -> Pennant? {
    w.projects.first(where: { $0.isBoathouse })?.pennants?.first(where: { $0.maker == maker })
  }
  for _ in 0..<150000 {
    let prior = town
    town.tick(0.1)
    if let trip = town.crossing, trip.returningFavour == true, trip.rower == maker {
      if !refused && trip.invited != nil && trip.accepted == nil {
        let flag = pennant(town)!
        let rower = prior.people.first { $0.name == flag.maker }!
        precondition(prior.options(for: rower).contains(flag.returnAction))
        precondition(flag.passage.rower == trip.invited && flag.returnTrip == nil)
        precondition(flag.passage.lilyColours == originalBlooms && flag.offeredYear == town.year)
        var declined = town
        let guest = declined.people.firstIndex { $0.name == trip.invited }!
        declined.people[guest].plan = "resting"
        declined.people[guest].position = declined.people[guest].destination
        declined.people[guest].route = nil
        declined.people[guest].wait = 0
        declined.tick(0.1)
        precondition(declined.crossing?.invited == nil)
        for _ in 0..<1000 { declined.tick(0.1) }
        precondition(pennant(declined)?.returnTrip == nil)
        refused = true
      }
      if !resumed, trip.launch != nil && trip.companion != nil {
        town = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
        precondition(town.crossing?.returningFavour == true && pennant(town)?.returnTrip == nil)
        resumed = true
      }
    }
    if prior.crossing != nil, town.crossing == nil, let flag = pennant(town),
      let back = flag.returnTrip
    {
      precondition(refused && resumed && back.rower == maker && back.guest == "Kit")
      precondition(back.lilyColours == ["ivory", "rose"] && flag.passage.lilyColours == originalBlooms)
      let saved = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(town))
      precondition(pennant(saved) == flag && flag.story.contains("crossed oars"))
      let entries = saved.chronicleEntries
      let original = entries.first { $0.title == maker + "’s pennant" }!
      let sequel = entries.first { $0.title == "A kindness returned" }!
      precondition(original.time < sequel.time && !original.text.contains("crossed oars"))
      precondition(sequel.text.contains("ivory and rose") && sequel.text.contains("Kit"))
      let memory = saved.recollection(for: saved.people.first { $0.name == maker }!)
      if kitEarnsOars {
        // This outing also earns Kit the right to row, the last entry on this tick.
        precondition(entries.last?.time == sequel.time && memory?.contains("Kit can take the oars") == true)
      } else {
        precondition(memory?.contains("A kindness returned") == true)
      }
      precondition(sequel.text.contains("no open flowers") == originalBlooms.isEmpty)
      print("Return voyage", flag.story)
      return
    }
  }
  preconditionFailure("No return voyage")
}
