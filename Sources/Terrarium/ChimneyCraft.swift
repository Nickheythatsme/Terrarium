import SceneKit
import Village

extension Node {
  /// Keep the pots and brickwork in the same assembly for the lift. The empty
  /// outlets stay outside the flattened masonry so smoke starts at the lip.
  func craftedChimney(_ offset: Double, _ plan: Hearth) {
    let stack = add(offset, 2.49, -0.30)
    stack.name = "Chimney"
    stack.scale.y = 1.01 + 0.096 * sin(18 * offset)
    var masonry = Node()
    func lift() {
      let part = masonry.flattenedClone()
      part.name = "Masonry"
      stack.addChildNode(part)
      masonry = Node()
    }
    var finishes = [String: SCNMaterial]()
    func finish(_ tint: String) -> SCNMaterial {
      if let cached = finishes[tint] { return cached }
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.60, of: .black)
      m.limewash()
      if tint == plan.accent {
        m.lightingModel = .blinn
        m.shininess = 0.38
        m.specular.contents = color("C6996F")
      }
      finishes[tint] = m
      return m
    }

    // Courses have staggered joints on both returns. A recessed mortar bed
    // shows through the irregular arrises, darker under the projecting cap.
    let twin = plan.style == .twin
    let width = twin ? 0.49 : 0.435
    let shades = ["A77960", "CA9A77", "BE8A64", "B58A76", "D2AC8B"]
    let phase = offset * 29
    func block(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double, _ d: Double,
               _ tint: String, _ twist: Double = 0) {
      let stone = masonry.box(x, y, z, w, h, d, tint)
      stone.geometry?.firstMaterial = finish(tint)
      stone.eulerAngles.y = twist
    }
    for row in 0..<8 {
      let y = -0.148 + Double(row) * 0.132
      block(0, y, 0, width - 0.031, 0.132, 0.39, "70554A")
      let split = width * (0.49 + (row.isMultiple(of: 2) ? 0.091 : -0.091))
      for face in 0...1 {
        let z = face == 0 ? 0.108 : -0.108
        let joint = face == 0 ? split : width - split
        for end in 0...1 {
          let length = end == 0 ? joint : width - joint
          let x = (end == 0 ? -1.0 : 1.0) * (width - length) * 0.5
          let key = row * 7 + face * 3 + end
          let chip = sin(Double(key) * 1.71 + phase)
          block(x, y + 0.002 * chip, z, length - 0.005, 0.127, 0.212 + 0.008 * chip,
                shades[key % shades.count], chip * 0.032)
        }
      }
      lift()
    }
    block(0, 0.874, 0, width + 0.047, 0.071, 0.47, "92654F")
    block(0, 0.925, 0, width + 0.065, 0.037, 0.481, plan.accent)
    block(0, 0.981, 0, width + 0.108, 0.086, 0.534, "D2AC8B")

    lift()
    let clay = finish("B3603E")
    let honey = finish("D78D50")
    let glaze = finish(plan.accent)
    let soot = finish("352527")
    func outlet(_ x: Double, _ h: Double) {
      stack.add(x, h, 0).name = "Flue"
    }
    switch plan.style {
    case .original: preconditionFailure("Original chimneys retain their clay pots")
    case .beehive:
      // Thrown in coils with a narrow neck above three rolled shoulders.
      masonry.turnedPot(0, 1.018, [
        (176, 0, clay), (184, 21, clay), (178, 38, honey), (156, 46, clay),
        (159, 60, clay), (167, 75, glaze), (162, 97, glaze), (143, 104, clay),
        (148, 120, clay), (140, 143, honey), (119, 150, clay), (123, 167, clay),
        (111, 187, honey), (81, 210, clay), (79, 236, clay), (94, 244, glaze),
        (96, 263, glaze), (86, 271, honey), (58, 271, clay), (54, 253, soot), (51, 80, soot),
      ])
      outlet(0, 1.289)
    case .twin:
      for x in [-0.124, 0.124] {
        let h: Double = x < 0 ? 338 : 272
        masonry.turnedPot(x, 1.018, [
          (108, 0, clay), (112, 26, clay), (102, 38, honey), (87, 48, clay),
          (76, h * 0.50, clay), (77, h - 88, clay), (91, h - 76, glaze),
          (90, h - 56, glaze), (77, h - 52, honey), (78, h - 40, clay),
          (97, h - 30, clay), (99, h - 9, honey), (89, h, honey),
          (61, h, clay), (55, h - 16, soot), (50, 62, soot),
        ])
        outlet(x, 1.018 + h / 1000)
      }
    case .cowl:
      masonry.turnedPot(0, 1.018, [
        (145, 0, clay), (148, 29, clay), (134, 42, honey), (107, 67, clay),
        (103, 135, clay), (133, 143, glaze), (136, 169, glaze), (122, 178, honey),
        (82, 178, clay), (76, 159, soot), (73, 37, soot),
      ])
      for x in [-0.08, 0.08] {
        for z in [-0.08, 0.08] { block(x, 1.265, z, 0.038, 0.159, 0.038, "92654F") }
      }
      masonry.turnedPot(0, 1.303, [
        (2, 8, soot), (195, 0, soot), (204, 13, clay), (201, 29, honey), (165, 36, glaze),
        (77, 76, glaze), (42, 109, glaze), (25, 119, honey), (24, 151, clay),
        (13, 165, honey), (2, 167, honey),
      ])
      outlet(0, 1.196)
    }
    lift()
  }

  // Turn the outside, rolled rim and soot-blackened bore as a single surface.
  // The finish at each ring covers the strip up from its predecessor.
  private func turnedPot(_ x: Double, _ y: Double,
                         _ rings: [(r: Double, h: Double, finish: SCNMaterial)]) {
    let sides = 24
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var materials = [SCNMaterial]()
    var groups = [[Int32]]()
    for (j, ring) in rings.enumerated() {
      let a = rings[max(0, j - 1)], b = rings[min(rings.count - 1, j + 1)]
      let tilt = atan2(a.r - b.r, b.h - a.h)
      if !materials.contains(ring.finish) {
        materials.append(ring.finish)
        groups.append([])
      }
      let group = materials.firstIndex(of: ring.finish)!
      let start = points.count
      for i in 0..<sides {
        let theta = 2 * Double.pi * Double(i) / Double(sides)
        let c = cos(theta), s = sin(theta)
        let r = ring.r * (1 + 0.012 * sin(3 * theta + x * 9)) / 1000
        let rise = (ring.h + 1.6 * sin(2 * theta + 0.012 * ring.h)) / 1000
        points.append(SCNVector3(x + r * c, y + rise, r * s))
        normals.append(SCNVector3(c * cos(tilt), sin(tilt), s * cos(tilt)))
        if j == 0 { continue }
        let here = Int32(start + i), next = Int32(start + (i + 1) % sides)
        let delta = Int32(sides)
        groups[group] += [here - delta, here, next, here - delta, next, next - delta]
      }
    }
    let mesh = SCNGeometry(
      sources: [SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals)],
      elements: groups.map { SCNGeometryElement(indices: $0, primitiveType: .triangles) })
    mesh.materials = materials
    addChildNode(Node(geometry: mesh))
  }
}
