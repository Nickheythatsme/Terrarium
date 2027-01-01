import SceneKit
import Village

extension Villager {
  /// The bail is the pivot. Keep the glass vertical as the torso leans
  /// uphill, and solve the grip after the walking pose has settled.
  func tendLight(_ task: LampWork, _ p: Person, phase: Double, walking: Bool) {
    typealias V = SIMD3<Float>
    hammer.isHidden = true
    if task.phase == .crafting && walking { return }
    if heldDesign != task.lamp {
      heldLamp.childNodes.forEach { $0.removeFromParentNode() }
      heldLamp.winterLight(task.lamp)
      heldDesign = task.lamp
    }
    heldLamp.isHidden = false
    let step = walking ? (p.gaitCycle ?? 0) * 2 * .pi : 0
    let swing = walking ? sin(step) : 0
    let travel = walking ? cos(step) : 0
    let carry = SCNVector3(0.218, body.position.y + 0.24 + 0.009 * swing, 0.254 + 0.026 * travel)
    heldLamp.position = carry
    heldLamp.eulerAngles = SCNVector3(0.143 * swing, -0.11 + 0.053 * travel, 0.053 * travel)
    // The other hand counterbalances the weight until both are needed.
    var freeHand = V(-0.219, Float(0.02 + 0.034 * travel), Float(0.045 - 0.095 * travel))
    var released = 0.0
    if !walking {
      body.eulerAngles.x = 0.046
      root.eulerAngles.y = 0
      head.eulerAngles.y = 0.27
      head.eulerAngles.x = 0.32
    }
    switch task.phase {
    case .crafting:
      // Turn the frame a little at a time to check each pane against the light.
      let work = Ground.fade(p.wait / 1.34)
      let twist = sin(phase * 1.34)
      let brush = sin(phase * 4.13)
      heldLamp.position.x -= work * 0.171
      heldLamp.position.y += work * (0.056 + 0.011 * twist)
      heldLamp.position.z += work * 0.011
      heldLamp.eulerAngles.y += work * 0.47 * twist
      head.eulerAngles.y -= work * 0.21
      head.eulerAngles.z = work * 0.11 * twist
      let contact = heldLamp.simdConvertPosition(
        V(-0.119, Float(-0.163 + 0.042 * brush), -0.024), to: body)
      freeHand += (contact - freeHand) * Float(work)
    case .carrying:
      // The lane has a small curve. Ease out of that offset on the approach.
      let close = Ground.fade(1 - p.position.distance(p.destination) / 0.51)
      if close > 0 {
        root.position.z += close * (p.position.z - root.position.z)
        root.position.y = Ground.height(root.position.x, root.position.z)
      }
    case .hanging:
      root.position = SCNVector3(
        p.position.x, Ground.height(p.position.x, p.position.z), p.position.z)
      let elapsed = 5 - p.wait
      let lift = Ground.fade((elapsed - 0.24) / 2.29)
      let lower = Ground.fade((elapsed - 2.53) / 0.87)
      released = Ground.fade((elapsed - 3.61) / 1.22)
      let hook = root.convertPosition(task.lamp.hookPosition, from: nil)
      heldLamp.position = SCNVector3(
        carry.x + (hook.x - carry.x) * lift,
        carry.y + (hook.y - carry.y) * lift
          + 0.029 * (lift - lower), carry.z + (hook.z - carry.z) * lift)
      heldLamp.eulerAngles.y *= 1 - lift
      head.eulerAngles.x -= 0.39 * lift - 0.28 * released
      body.eulerAngles.x += 0.113 * (lift - released)
      head.eulerAngles.z = 0.12 * released
      if preview && lower == 1 {
        let target = task.lamp.hookPosition
        let expected = V(Float(target.x), Float(target.y), Float(target.z))
        precondition(simd_distance(heldLamp.simdWorldPosition, expected) < 0.001)
      }
    }
    reach(0, to: freeHand)
    let grip = heldLamp.simdConvertPosition(.zero, to: body)
    reach(1, to: grip + (V(0.236, 0.024, 0.046) - grip) * Float(released))
    if preview && released == 0 {
      precondition(simd_distance(palms[1].simdWorldPosition, heldLamp.simdWorldPosition) < 0.001)
    }
  }
}
