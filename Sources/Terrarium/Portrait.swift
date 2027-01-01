import SceneKit
import Village

// A shaped jaw and raised cheeks keep the colour in the skin itself.
// The two local coordinates remain attached as the face turns and nods.
extension Villager {
  func portrait(_ p: Person, skin: String, hair: String, trim: String) {
    let baker = p.name == "Bram"
    let carver = p.name == "Alden"
    let gardener = p.name == "Elowen"
    let angler = p.name == "Kit"
    let width = baker ? 0.184 : carver ? 0.171 : gardener ? 0.169 : 0.175
    let jaw = baker ? 0.087 : carver ? 0.055 : angler ? 0.042 : 0.024
    typealias V = SIMD3<Float>
    func shape(_ a: Double, _ b: Double) -> V {
      let front = cos(a)
      let y = sin(b)
      let cheek = exp(-pow((y + 0.21) * 3.1, 2))
      let x = sin(a) * cos(b) * width * (1 + jaw * cheek)
      let z = 0.164 * cos(b) * front + 0.011 * cheek * max(0, front) * sin(a) * sin(a)
      return V(Float(x), Float(0.175 * y), Float(z))
    }
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var uv = [CGPoint]()
    var indices = [Int32]()
    for i in 0...24 {
      for j in 0...40 {
        let a = Double(j) * .pi / 20
        let b = Double(i - 12) * .pi / 24
        let v = shape(a, b)
        let normal =
          abs(i - 12) == 12
          ? V(0, i == 0 ? -1 : 1, 0)
          : simd_normalize(
            simd_cross(
              shape(a + 0.01, b) - shape(a - 0.01, b), shape(a, b + 0.01) - shape(a, b - 0.01)))
        let k = Int32(points.count)
        points.append(SCNVector3(v))
        normals.append(SCNVector3(normal))
        uv.append(CGPoint(x: Double(v.x), y: Double(v.y)))
        if i > 0 && j > 0 { indices += [k - 42, k - 41, k, k - 42, k, k - 1] }
      }
    }
    let skull = SCNGeometry(
      sources: [.init(vertices: points), .init(normals: normals), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let face = head.add(0, 0, 0, skull, skin)
    let m = face.geometry!.firstMaterial!
    m.shaderModifiers = [
      .surface: """
      #pragma body
      float2 p = _surface.diffuseTexcoord;
      float2 q = float2(abs(p.x), p.y);
      float2 c = (q-float2(0.098,-0.043))*float2(20.0,34.0);
      float2 e = (q-float2(0.066,0.014))*float2(28.0,28.0);
      float flush = exp(-dot(c,c));
      float socket = exp(-dot(e,e));
      float warmth = 1.0 - 0.22*socket - 0.27*smoothstep(0.032,0.14,p.y);
      float3 blush = float3(1.04,0.45,0.39);
      float2 grain = floor((p+0.23)*175.0);
      float mark = fract(sin(dot(grain,float2(5.29,63.82)))*1583.31);
      float speck = smoothstep(0.86,1.0,mark)*(1.0-smoothstep(0.15,0.43,length(fract((p+0.23)*175.0)-0.5)));
      _surface.diffuse.rgb *= mix(float3(1.0),blush,flush)*warmth*(1.0-flush*speck*0.41);
      _surface.emission.rgb = _surface.diffuse.rgb*float3(0.155,0.12,0.102);
      """
    ]
    let features = Node()
    func detail(
      _ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double, _ tint: String,
      _ roll: Double = 0
    ) {
      let node = features.ball(x, y, z, w, h, d, tint)
      node.eulerAngles.z = roll
      node.geometry?.firstMaterial?.emission.contents = color(tint).blended(
        withFraction: 0.86, of: .black)
    }
    detail(0, -0.028, 0.16, baker ? 0.039 : 0.031, 0.027, carver ? 0.041 : 0.031, skin)
    detail(0, 0.054, -0.044, 0.189, 0.151, 0.161, hair)
    if carver { detail(0, -0.112, 0.058, 0.142, 0.083, 0.106, hair) }
    for side in [-1.0, 1] {
      detail(side * width, -0.019, 0, 0.031, 0.044, 0.03, skin, -side * 0.27)
      detail(
        side * (width + 0.009), -0.018, 0.022, 0.014, 0.023, 0.008, angler ? "9C5035" : "CC7554")
      if p.name == "Rose" { detail(side * 0.18, -0.060, 0.018, 0.011, 0.014, 0.011, "FFCC66") }
      let eye = head.add(side * 0.065, 0.006, 0.152)
      eye.eulerAngles.y = side * 0.35
      eyes.append(eye)
      eye.ball(0, 0, 0, 0.019, 0.024, 0.011, "302023")
      let iris = eye.add(0, 0, 0)
      irises.append(iris)
      iris.ball(
        0, -0.003, 0.006, 0.015, 0.019, 0.007, angler ? "55352B" : gardener ? "465239" : "503028")
      iris.ball(0, 0.002, 0.011, 0.012, 0.016, 0.004, "241A21")
      iris.ball(-0.005, 0.008, 0.015, 0.0045, 0.005, 0.002, "FFF5DB").geometry?.firstMaterial?
        .emission.contents = color("F6DEAF")
      let brow = head.add(side * 0.065, 0.047, 0.145)
      brow.eulerAngles.y = side * 0.41
      brow.ball(0, 0, 0, 0.031, carver ? 0.012 : 0.008, 0.008, hair)
      brows.append(brow)
      detail(side * 0.016, -0.072, 0.150, 0.019, 0.004, 0.005, "873F34", side * 0.16)
      detail(side * 0.034, -0.067, 0.147, 0.008, 0.004, 0.004, "873F34", side * 0.5)
      if baker || carver {
        detail(side * 0.041, -0.057, 0.169, 0.045, 0.019, 0.02, hair, -side * 0.31)
        detail(side * 0.072, -0.066, 0.157, 0.021, 0.012, 0.015, hair, side * 0.24)
      }
      // Locks overlap along the nape. Taper the plaits into the ribbon.
      for j in 0..<6 {
        let a = Double(j) * 0.32 + 0.04
        detail(
          side * 0.145 * cos(a), 0.003 - 0.024 * sin(a), -0.15 * sin(a), 0.048, 0.078, 0.053, hair,
          side * 0.18)
      }
      detail(side * 0.146, 0.047, 0.081, 0.032, 0.067, 0.036, hair, -side * 0.30)
      if gardener {
        for j in 0...6 {
          let f = Double(j) / 6
          let r = 0.044 - 0.016 * f
          detail(
            side * (0.155 + 0.012 * sin(f * 15)), 0.003 - 0.21 * f, 0.065 + 0.053 * f, r, 0.044, r,
            hair, side * (j % 2 == 0 ? 0.67 : -0.67))
        }
        detail(side * 0.159, -0.184, 0.116, 0.033, 0.014, 0.034, trim)
      }
    }
    for j in -2...2 {
      let f = Double(j) / 2
      detail(
        f * 0.114, 0.105 + 0.018 * f, 0.122 - 0.043 * f * f, 0.067, 0.042, 0.044, hair,
        0.25 + f * 0.57)
    }
    head.addChildNode(features.flattenedClone())
    head.addChildNode(mouth)
    mouth.position = SCNVector3(0, -0.072, 0.154)
    mouth.ball(0, 0, 0, 0.027, 0.015, 0.009, "58252A")
    mouth.ball(0, -0.007, 0.006, 0.016, 0.006, 0.004, "C87466")
  }
}

extension Villager {
  // Keep the blink deterministic without making the five faces move together.
  // The upper lid closes faster than it reopens, sometimes twice in succession.
  static func eyelid(time: Double, index: Int) -> Double {
    let period = 4.31 + Double(index) * 0.263
    let phase = time + Double(index) * 1.71 + 1
    let cycle = floor(phase / period)
    let age = phase - cycle * period
    let beat = 1.1 + 0.83 * sin(cycle * 7.43 + Double(index))
    func closure(_ t: Double) -> Double {
      Ground.fade(t / 0.065) * Ground.fade((0.216 - t) / 0.128)
    }
    let first = closure(age - beat)
    let again = sin(cycle * 2.36) > 0.77 ? closure(age - beat - 0.33) : 0
    return 1 - 0.935 * max(first, again)
  }

  // Resolve the partner after both rigs have reached their actual stations.
  // The saved route may describe a shared destination such as a work site.
  func listen(to other: Villager, during chat: Conversation, at time: Double, speaking: Bool) {
    let elapsed = time - chat.started
    let beat = elapsed.truncatingRemainder(dividingBy: 2)
    let interest =
      Ground.fade(elapsed / 0.35) * Ground.fade((Conversation.duration - elapsed) / 0.52)
    let point = body.convertPosition(other.head.worldPosition, from: nil)
    let dx = point.x - head.position.x
    let dz = point.z - head.position.z
    let yaw = atan2(dx, dz)
    let pitch = atan2(head.position.y - point.y, max(0.1, hypot(dx, dz)))
    let nod = (speaking ? 0.041 : 0.102) * sin(beat * 6.8) * Ground.fade((2 - beat) / 0.32)
    let glance = speaking ? Ground.fade(1 - abs(beat - 1.36) / 0.31) : 0
    let toFace = max(-1.08, min(1.08, yaw * 0.81))
    head.eulerAngles.y += interest * (toFace - head.eulerAngles.y)
    head.eulerAngles.x +=
      interest * (max(-0.52, min(0.47, pitch)) + nod + 0.083 * glance - head.eulerAngles.x)
    for iris in irises {
      iris.position.x = 0.004 * max(-1, min(1, (yaw - toFace) * 3)) * interest
      iris.position.y = -interest * (0.004 * glance + nod * 0.021)
    }
  }
}

extension Villager {
  // One grip for the relaxed wrist, carried props and conversational gestures.
  // The origin stays at the tool handle, including during an IK reach.
  static func hand(side: Double, skin: String) -> Node {
    let hand = Node()
    let palm = hand.ball(0, 0, 0, 0.048, 0.052, 0.054, skin)
    let surface = palm.geometry!.firstMaterial!
    surface.emission.contents = color(skin).blended(withFraction: 0.89, of: .black)
    for i in 0..<4 {
      let z = Double(i) - 1.5
      let finger = hand.ball(
        -0.006 * side, -0.035 + 0.002 * z * z, 0.022 * z, 0.036, 0.025 - 0.002 * z * z, 0.016, skin)
      finger.eulerAngles.z = -side * 0.26
      finger.geometry?.firstMaterial = surface
    }
    let thumb = hand.ball(-side * 0.027, 0.004, 0.034, 0.026, 0.037, 0.025, skin)
    thumb.eulerAngles.x = -0.52
    thumb.geometry?.firstMaterial = surface
    return hand.flattenedClone()
  }

  func gesture(_ p: Person, beat: Double, strength: Double, hammerInHand: Bool) {
    guard strength > 0.01, jointedArms.isHidden else { return }
    // The joiner keeps the hammer low and talks with the free hand.
    let left = hammerInHand || p.name == "Rose" || p.name == "Kit"
    let i = left ? 0 : 1
    let side: Float = left ? -1 : 1
    let wave = Float(sin(beat * 6.8))
    let weight = Float(strength)
    let sweep: Float = p.name == "Rose" ? 0.055 : 0.024
    let rest = arms[i].simdConvertPosition([0, -0.221, 0], to: body)
    let reachPoint = SIMD3<Float>(side * (0.18 + sweep * wave), 0.19 + 0.043 * wave, 0.23)
    let hand = rest + weight * (reachPoint - rest)
    sleeves[1 - i].isHidden = true
    forearms[1 - i].isHidden = true
    palms[1 - i].isHidden = true
    reach(i, to: hand)
    palms[i].simdOrientation *= simd_quatf(angle: -side * weight * 0.91, axis: [0, 1, 0])
  }
}

extension Landscape {
  /// Check actual projected geometry, including the near plane. A subtitle
  /// alone cannot tell us that a log pile has hidden one of the speakers.
  func checkExchange(_ chat: Conversation, world: World, in view: SCNView) {
    for (name, partner) in [(chat.first, chat.second), (chat.second, chat.first)] {
      let i = world.people.firstIndex { $0.name == name }!
      let j = world.people.firstIndex { $0.name == partner }!
      let actor = rigs[i]
      let centre = actor.head.simdWorldPosition
      let forward = actor.head.simdConvertVector([0, 0, 1], to: nil)
      let direction = simd_normalize(rigs[j].head.simdWorldPosition - centre)
      let alignment = simd_dot(simd_normalize(forward), direction)
      precondition(alignment > 0.68, "Looking past partner: \(name) \(alignment)")
      precondition(actor.mouth.isHidden == (name != chat.speaker(at: world.time)))
      let projected = view.projectPoint(actor.head.worldPosition)
      let point = NSPoint(x: projected.x, y: projected.y)
      precondition(view.bounds.contains(point) && (0...1).contains(projected.z))
      let hits = view.hitTest(point, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])
      let closest = hits.first { hit in
        if hit.node.name == "ambient glow" || hit.node.isHidden { return false }
        let depth = view.projectPoint(hit.worldCoordinates).z
        return (0...1).contains(depth)
      }
      var node = closest?.node
      while let part = node, part !== actor.head { node = part.parent }
      precondition(node != nil, "Head obscured: \(name)")
      let openings = (0..<720).map { Villager.eyelid(time: Double($0) / 60, index: i) }
      precondition(openings.min()! < 0.11 && openings.max() == 1)
      precondition(openings.contains { (0.2...0.8).contains($0) })
      print("Visible", name, "gaze", alignment)
    }
  }
}
