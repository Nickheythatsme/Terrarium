import SceneKit
import Village

extension Villager {
  /// Alden follows Elowen off the arch with a second beam. When Elowen
  /// turns inland, Alden must walk through the space she has vacated.
  static func verifyApproach() -> (World, Int) {
    var world = World(seed: 1)
    world.give("blue pigment")
    for _ in 0..<10_760 { world.tick(0.1) }
    guard let index = world.people.firstIndex(where: { $0.name == "Alden" }) else {
      preconditionFailure("Missing Alden")
    }
    let rig = Villager(world.people[index])
    rig.animate(world.people[index], world, index)
    var previous = rig.root.simdPosition
    var longest: Float = 0
    var preview: World?
    var checkedTurn = false
    for step in 1...35 {
      world.tick(0.1)
      let p = world.people[index]
      rig.animate(p, world, index)
      let distance = simd_distance(previous, rig.root.simdPosition)
      precondition(distance < 0.19, "Alden moved \(distance) in one step at \(world.time)")
      longest = max(longest, distance)
      previous = rig.root.simdPosition
      if step == 18 {
        precondition(p.carrying && p.load == "timber" && !rig.load.isHidden)
        preview = world
      }
      // Restore onto a fresh rig just as the carrier leaves the centreline.
      if preview != nil, !checkedTurn, abs(p.position.z) > 0.001 {
        let data = try! JSONEncoder().encode(world)
        world = try! JSONDecoder().decode(World.self, from: data)
        let restored = Villager(world.people[index])
        restored.animate(world.people[index], world, index)
        for (a, b) in zip(
          [rig.root, rig.load] + rig.boots, [restored.root, restored.load] + restored.boots)
        {
          precondition(
            simd_distance(a.simdWorldPosition, b.simdWorldPosition) < 0.00001,
            "Bridge exit pose changed on reload")
        }
        checkedTurn = true
      }
    }
    precondition(checkedTurn, "Alden did not turn off the bridge")
    print("Bridge exit over 35 steps, maximum 3D travel", longest)
    return (preview!, index)
  }
}
