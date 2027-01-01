import SceneKit
import Village

extension Swallow {
  typealias Position = SIMD3<Double>
  static let perch = Position(-3.308, 0.487 + 0.057 * cos(5.59 * 5 + 1), 5.59)

  // One second between knots. Zero endpoint velocity lets the toes settle
  // on the sawn post before the bird tucks its wings.
  private static func position(_ t: Double, bend: Double, shelf: Position?) -> Position {
    if t >= 7 && t <= 20 { return shelf ?? perch }
    let inbound = t < 7
    let knots: [Position]
    if let shelf {
      // Circle the outer post above oar height, then come in from the
      // right of the pennant line. The last turn follows the actual eave.
      let approach = shelf + Position(1.07, 0.39, 0.88)
      knots =
        inbound
        ? [
          [5.1, 3.8, -10.6], [5.3, 3.1, -7.9], [5.04, 2.22, -4],
          [4.66, 2.26, 0.12], [5.86 + bend * 0.27, 1.72, 3.6],
          [8.87, 1.65, 4.05 + 0.27 * bend], approach, shelf,
        ]
        : [
          shelf, approach, [9.63, 1.63, 4.28 + 0.33 * bend],
          [6.97, 1.64, 5.03], [4.98, 1.87, 3.22], [4.54, 2.56, -0.25],
          [5.28, 2.05, -4.18], [5.3, 3.17, -7.86], [5.17, 4.02, -11.3],
        ]
    } else {
      knots =
        inbound
        ? [
          [5.1, 3.8, -10.6], [5.3, 3.1, -7.9], [5.04, 2.22, -4],
          [4.66, 2.26, 0.12], [3.86 + bend * 0.22, 0.73, 3.71],
          [1.34 + 0.58 * bend, -0.225, 5.56], [-1.55, 0.78, 6.12], perch,
        ]
        : [
          perch, [-2.43, 1.27, 6.61], [0.78, 1.59, 7.16], [4.14, 1.32, 6.16],
          [5.23 + bend * 0.36, 1.87, 3.22], [4.54, 2.56, -0.25],
          [5.28, 2.05, -4.18], [5.3, 3.17, -7.86], [5.17, 4.02, -11.3],
        ]
    }
    let clock = min(Double(knots.count - 1), max(0, inbound ? t : t - 20))
    let i = min(knots.count - 2, Int(clock))
    let u = clock - Double(i)
    let a = knots[i]
    let b = knots[i + 1]
    var left = i == 0 ? Position.zero : 0.5 * (b - knots[i - 1])
    var right = i + 2 == knots.count ? Position.zero : 0.5 * (knots[i + 2] - a)
    if shelf == nil {
      if inbound && i == 4 { right.y = 0 }
      if inbound && i == 5 { left.y = 0 }
    }
    let base = a + (b - a) * (u * u * (3 - 2 * u))
    return base + (left * (1 - u) - right * u) * (u * (1 - u))
  }

  // The carry bundle rides on the same articulated frame as the bill.
  private func carryMud(_ active: Bool) {
    guard let frame = root.childNodes.first else { return }
    if let bundle = frame.childNode(withName: "Nesting material", recursively: false) {
      bundle.isHidden = !active
    } else if active {
      let bundle = frame.add(0, 0.011, 0.123)
      bundle.name = "Nesting material"
      bundle.ball(0, 0, 0, 0.019, 0.015, 0.018, "AB6745")
      bundle.ball(0.011, 0.004, 0, 0.011, 0.012, 0.012, "885135")
      bundle.box(0.009, 0, 0.004, 0.106, 0.004, 0.004, "EAC181").eulerAngles.z = 0.19
      bundle.box(0.071, 0.007, 0.004, 0.026, 0.003, 0.003, "EAC181").eulerAngles.z = -0.22
    }
  }

