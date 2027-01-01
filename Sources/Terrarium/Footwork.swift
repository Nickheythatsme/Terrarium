import SceneKit
import Village

extension Villager {
  /// For the first half of a stride the sole travels backwards at road speed.
  /// During recovery a cubic returns it to the front with matching velocity.
  func walk(_ person: Person, turn: Double, crossing: Bool, deck: Double = 0) {
    let cycle = person.gaitCycle ?? 0
    let step = person.stepLength
    let thigh = 0.127
    let shin = 0.115
    let centre = root.position
    func floorAt(_ offset: Double) -> Double {
      let x = centre.x + offset * sin(turn)
      let z = centre.z + offset * cos(turn)
      if crossing { return Bridge.deck(x - Bridge.centre) - centre.y }
      if person.position.z > 0.92 { return 0 }
      return min(0.066, max(-0.066, Ground.height(x, z) - centre.y)) * (1 - deck)
    }
    func foot(_ phase: Double) -> (forward: Double, height: Double, pitch: Double) {
      let swing = max(0, phase * 2 - 1)
      let forward = step * (0.5 - phase * 2 + 2 * Ground.fade(swing))
      let lift = pow(sin(.pi * swing), 2) * (person.carrying ? 0.055 : 0.065)
      let slope = atan2(floorAt(forward + 0.09) - floorAt(forward - 0.06), 0.15)
      let pitch = -slope + 0.14 * sin(2 * .pi * swing)
      let height = floorAt(forward) + 0.056 / cos(slope) + lift
      return (forward, height, pitch)
    }
    let targets = [foot(cycle), foot((cycle + 0.5).truncatingRemainder(dividingBy: 1))]
    // Keep both ankles reachable on the arch, where the trailing foot can
    // be well below the leading one. A loaded walker crouches a little.
    var hip = 0.265 + 0.021 * pow(sin(cycle * 2 * .pi), 2) - (person.carrying ? 0.009 : 0)
    for target in targets {
      hip = min(hip, target.height + sqrt(pow(thigh + shin - 0.001, 2) - pow(target.forward, 2)))
    }
    let balance = sin(cycle * 2 * .pi)
    body.position.y = hip
    body.position.x = -0.013 * balance
    body.eulerAngles.z = 0.035 * balance
    body.eulerAngles.x = (person.carrying ? -0.048 : 0.09) + 0.19 * (floorAt(0.11) - floorAt(-0.11))
    for (i, target) in targets.enumerated() {
      let down = hip - target.height
      let d = hypot(down, target.forward)
      let angle = atan2(-target.forward, down)
      let upper =
        angle - acos(min(1, max(-1, (thigh * thigh + d * d - shin * shin) / (2 * thigh * d))))
      let lower = acos(min(1, max(-1, (d * d - thigh * thigh - shin * shin) / (2 * thigh * shin))))
      legs[i].position.y = hip
      legs[i].eulerAngles.x = upper
      knees[i].eulerAngles.x = lower
      boots[i].position.y = -shin
      boots[i].eulerAngles.x = target.pitch - upper - lower
    }
  }
}

extension Villager {
  /// Check a copy of a real delivery without changing the preview's timeline.
  static func verifyCrossing(_ start: World, _ index: Int) {
    var world = start
    let rig = Villager(world.people[index])
    var previous: (Int, Double, Double)?
    var frames = 0
    var slip = 0.0
    var error = 0.0
    for _ in 0..<420 {
      world.tick(1.0 / 30)
      let p = world.people[index]
      if p.position.x < Bridge.centre - Bridge.reach { break }
      guard abs(p.position.x - Bridge.centre) < Bridge.reach - 0.12 else { continue }
      rig.animate(p, world, index)
      precondition(!rig.load.isHidden && !rig.jointedArms.isHidden)
      let stance = (Bridge.passage(world, index).walker.gaitCycle ?? 0) < 0.5 ? 0 : 1
      let ankle = rig.boots[stance].worldPosition
      if let (side, x, z) = previous, side == stance {
        slip = max(slip, hypot(ankle.x - x, ankle.z - z))
      }
      let slope =
        rig.boots[stance].eulerAngles.x + rig.knees[stance].eulerAngles.x
        + rig.legs[stance].eulerAngles.x
      error = max(error, abs(ankle.y - 0.056 / cos(slope) - Bridge.deck(ankle.x - Bridge.centre)))
      previous = (stance, Double(ankle.x), Double(ankle.z))
      frames += 1
      if frames == 72 {
        world = try! JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
        precondition(world.people[index].gaitCycle == p.gaitCycle)
      }
    }
    print("Bridge stance frames", frames, "max slip", slip, "height error", error)
    precondition(frames > 120 && slip < 0.001 && error < 0.001)
  }
}
