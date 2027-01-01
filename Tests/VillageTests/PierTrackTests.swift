import Foundation
import Village

func testPierTrack() throws {
  var world = World(seed: 12)
  precondition(world.pierTrack == nil)
  var directions = Set<Double>()
  var checked = false
  for _ in 0..<12000 {
    let previous = world.pierTrack?.recent.last
    world.tick(0.1)
    guard let walk = world.pierTrack, let foot = walk.recent.last, foot != previous else { continue }
    directions.insert(foot.direction)
    precondition((0.98...3.65).contains(foot.point.z) && abs(foot.point.x + 4) < 0.5)
    precondition(foot.time == world.time && walk.recent.count <= 16)
    precondition(foot.depth(at: world.time) == 1 && foot.depth(at: world.time + 130) == 0)
    let now = walk.wear(at: world.time)
    let later = walk.wear(at: world.time + 130)
    precondition(now.max()! > later.max()! && later.max()! > 0)
    if !checked, let previous, foot.walker == previous.walker,
       foot.time - previous.time < 0.4, foot.direction == previous.direction {
      precondition(abs(abs(foot.point.x - previous.point.x) - 0.156) < 0.001)
      precondition(abs(abs(foot.point.z - previous.point.z) - 0.23) < 0.001)
      var copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
      copy.resumeVisit()
      precondition(copy.pierTrack == walk)
      checked = true
    }
    if checked && directions.count == 2 && walk.recent.count == 16 { break }
  }
  precondition(checked && directions == [-1, 1] && world.pierTrack?.recent.count == 16)
  print("Pier path records alternating steps, a return walk and fading impressions")
}
