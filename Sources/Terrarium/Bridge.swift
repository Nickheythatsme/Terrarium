import SceneKit
import Village

enum Bridge {
  static let centre = BridgeStep.centre, reach = BridgeStep.reach
  static func deck(_ offset: Double) -> Double {
    let d = min(1, abs(offset) / reach)
    return 0.799 * (1 - d * d) * (1 - 0.53 * d * d)
  }
  static let radius = 0.835, rise = 0.657
  static func underside(_ offset: Double) -> Double {
    let d = min(1, abs(offset) / radius)
    return -0.305 + rise * sqrt(1 - d * d)
  }
}

extension Landscape {
  func bridge() {
    let arc = Node()
    let shades = ["B8A893", "9D8972", "A79C91", "BCAE98", "A9937F", "746455", "C4AB8D", "50423B"].map { hex in
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.emission.contents = color(hex).blended(withFraction: 0.71, of: .black)
      m.lightingModel = .lambert
      m.granite()
      // Recessed stones stay dark beneath the crossing even in diffuse dusk light.
      m.shaderModifiers?[.surface]?.append("""

        float shelter = smoothstep(0.435,0.705,abs(world.z));
        float lane = smoothstep(0.34,0.66,n.y);
        float light = mix(0.38,1.0,max(shelter,lane));
        _surface.diffuse.rgb *= light;
        _surface.emission.rgb *= light;
        """)
      return m
    }
    // Feet polish the stone down the middle. Damp moss survives by the kerbs.
    paving = shades[0].copy() as! SCNMaterial
    let rock = paving.shaderModifiers![.surface]!
    paving.shaderModifiers = [.surface: """
      #pragma arguments
      float3 resident0;
      float3 resident1;
      float3 resident2;
      float3 resident3;
      float3 resident4;
      \(rock)
      float3 residents[5]={resident0,resident1,resident2,resident3,resident4};
      float contact=1.0;
      for(int i=0;i<5;i++){
        float3 delta=(world-residents[i])*float3(2.65,1.9,3.95);
        contact*=1.0-0.84*exp(-1.85*dot(delta,delta));
      }
      float wear=1.0-smoothstep(0.39,0.57,abs(world.z)+0.027*veins);
      float slab=floor((world.x-2.96)*5.7927);
      float tone=0.69+0.11*sin(18.7*slab+2.0)+0.09*cos(4.32*slab);
      _surface.diffuse.rgb=mix(_surface.diffuse.rgb,granite*tone,wear)*contact;
      _surface.emission.rgb*=contact*(0.84-0.33*wear);
      """]
    func stone(_ vertices: [NSPoint], _ z: Double, _ depth: Double, _ index: Int, bevel: Double = 0.016) {
      let path = NSBezierPath()
      path.move(to: vertices[0])
      for p in vertices.dropFirst() { path.line(to: p) }
      path.close()
      let block = SCNShape(path: path, extrusionDepth: depth)
      block.chamferRadius = bevel
      block.firstMaterial = index == -1 ? paving : shades[index % shades.count]
      let n = Node(geometry: block)
      n.position.z = z
      arc.addChildNode(n)
    }
    // The core follows the intrados. Leave a narrow mortar joint between
    // the wedge-shaped face stones and stagger the shallower courses.
    let core =
      (-32...32).map { i -> NSPoint in
        let x = Double(i) * Bridge.reach / 32
        return NSPoint(x: x, y: Bridge.deck(x) - 0.063)
      }
      + (-32...32).reversed().map { i -> NSPoint in
        let x = Double(i) * Bridge.reach / 32
        return NSPoint(x: x, y: Bridge.underside(x) + 0.027)
      }
    stone(core, 0, 1.242, 7, bevel: 0.005)
    func spring(_ t: Double, _ expand: Double) -> NSPoint {
      NSPoint(x: (Bridge.radius + expand) * sin(t), y: -0.305 + (Bridge.rise + expand) * cos(t))
    }
    // The keystone and adjacent voussoirs run all the way through the vault.
    // Shared angular boundaries keep the hand-cut widths tightly fitted.
    func joint(_ i: Int) -> Double {
      let t = Double(i) * Double.pi / 13
      return t - Double.pi / 2 + 0.014 * sin(9 * t)
    }
    for i in 0..<13 {
      let left = joint(i) + 0.004
      let right = joint(i + 1) - 0.004
      let thickness = i == 6 ? 0.267 : 0.216 + 0.009 * cos(3.7 * Double(i))
      let points = [
        spring(left, 0), spring(right, 0), spring(right, thickness), spring(left, thickness),
      ]
      stone(points, 0, 1.399 + 0.013 * sin(Double(i) * 5), i == 6 ? 6 : i * 3 % 7)
    }
    // Smaller stones between the vault and roadway. Their lower edges tuck
    // behind the arch ring. The course splits where it reaches each bank.
    for side in [-1.0, 1] {
      let cuts = [0.0, 0.195, 0.462, 0.768, 0.982, 1.291, Bridge.reach]
      for i in 0..<(cuts.count - 1) {
        let a = cuts[i] + 0.004
        let b = cuts[i + 1] - 0.004
        let rows = i < 3 ? 1 : 2
        for row in 0..<rows {
          func level(_ x: Double, _ k: Int) -> Double {
            let base = Bridge.underside(x) + 0.133
            let top = Bridge.deck(x) - 0.04
            return base + (top - base) * Double(k) / Double(rows)
          }
          let points = [
            NSPoint(x: side * a, y: level(a, row)),
            NSPoint(x: side * b, y: level(b, row)),
            NSPoint(x: side * b, y: level(b, row + 1) - 0.006),
            NSPoint(x: side * a, y: level(a, row + 1) - 0.006),
          ]
          stone(points, 0, 1.335 + 0.012 * cos(Double(i)), (i + row * 3 + 1) % 6)
        }
      }
    }
    for i in 0..<19 {
      let x0 = Double(i) * Bridge.reach * 2 / 19 - Bridge.reach
      let x1 = x0 + Bridge.reach * 2 / 19 - 0.004
      let y0 = Bridge.deck(x0)
      let y1 = Bridge.deck(x1)
      stone(
        [
          NSPoint(x: x0, y: y0), NSPoint(x: x1, y: y1), NSPoint(x: x1, y: y1 - 0.102),
          NSPoint(x: x0, y: y0 - 0.102),
        ], 0, 1.27, -1, bevel: 0.009)
    }
    for side in [-1.0, 1] {
      for j in 0..<13 {
        let a = Double(j) * Bridge.reach * 2 / 13 - Bridge.reach + 0.005
        let b = a + Bridge.reach * 2 / 13 - 0.009
        let top = 0.109 + 0.021 * sin(Double(j) * 4.5)
        let y0 = Bridge.deck(a)
        let y1 = Bridge.deck(b)
        stone(
          [
            NSPoint(x: a, y: y0 - 0.044), NSPoint(x: b, y: y1 - 0.044), NSPoint(x: b, y: y1 + top),
            NSPoint(x: a, y: y0 + top),
          ], side * 0.635, 0.17, (5 * j + 4) % 7, bevel: 0.024)
      }
    }
    // Small hanging mats root in damp joints beneath the coping.
    let moss = ["484E26", "69702F", "939544"].map { hex in
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.lightingModel = .lambert
      return m
    }
    typealias V = SIMD3<Float>
    var greenery = Array(repeating: PetalMesh(), count: moss.count)
    for (i, x) in [-1.39, -1.13, -0.89, 0.64, 1.12, 1.38].enumerated() {
      let y = Bridge.deck(x) - 0.058
      for j in 0...10 {
        let t = Double(j + 13 * i)
        let u = x + 0.076 * sin(t * 2.6)
        let drop = j < 7 ? 0.016 * Double(j) : 0
        let centre = V(Float(u), Float(min(y, Bridge.deck(u) - 0.047) - drop), 0.691)
        greenery[j < 7 ? j % 2 : 2].ellipsoid(
          centre, [Float(0.037 + 0.012 * cos(t)), 0.028, 0.036], simd_quatf(angle: 0, axis: [0, 1, 0]))
      }
      // Paired, tapering leaflets spill over the pond face at a few joints.
      guard i == 1 || i == 2 || i == 4 else { continue }
      for strand in 0..<3 {
        let angle = Float(strand - 1) * 0.59 + 0.18 * sin(Float(i * 3))
        let spin = simd_quatf(angle: angle, axis: [0, 0, 1])
        let base = V(Float(x), Float(y), 0.717)
        let count = 5 + (i + strand * 2) % 4
        let length = Float(count) * 0.024
        greenery[0].ellipsoid(
          base + spin.act([0, -length / 2, 0]), [0.003, length / 2, 0.003], spin)
        for k in 0..<count {
          let size = 1 - 0.55 * Float(k) / Float(count)
          for side: Float in [-1, 1] {
            let leaf = spin * simd_quatf(angle: side * 1.05, axis: [0, 0, 1])
            let stem = base + spin.act([0, -0.024 * Float(k) + side * 0.004, 0])
            greenery[1 + (k + strand) % 2].ellipsoid(
              stem + leaf.act([0, -0.027 * size, 0]), V(0.012, 0.034, 0.006) * size, leaf)
          }
        }
      }
    }
    for i in moss.indices { arc.addChildNode(greenery[i].node(moss[i])) }
    let crossing = arc.flattenedClone()
    crossing.position.x = Bridge.centre
    root.addChildNode(crossing)
  }
}

