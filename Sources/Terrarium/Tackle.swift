import SceneKit
import Village

/// Rod, line, float and fish share one local frame at the angler's feet.
final class Tackle {
  typealias V = SIMD3<Float>

  // Leave a clear approach to the end post, even during the backswing.
  static func yaw(at seat: Point) -> Double {
    seat.z < 4.6 ? 1.67 : (seat.x < -4 ? 0.68 : 1.82)
  }
  let root: Node
  private let cork = Node(), fish = Node(), tail = Node(), reel = Node()
  private var cane = [Node](), line = [Node]()
  private(set) var disturbance = SCNVector4Zero
  private(set) var rise = SCNVector4Zero
  private let leader = Node(geometry: SCNCylinder(radius: 0.0028, height: 1))
  private var markings: Int?
  private let up = V(0, 1, 0)

  init(_ parent: Node) {
    root = parent
    for part in [cork, fish, reel, leader] { root.addChildNode(part) }
    leader.geometry?.firstMaterial?.diffuse.contents = color("E1CFA8")
    leader.castsShadow = false
    let ivory = cork.ball(0, 0, 0, 0.046, 0.07, 0.046, "FFF0CC")
    ivory.geometry?.firstMaterial?.emission.contents = color("D8BA87")
    let scarlet = cork.ball(0, 0.049, 0, 0.045, 0.048, 0.045, "F3461F")
    scarlet.geometry?.firstMaterial?.emission.contents = color("AE230B")
    let band = cork.add(0, 0.031, 0, SCNTorus(ringRadius: 0.042, pipeRadius: 0.005), "FBEDD2")
    band.geometry?.firstMaterial?.emission.contents = color("D9B887")
    cork.box(0, 0.084, 0, 0.014, 0.064, 0.014, "FEBC52")
    for i in 0..<12 {
      let radius = 0.022 - 0.00128 * Double(i)
      let segment = SCNCone(topRadius: radius - 0.00128, bottomRadius: radius, height: 1)
      segment.radialSegmentCount = 8
      cane.append(root.add(0, 0, 0, segment, i == 0 ? "693B21" : i % 3 == 1 ? "AD6634" : "D29A51"))
      cane.last?.geometry?.firstMaterial?.emission.contents = color(i == 0 ? "341C0E" : "985623")
      let thread = SCNCylinder(radius: 0.0036, height: 1)
      thread.radialSegmentCount = 5
      let piece = root.add(0, 0, 0, thread, "E2D5B7")
      piece.geometry?.firstMaterial?.emission.contents = color("796747")
      piece.castsShadow = false
      line.append(piece)
    }
    reel.add(0, 0, 0, SCNCylinder(radius: 0.047, height: 0.052), "514337").eulerAngles.z = .pi / 2
    for sign in [-1.0, 1] {
      reel.add(sign * 0.027, 0, 0, SCNTorus(ringRadius: 0.044, pipeRadius: 0.008), "C79046")
        .eulerAngles.z = .pi / 2
    }
    reel.ball(0.047, 0.028, 0, 0.024, 0.012, 0.012, "865134")
  }

  private func span(_ part: Node, _ a: V, _ b: V) {
    part.simdPosition = (a + b) * 0.5
    part.simdOrientation = simd_quatf(from: up, to: simd_normalize(b - a))
    part.simdScale.y = simd_distance(a, b) + 0.001
  }

