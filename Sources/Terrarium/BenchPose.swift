import SceneKit
import Village

extension Villager {
  /// The walk ends on the boards in front of the seat. The bench is high
  /// enough for the villagers to push themselves up and dangle their feet.
  /// Every phase uses the saved arrival instant, never a wall-clock action.
  func sit(_ p: Person, in world: World, phase: Double) {
    guard let seat = p.life?.benchSeat, let arrival = seat.arrived else { return }
    let elapsed = world.time - arrival
    let turn = Ground.fade(elapsed / 0.64)
    let move = min((elapsed - 0.64) / 1.18, p.wait / 1.18)
    let crouch = Ground.fade(move / 0.17) * (1 - Ground.fade((move - 0.17) / 0.24))
    let lift = Ground.fade((move - 0.17) / 0.39)
    let back = Ground.fade((move - 0.39) / 0.44)
    let settle = Ground.fade((move - 0.67) / 0.33)
    let hip = 0.26 - 0.041 * crouch + 0.224 * lift - 0.058 * settle
    let origin = World.benchPoint
    root.position = SCNVector3(
      p.destination.x, Ground.benchHeight, p.destination.z - 0.265 * back)
    root.eulerAngles.y = seat.side * .pi * (1 - turn)
    body.position.y = hip + 0.004 * sin(phase * 1.88)
    body.eulerAngles.x = 0.32 * crouch + 0.17 * back - 0.14 * settle

    // Each looks up as the other arrives, then exchanges occasional glances.
    var attention = 0.0
    for other in world.people where other.name != p.name {
      guard let joined = other.life?.benchSeat?.arrived else { continue }
      let shared = world.time - max(arrival, joined)
      let glance = Ground.fade((cos(shared * 0.73 - 1.97 + seat.side * 0.39) - 0.14) / 0.65)
      attention =
        settle * Ground.fade((shared - 0.55) / 1.03)
        * Ground.fade((other.wait - 0.46) / 0.93) * glance
    }
    body.eulerAngles.y = -seat.side * 0.19 * attention
    head.eulerAngles.y = 0.25 * sin(phase * 0.37) * (1 - attention) - seat.side * 0.94 * attention
    head.eulerAngles.x = 0.10 + 0.052 * sin(phase * 0.82) - 0.11 * attention
    head.eulerAngles.z = seat.side * 0.082 * attention
    let blink = (phase + 1).truncatingRemainder(dividingBy: 4.7) < 0.13
    for eye in eyes { eye.scale.y = blink ? 0.08 : 1 }

    for i in 0...1 {
      let side = i == 0 ? -1.0 : 1.0
      let step = max(0, side * sin(turn * 2 * .pi))
      // Fold into the crouch with the soles planted, then swing both knees
      // clear of the front slat as weight transfers to the seat.
      let drop = min(0.242, hip - 0.056 - 0.049 * step)
      let angle = acos(min(1, (0.127 * 0.127 + drop * drop - 0.115 * 0.115) / (2 * 0.127 * drop)))
      let knee = acos(min(1, (drop * drop - 0.127 * 0.127 - 0.115 * 0.115) / (2 * 0.127 * 0.115)))
      let swing = side * settle * 0.12 * sin(phase * 2.43)
      let thigh = -angle * (1 - lift) - 1.58 * lift
      let shin = (knee - angle) * (1 - lift) - 0.67 * lift + swing
      legs[i].position.y = hip
      legs[i].eulerAngles.x = thigh
      knees[i].eulerAngles.x = shin - thigh
      boots[i].position.y = -0.115
      boots[i].eulerAngles.x = -shin + 0.32 * lift

      // Brace at the seat edge and fold the hands in the lap.
      let brace = Ground.fade(move / 0.34) * (1 - settle)
      let x = side * (0.176 + 0.048 * brace - 0.11 * settle)
      let y = 0.027 + brace * (0.355 + 0.051 - hip - 0.027) + 0.093 * settle
      let z = 0.031 - brace * (0.206 - 0.265 * back) + 0.168 * settle
      reach(i, to: SIMD3<Float>(Float(x), Float(y), Float(z)))
    }
    if preview && settle == 1 {
      precondition(abs(root.position.z - origin.z - 0.035) < 0.001)
      precondition(abs(legs[0].worldPosition.y - Ground.benchHeight - 0.426) < 0.001)
    }
  }
}
