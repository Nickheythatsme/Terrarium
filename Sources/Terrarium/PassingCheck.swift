import SceneKit
import Village

extension Villager {
  /// Two timber carriers meet Kit on the arch during a real delivery.
  static func verifyPassing() -> (World, Int) {
    var world = World(seed: 1)
    world.give("blue pigment")
    for _ in 0..<19_713 { world.tick(0.1) }
    for _ in 0..<10 {
      let walkers = world.people.indices.filter { i in
        let p = world.people[i]
        guard abs(p.position.x - Bridge.centre) < Bridge.reach, abs(p.position.z) < 0.001,
          p.position.distance(p.nextStep) > 0.001
        else { return false }
        return p.name == "Kit"
          || (["Alden", "Elowen"].contains(p.name) && p.carrying && p.load == "timber")
      }.sorted { world.people[$0].position.x < world.people[$1].position.x }
      guard walkers.count == 3,
        world.people[walkers[2]].position.x - world.people[walkers[0]].position.x < 0.48
      else {
        world.tick(0.1)
        continue
      }

      let rigs = walkers.map { Villager(world.people[$0]) }
      func positions(_ frame: World) -> [SCNVector3] {
        walkers.enumerated().map { slot, i in
          let p = frame.people[i]
          let rig = rigs[slot]
          rig.animate(p, frame, i)
          return rig.root.position
        }
      }
      let roots = positions(world)
      let saved = try! JSONEncoder().encode(world)
      let restored = positions(try! JSONDecoder().decode(World.self, from: saved))
      var gap = Double.infinity
      for (i, a) in roots.enumerated() {
        let b = restored[i]
        precondition(a.x == b.x && a.y == b.y && a.z == b.z, "Bridge pose changed on reload")
      }
      var copy = world
      var previous = roots
      for _ in 0..<45 {
        copy.tick(1.0 / 30)
        let current = positions(copy)
        for (i, a) in current.enumerated() {
          let dx = a.x - previous[i].x
          precondition(abs(dx) < 0.05 && (world.people[walkers[i]].carrying ? dx > 0 : dx < 0))
          for other in current.dropFirst(i + 1) {
            gap = min(gap, hypot(Double(a.x - other.x), Double(a.z - other.z)))
          }
        }
        previous = current
      }
      print("Bridge passing at", world.time, "minimum horizontal gap", gap)
      precondition(gap >= 0.51, "Walkers overlap on the bridge")
      return (world, walkers[1])
    }
    preconditionFailure("Missing three-way timber crossing near 1971.3 seconds")
  }
}