  func pose(_ actor: Villager, _ p: Person, _ world: World) {
    let t = world.time
    if preview {
      let seat = root.childNode(withName: "Fishing stool", recursively: false)!
      precondition(abs(seat.worldPosition.y - 0.135) < 0.002)
      precondition(abs(actor.legs[0].worldPosition.y - seat.worldPosition.y - 0.284) < 0.002)
    }
    let phase = p.cast?.phase(at: t) ?? 0
    let trout: Trout? = p.cast?.fish.flatMap { id in
      guard let pond = world.fishery, pond.trout.indices.contains(id) else { return nil }
      return pond.trout[id]
    }
    func step(_ a: Double, _ b: Double) -> Float { Float(Ground.fade((phase - a) / (b - a))) }
    let backswing = 1 - step(0.02, 0.105)
    let bite: Float = trout == nil ? 0 : step(0.63, 0.66) - step(0.66, 0.70)
    let lift: Float = trout == nil ? 0 : step(0.67, 0.797) - step(0.84, 0.95)
    let draw = trout == nil ? step(0.93, 1) : step(0.72, 0.82)
    let tension = bite + lift * (1 + 0.16 * Float(sin(t * 17)))
    let water = Float(-0.23 - actor.root.position.y)
    actor.body.eulerAngles.x = Double(0.13 + bite * 0.14 - lift * 0.21 - backswing * 0.12)
    actor.head.eulerAngles.x = Double(0.13 + lift * 0.16)
    // Look across the end of the pier without swinging the cane through
    // the other angler. Solve both hands on the grips while keeping the float in place.
    var lower: Float = 0
    var gripYaw = 0.0
    root.eulerAngles.y = 0
    if let chat = world.conversation(with: p), chat.net != nil, p.position.z > 4.6,
      let neighbour = world.people.first(where: {
        $0.name == (p.name == chat.first ? chat.second : chat.first) && $0.position.z > 4.6
      }) {
      let attention = Ground.fade((t - chat.started) / 0.38)
        * Ground.fade((chat.started + Conversation.duration - t) / 0.52)
      let rightSeat = neighbour.position.x < p.position.x
      let swivel = rightSeat ? -0.87 * attention : 0
      actor.root.eulerAngles.y += swivel
      root.eulerAngles.y = -swivel
      gripYaw = swivel * 0.85
      if !rightSeat { lower = 0.51 * Float(attention) }
      actor.body.eulerAngles.y = (rightSeat ? -0.89 : 0.23) * attention
    }
    actor.head.eulerAngles.y *= 0.25
    let tilt = 0.61 - lower + 1.03 * backswing + 0.69 * lift - 0.23 * bite + 0.02 * Float(sin(t * 2))
    let handle = simd_quatf(angle: Float(gripYaw), axis: up).act(V(0.059, 0.405 + lift * 0.07, 0.147))
    var tip = handle
    for i in cane.indices {
      let u = Float(i) / Float(cane.count)
      let pitch = tilt - (0.36 + 1.33 * tension) * u * u
      let next = tip + V(0, sin(pitch), cos(pitch)) * 0.136
      span(cane[i], tip, next)
      tip = next
    }
    reel.simdPosition = handle + V(0, -0.026, 0.062)
    reel.eulerAngles.x = -Double(tension) * 9
    for i in 0...1 {
      let grip = i == 0 ? handle : handle + V(0, sin(tilt), cos(tilt)) * 0.115
      actor.reach(i, to: root.simdConvertPosition(grip, to: actor.body))
      if preview {
        precondition(
          simd_distance(
            actor.palms[i].simdWorldPosition,
            root.simdConvertPosition(grip, to: nil)) < 0.001)
      }
    }

    let travel = step(0.059, 0.156)
    let depth = 0.7 + travel * 1.36 - 0.76 * draw
    var bob = V(0.059 + 0.038 * Float(sin(t * 1.6)), water + 0.022, depth)
    bob.y += (1 - travel) * 1.1 + 0.39 * sin(.pi * travel) + 0.012 * Float(sin(3 * t))
    bob.y += lift * 0.64 - 0.13 * bite + step(0.965, 1) * 0.55
    cork.simdPosition = bob
    cork.eulerAngles.z = 0.16 * sin(3 * t)
    let end = bob + up * 0.11
    var previous = tip
    for i in line.indices {
      let u = Float(i + 1) / Float(line.count)
      let sag = (0.12 + 0.24 * backswing) * (1 - min(1, tension))
      let point = tip + (end - tip) * u - up * (sag * sin(.pi * u))
      span(line[i], previous, point)
      previous = point
    }
    let splash = phase > 0.84 && trout != nil
    // Send the contact point to the water surface. Keep the wave train
    // centred on the landing point as the float rocks and the line rises.
    let elapsed = (phase - (splash ? 0.914 : 0.15)) * (p.cast?.duration ?? 1)
    let active = elapsed >= 0 && (lift <= 0.1 || splash) && phase <= 0.968
    let origin = root.convertPosition(SCNVector3(0.059, Double(water), splash ? 1.64 : 2.06), to: nil)
    disturbance = SCNVector4(origin.x, origin.z, elapsed, active ? (splash ? 1.0 : 0.52) : 0)
    rise = SCNVector4Zero
    fish.isHidden = trout == nil || phase < 0.51 || phase > 0.957
    leader.isHidden = fish.isHidden || phase < 0.68 || phase > 0.85
    guard let trout, !fish.isHidden else { return }
    if markings != trout.pattern { dress(trout.pattern) }
    fish.simdScale = V(repeating: Float(trout.length(at: t) / 30))
    let release = step(0.84, 0.95)
    fish.simdPosition = bob - up * (0.125 + 0.12 * fish.simdScale.x)
    fish.simdPosition.z += 0.34 * release
    fish.eulerAngles.x = Double(-1.2 + 2.1 * release) + 0.22 * sin(t * 18)
    fish.eulerAngles.y = 0.53 + 0.36 * sin(t * 13)
    // The trout reserved by this cast rises in a shallow arc before the
    // strike. Its back just breaks the surface, then it dives under the cork.
    if phase < 0.68 {
      let stroke = step(0.51, 0.665)
      let side: Float = trout.pattern % 2 == 0 ? 1 : -1
      let curve = Float(0.29) * side * sin(.pi * stroke)
      let depth = (0.19 - 0.193 * step(0.53, 0.593) + 0.24 * step(0.62, 0.665))
      let swim = V(curve, water - depth, 2.06 + 0.84 * (1 - stroke))
      let turn = step(0.65, 0.68)
      fish.simdPosition = simd_mix(swim, fish.simdPosition, V(repeating: turn))
      let yaw = atan2(0.29 * Float.pi * side * cos(.pi * stroke), -0.84)
      let heading = yaw < 0 ? yaw + 2 * Float.pi : yaw
      let pitch = -0.21 * step(0.52, 0.59) + 0.94 * step(0.60, 0.65)
      fish.eulerAngles.x = Double(pitch * (1 - turn)) + fish.eulerAngles.x * Double(turn)
      fish.eulerAngles.y = Double(heading * (1 - turn)) + fish.eulerAngles.y * Double(turn)
      let interest = step(0.56, 0.605) * (1 - step(0.625, 0.665))
      actor.head.eulerAngles.y += Double(interest * side * 0.15)
      let position = fish.worldPosition
      if preview && (0.60...0.616).contains(phase) {
        precondition(abs(position.y + 0.23) < 0.012 && !p.cast!.credited)
      }
      rise = SCNVector4(position.x, position.z, Double(heading),
        Double(step(0.54, 0.59) * (1 - step(0.625, 0.68))))
    }
    if !leader.isHidden {
      span(leader, bob - up * 0.05, fish.simdConvertPosition(V(0, 0, 0.122), to: root))
    }
    tail.eulerAngles.y = 0.67 * sin(t * 21)
  }