extension Landscape {
  // The split rail ends at the west abutment. Leave the east bank clear
  // where the path turns towards the landing.
  func bridgeRail() {
    let rail = Node()
    let z = 0.83
    let end = Bridge.centre - Bridge.reach + 0.10
    let posts = [(end - 1.57, 0.68), (end - 0.82, 0.71), (end, 0.55)]
    for (i, post) in posts.enumerated() {
      let (x, top) = post
      let foot = min(-0.11, Ground.height(x, z) - 0.09)
      let wood = i == 2 ? "704532" : "825437"
      let upright = rail.box(x, (foot + top) / 2, z, 0.12, top - foot, 0.13, wood)
      upright.eulerAngles.z = [0.034, -0.056, 0.0][i]
      let cap = x - (top - foot) * 0.5 * sin(upright.eulerAngles.z)
      rail.box(cap, top - 0.008, z, 0.119, 0.018, 0.128, "BC9269")
      rail.box(cap, top - 0.099, z, 0.134, 0.043, 0.144, "4B3B31")
      if i < 2 {
        let next = posts[i + 1]
        let rise = (next.1 - top) * 0.4
        let dx = next.0 - x
        let joint = 0.48 + (top - 0.68) * 0.4
        rail.box(x + dx / 2, joint + rise / 2, z - 0.046, hypot(dx, rise), 0.083, 0.081, "93603D")
          .eulerAngles.z = atan2(rise, dx)
      }
      rail.ball(cap, 0.48 + (top - 0.68) * 0.4, z + 0.066, 0.023, 0.023, 0.012, "C99558")
    }
    westRail.addChildNode(rail.flattenedClone())
    root.addChildNode(westRail)
    lantern(end, posts[2].1 + 0.19, z, reflectionKey: "bridgeLamp")
  }
}
