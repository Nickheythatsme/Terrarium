import SceneKit

enum Bridge {
  static let centre = 4.6, reach = 1.64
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

        float shelter = smoothstep(0.29,0.56,abs(world.z));
        float lane = smoothstep(0.34,0.66,n.y);
        float light = mix(0.38,1.0,max(shelter,lane));
        _surface.diffuse.rgb *= light;
        _surface.emission.rgb *= light;
        """)
      return m
    }
    func stone(_ vertices: [NSPoint], _ z: Double, _ depth: Double, _ index: Int, bevel: Double = 0.016) {
      let path = NSBezierPath()
      path.move(to: vertices[0])
      for p in vertices.dropFirst() { path.line(to: p) }
      path.close()
      let block = SCNShape(path: path, extrusionDepth: depth)
      block.chamferRadius = bevel
      block.firstMaterial = shades[index % shades.count]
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
    stone(core, 0, 0.952, 7, bevel: 0.005)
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
      stone(points, 0, 1.109 + 0.013 * sin(Double(i) * 5), i == 6 ? 6 : i * 3 % 7)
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
          stone(points, 0, 1.045 + 0.012 * cos(Double(i)), (i + row * 3 + 1) % 6)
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
        ], 0, 0.94, i * 2 % 7, bevel: 0.009)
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
          ], side * 0.49, 0.181 + 0.012 * cos(Double(j)), (5 * j + 4) % 7, bevel: 0.024)
      }
    }
    // Small hanging mats root in damp joints beneath the coping.
    let moss = ["484E26", "69702F", "939544"].map { hex in
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.lightingModel = .lambert
      return m
    }
    for (i, x) in [-1.39, -1.13, -0.89, 0.64, 1.12, 1.38].enumerated() {
      let y = Bridge.deck(x) - 0.058
      for j in 0...10 {
        let t = Double(j + 13 * i)
        let u = x + 0.076 * sin(t * 2.6)
        let drop = j < 7 ? 0.016 * Double(j) : 0
        let tuft = arc.ball(
          u, min(y, Bridge.deck(u) - 0.047) - drop, 0.546,
          0.037 + 0.012 * cos(t), 0.028, 0.036, "484E26")
        tuft.geometry?.firstMaterial = moss[j < 7 ? j % 2 : 2]
      }
    }
    let crossing = arc.flattenedClone()
    crossing.position.x = Bridge.centre
    root.addChildNode(crossing)
  }
}