  private func dress(_ pattern: Int) {
    markings = pattern
    fish.childNodes.forEach { $0.removeFromParentNode() }
    tail.childNodes.forEach { $0.removeFromParentNode() }
    Self.model(fish, tail: tail, pattern: pattern)
  }

  static func model(_ fish: Node, tail: Node, pattern: Int) {
    let body = Node()
    let fins = pattern == 4 ? "D4522A" : "AF794C"
    body.ball(0, 0, 0, 0.038, 0.048, 0.126, "A9B398")
    body.ball(0, 0.017, -0.004, 0.034, 0.038, 0.113, "57756F")
    body.ball(0, -0.022, 0.014, 0.031, 0.029, 0.093, "F3DEA2")
    body.ball(0, 0.052, -0.027, 0.007, 0.018, 0.033, fins).eulerAngles.x = 0.46
    fish.addChildNode(tail)
    tail.position.z = -0.09
    tail.ball(0, 0, -0.029, 0.017, 0.024, 0.044, "6C8873")
    for sign in [-1.0, 1] {
      tail.ball(0, sign * 0.019, -0.066, 0.008, 0.018, 0.041, fins).eulerAngles.x = sign * 0.64
      body.ball(sign * 0.026, 0.008, 0.088, 0.007, 0.011, 0.011, "F9CA5D")
      body.ball(sign * 0.032, 0.009, 0.089, 0.005, 0.007, 0.007, "19242A")
      body.ball(sign * 0.037, -0.022, 0.018, 0.01, 0.012, 0.032, fins).eulerAngles.x = -0.59
      if pattern == 1 {
        body.ball(sign * 0.03, 0, 0, 0.01, 0.011, 0.086, "EA8172")
      } else if pattern == 5 {
        for i in -3...3 {
          let angle = Double(i) * 0.4
          body.ball(
            sign * 0.034, sin(angle) * 0.023, 0.061 - cos(angle) * 0.015,
            0.005, 0.006, 0.005, "FFF0CB")
        }
      } else {
        for i in 0..<12 {
          let z = Double(i % 6) * 0.021 - (pattern == 2 ? 0.097 : 0.058)
          let y = 0.005 + Double(i / 6) * 0.018 + 0.005 * sin(Double(i) * 13.7)
          let x = sign * 0.038 * sqrt(max(0.01, 1 - pow(z / 0.126, 2) - pow(y / 0.053, 2)))
          body.ball(
            x, y, z, 0.005, 0.005, 0.005,
            pattern == 0 ? "C95F22" : pattern == 3 ? "FFF9C9" : "263436")
        }
      }
    }
    fish.addChildNode(body.flattenedClone())
  }
}

extension Tackle {
  func distanceToLine(from point: SIMD3<Float>) -> Float {
    (cane + line).reduce(Float.infinity) { gap, part in
      let a = part.simdConvertPosition([0, -0.5, 0], to: nil)
      let b = part.simdConvertPosition([0, 0.5, 0], to: nil)
      let ab = b - a
      let along = simd_dot(point - a, ab) / max(0.000001, simd_length_squared(ab))
      return min(gap, simd_distance(point, a + ab * max(0, min(1, along))))
    }
  }
}
