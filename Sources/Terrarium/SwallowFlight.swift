import SceneKit
import Village

extension Swallow {
  typealias Position = SIMD3<Double>
  static let perch = Position(-3.308, 0.487 + 0.057 * cos(5.59 * 5 + 1), 5.59)

  // One second between knots. Zero endpoint velocity lets the toes settle
  // on the sawn post before the bird tucks its wings.
  private static func position(_ t: Double, bend: Double) -> Position {
    if t >= 7 && t <= 20 { return perch }
    let inbound = t < 7
    let knots: [Position] =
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
    let clock = min(Double(knots.count - 1), max(0, inbound ? t : t - 20))
    let i = min(knots.count - 2, Int(clock))
    let u = clock - Double(i)
    let a = knots[i]
    let b = knots[i + 1]
    var left = i == 0 ? Position.zero : 0.5 * (b - knots[i - 1])
    var right = i + 2 == knots.count ? Position.zero : 0.5 * (knots[i + 2] - a)
    if inbound && i == 4 { right.y = 0 }
    if inbound && i == 5 { left.y = 0 }
    let base = a + (b - a) * (u * u * (3 - 2 * u))
    return base + (left * (1 - u) - right * u) * (u * (1 - u))
  }

  func update(_ visit: SwallowVisit?, boat: Point?, water: SCNMaterial) {
    guard let visit else {
      if !root.isHidden { water.setValue(NSValue(scnVector4: SCNVector4Zero), forKey: "skim") }
      root.isHidden = true
      return
    }
    root.isHidden = false
    let t = visit.elapsed
    func path(_ time: Double) -> Position {
      var p = Self.position(time, bend: visit.bend)
      // Leave room for the tops of the oars, even mid-stroke.
      if let boat, time > 3 && time < 7 {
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
    let settling = Ground.fade((t - 6.6) / 0.63) * Ground.fade((20.38 - t) / 0.7)
    let turn = Ground.fade((t - 7.5) / 1.5)
    let restingYaw = -2.1 + 2.94 * turn + 0.17 * sin(t * 2.6)
    let yaw = atan2(d.x, d.z)
    let delta = atan2(sin(restingYaw - yaw), cos(restingYaw - yaw))
    let pitch = -atan2(d.y, horizontal + 0.0001) * (1 - settling)
    let acc = path(t + 0.18) + path(t - 0.18) - 2 * p
    let bank = max(-0.67, min(0.67, (d.x * acc.z - d.z * acc.x) * 9)) * (1 - settling)
    root.position = SCNVector3(p.x, p.y, p.z)
    root.eulerAngles = SCNVector3(pitch, yaw + delta * settling, bank)
    let glide = Ground.fade((0.75 - abs(t - 5)) / 0.39)
    let beat = 0.66 + 0.34 * sin(5.8 * t)
    pose(
      phase: t * 26.6, flap: beat * (1 - glide), bank: bank,
      tucked: Ground.fade((t - 6.9) / 0.38) * Ground.fade((20.02 - t) / 0.38))
    let touch = path(5)
    let age = t - 5
    let ripple =
      age >= 0 && age < 1.4 && touch.y < -0.19
      ? SCNVector4(touch.x, touch.z, age, 1) : SCNVector4Zero
    water.setValue(NSValue(scnVector4: ripple), forKey: "skim")
    if preview && visit.perched { precondition(simd_distance(p, Self.perch) < 0.0001) }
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
  }
}
