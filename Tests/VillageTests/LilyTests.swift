import Foundation
import Village

func testLilies() throws {
  for bed in LilyBed.beds {
    precondition(bed.growth(at: 0) == 0 && bed.growth(at: 900) == 1)
    precondition(bed.flower(at: 1040) > 0.55 && bed.flower(at: 1510) < 0.2)
    precondition(bed.growth(at: 3700) == 0 && bed.flower(at: 3700) == 0)
    precondition(bed.growth(at: 200) == bed.growth(at: 5000))
  }
  let old = #"{"rower":"Kit","day":6,"turningPoint":"the lily beds","weather":"Clear","lilies":"The rose water lilies were open by the skiff."}"#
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
