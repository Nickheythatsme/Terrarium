import SceneKit

enum Bridge {
  static let centre = 4.6, reach = 1.64
  static func deck(_ offset: Double) -> Double {
    let d = min(1, abs(offset) / reach)
    return 0.799 * (1 - d * d) * (1 - 0.53 * d * d)
  }
  static func underside(_ offset: Double) -> Double {
    let d = min(1, abs(offset) / 0.986)
    return -0.305 + 0.756 * sqrt(1 - d * d)
  }
}

extension Landscape {
  func bridge() {
    let arc = root.add(Bridge.centre, 0, 0)
    let shades = ["B8A893", "9D8972", "A79C91", "BCAE98", "A9937F", "918576", "C4AB8D"].map { hex in
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.emission.contents = color(hex).blended(withFraction: 0.71, of: .black)
      m.lightingModel = .lambert
      m.granite()
      return m
    }
    func stone(_ vertices: [NSPoint], _ z: Double, _ depth: Double, _ index: Int) {
      let path = NSBezierPath()
      path.move(to: vertices[0])
      for p in vertices.dropFirst() { path.line(to: p) }
      path.close()
      let block = SCNShape(path: path, extrusionDepth: depth)
      block.chamferRadius = 0.009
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
    stone(core, 0, 0.952, 5)
    func spring(_ t: Double, _ expand: Double) -> NSPoint {
      NSPoint(x: (0.986 + expand) * sin(t), y: -0.305 + (0.756 + expand) * cos(t))
    }
    for i in 0..<15 {
      let left = Double(i) * Double.pi / 15 - Double.pi / 2 + 0.005
      let right = left + Double.pi / 15 - 0.01
      let thickness = i == 7 ? 0.303 : 0.224
      let points = [
        spring(left, 0), spring(right, 0), spring(right, thickness), spring(left, thickness),
      ]
      for z in [-0.489, 0.489] {
        stone(points, z, i == 7 ? 0.186 : 0.148, i == 7 ? 6 : i * 3 + 1)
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
        ], 0, 1.07, i * 2)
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
          ], side * 0.49, 0.181, 5 * j + 4)
      }
    }
    for side in [-1.0, 1] {
      for i in 0..<3 {
        let x = side * (1.101 + Double(i) * 0.213)
        let y = Bridge.deck(x)
        for z in [-0.478, 0.478] {
          let block = arc.box(x, (y - 0.422) / 2, z, 0.2, y + 0.238, 0.127, "958172")
          block.geometry?.firstMaterial = shades[i + 1]
        }
      }
    }
  }
}
