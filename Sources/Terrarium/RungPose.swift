import SceneKit

extension Villager {
  /// Work backwards from the supporting tread. Each foot stays planted for
  /// one rung of body travel while the other steps past it. Running the same
  /// motion backwards gives the descent, including after a mid-climb reload.
  func climbLadder(_ ladder: SCNNode, rung: Double, top: Int, approach: Double) {
    let step = min(top - 1, max(0, Int(rung)))
    let phase = min(1, max(0, rung - Double(step)))
    let stride = Ground.fade(phase)
    let base = ladder.convertPosition(SCNVector3(0, 0.19 * rung, 0.147), to: root)
    let thigh = 0.127
    let shin = 0.115
    for i in 0...1 {
      let moving = i == step % 2
      let start = moving ? step : step + 1
      let finish = moving ? min(step + 2, top) : start
      let t = moving ? stride : 0
      let level = Double(start) + Double(finish - start) * t
      // The upper outside corner of a tilted 41 × 61 mm rung meets
      // the centre of the sole. Convert through the building's actual
      // transform, including the cottage's narrower, rotated frame.
      let tread = ladder.convertPosition(SCNVector3(0, level * 0.19 + 0.0205, 0.0305), to: root)
      let swing = moving ? pow(sin(.pi * phase), 2) : 0
      // Pull the toe back early and bring it forward again before the
      // knee folds tightly at the taller workshop and lodge.
      let clear = moving ? pow(sin(.pi * pow(phase, 0.72)), 2) : 0
      let forward = (tread.z - base.z - 0.027 - 0.139 * clear) * approach
      let ankle = 0.056 + (tread.y - base.y + 0.021 * swing) * approach
      let pitch = -0.21 * swing * approach

      // The hips are hidden beneath the coat. Let the trailing hip drop
      // just enough to stay within reach without stretching a boot.
      let shinLength = 0.077 + (shin - 0.077) * approach
      let reach = thigh + shinLength
      let hip = 0.26 + 0.035 * swing * approach
      let drop = min(hip - ankle, sqrt(max(0, reach * reach - forward * forward)))
      let distance = max(0.001, hypot(drop, forward))
      let bend = (thigh * thigh + distance * distance - shinLength * shinLength)
        / (2 * thigh * distance)
      let flex = (distance * distance - thigh * thigh - shinLength * shinLength)
        / (2 * thigh * shinLength)
      let upper = atan2(-forward, drop) - acos(min(1, max(-1, bend)))
      let lower = acos(min(1, max(-1, flex)))
      legs[i].position.y = ankle + drop
      legs[i].eulerAngles.x = upper
      knees[i].eulerAngles.x = lower
      boots[i].position.y = -shinLength
      boots[i].eulerAngles.x = pitch - upper - lower

      if preview && approach == 1 && (!moving || rung == Double(top)) {
        let sole = boots[i].convertPosition(SCNVector3(0, -0.056, 0.027), to: ladder)
        precondition(abs(sole.y - (0.19 * level + 0.0205)) < 0.001)
        precondition(abs(sole.z - 0.0305) < 0.001 && abs(sole.x) < 0.17)
      }
    }
  }
}