  func update(
    _ visit: SwallowVisit?, boat: Point?, water: SCNMaterial,
    shelf: Position? = nil, delivering: Bool = false
  ) {
    guard let visit else {
      if !root.isHidden { water.setValue(NSValue(scnVector4: SCNVector4Zero), forKey: "skim") }
      root.isHidden = true
      return
    }
    root.isHidden = false
    let t = visit.elapsed
    func path(_ time: Double) -> Position {
      var p = Self.position(time, bend: visit.bend, shelf: shelf)
      // Leave room for the tops of the oars, even mid-stroke.
      if shelf == nil, let boat, time > 3 && time < 7 {
        let distance = hypot(p.x - boat.x, p.z - boat.z)
        p.y +=
          1.72 * Ground.fade((3.3 - distance) / 1.68)
          * Ground.fade(time - 3) * Ground.fade(7 - time)
      }
      return p
    }
    let p = path(t)
    let d = path(t + 0.05) - path(t - 0.05)
    let horizontal = hypot(d.x, d.z)
    let settling = Ground.fade((t - 6.55) / 0.45) * Ground.fade((20.45 - t) / 0.45)
    let restingYaw: Double
    if shelf != nil {
      let inspect = Ground.fade((t - 7.25) / 1.1)
      let turn = Ground.fade((t - 10.85) / 1.6)
      restingYaw = -2.25 - 0.89 * inspect + 2.88 * turn + 0.14 * sin(t * 2.6)
    } else {
      restingYaw = -2.1 + 2.94 * Ground.fade((t - 7.5) / 1.5) + 0.17 * sin(t * 2.6)
    }
    let yaw = atan2(d.x, d.z)
    let delta = atan2(sin(restingYaw - yaw), cos(restingYaw - yaw))
    let pitch = -atan2(d.y, horizontal + 0.0001) * (1 - settling)
    let acc = path(t + 0.18) + path(t - 0.18) - 2 * p
    let bank = max(-0.67, min(0.67, (d.x * acc.z - d.z * acc.x) * 9)) * (1 - settling)
    root.position = SCNVector3(p.x, p.y, p.z)
    let dip = shelf == nil ? 0.0 : 0.38 * Ground.fade(1 - abs(t - 10.5) / 0.54)
    root.eulerAngles = SCNVector3(pitch + dip, yaw + delta * settling, bank)
    carryMud(shelf != nil && delivering && t < 10.5)
    let glide = Ground.fade((0.75 - abs(t - 5)) / 0.39)
    let beat = 0.66 + 0.34 * sin(5.8 * t)
    pose(
      phase: t * 26.6, flap: beat * (1 - glide), bank: bank,
      tucked: Ground.fade((t - 6.9) / 0.38) * Ground.fade((20.02 - t) / 0.38))
    let touch = path(5)
    let age = t - 5
    let ripple =
      shelf == nil && age >= 0 && age < 1.4 && touch.y < -0.19
      ? SCNVector4(touch.x, touch.z, age, 1) : SCNVector4Zero
    water.setValue(NSValue(scnVector4: ripple), forKey: "skim")
    if preview && visit.perched {
      let bundle = root.childNode(withName: "Nesting material", recursively: true)
      precondition((bundle?.isHidden == false) == (shelf != nil && delivering && t < 10.5))
      precondition(simd_distance(p, shelf ?? Self.perch) < 0.0001)
      if shelf != nil && t >= 12.5 {
        precondition(cos(root.eulerAngles.y) > 0.9)
      }
    }
  }
}

extension Swallow {
  static func checkVisit() {
    var world = World(seed: 403)
    for _ in 0..<17140 { world.tick(0.1) }
    let bird = Swallow()
    let water = SCNMaterial()
    let rigs = world.people.map { Villager($0) }
    var gap = Float.infinity
    var avoided = false
    var previous: SIMD3<Float>?
    var frames = 0
    for _ in 0..<300 {
      world.tick(0.1)
      guard let visit = world.swallowVisit else { continue }
      bird.update(visit, boat: nil, water: water)
      let pos = bird.root.simdPosition
      if let previous { precondition(simd_distance(pos, previous) < 0.54) }
      previous = pos
      frames += 1
      for (i, p) in world.people.enumerated() where p.cast != nil {
        rigs[i].animate(p, world, i)
        gap = min(gap, rigs[i].tackle.distanceToLine(from: pos))
      }
      if abs(visit.elapsed - 5) < 0.05 {
        precondition(abs(pos.y + 0.225) < 0.01)
        bird.update(visit, boat: Point(Double(pos.x), Double(pos.z)), water: water)
        precondition(bird.root.position.y > 1.4)
        avoided = true
      }
    }
    print("Swallow flight frames", frames, "minimum distance to tackle", gap)
    precondition(avoided && frames >= 279 && gap.isFinite && gap > 0.32)
    // Sweep both limits of the architectural grammar and the wind bend.
    for width in [2.3, 3.1] {
      let shelf = Position(8.05 + width * 0.5, 1.12, 0.83)
      let pole = 8 + width * 0.38
      for bend in [-1.0, 1] {
        var last = position(0, bend: bend, shelf: shelf)
        for sample in 1...280 {
          let t = Double(sample) * 0.1
          let p = position(t, bend: bend, shelf: shelf)
          precondition(simd_distance(p, last) < 0.54)
          if (7...20).contains(t) { precondition(p == shelf) }
          if p.z > 1.5 { precondition(p.y > 1.4) }
          if p.x > 7 && p.z < 1.7 { precondition(p.x > pole + 0.31) }
          last = p
        }
      }
    }
  }
}
